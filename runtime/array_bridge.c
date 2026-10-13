/* Between the list table and the array table.
 *
 * Its own translation unit, and worth a word about why. `arrays.c` includes
 * nothing but `arrays.h` and `pyib_id.h`, which is what lets it be compiled and
 * checked against numpy on its own -- `tests/fuzz_numpy_arrays.py` links it
 * with a small driver and no runtime at all. `np.array(xs)` is the one
 * operation that needs both tables, so putting it here keeps that property
 * rather than dragging `pyib_rt.h` into the file the numpy checks build.
 */

#include "pyib_rt.h"

#include <stdbool.h>
#include <stdint.h>
#include <math.h>
#include <string.h>

/* `np.array(xs)` from a pyib list.
 *
 * The dtype is the list's contents, which is numpy's rule for a Python list of
 * numbers: every element an `int` gives int64, anything else float64. That
 * cannot be decided by the emitter -- the elements are only known at runtime --
 * so it is decided here, by walking the tags the list carries.
 *
 * A non-numeric element is refused by name rather than coerced. numpy would
 * build an object array, which pyib has no dtype for, and quietly making it a
 * float array is the kind of plausible wrong answer STDLIB.md's rule exists to
 * prevent.
 */
double pyib_array_from_list(double list_value) {
    int32_t list = pyib_list_index(list_value);
    int32_t length = pyib_list_lengths[list];
    const double *values = pyib_list_value_ptrs[list];
    const int32_t *tags = pyib_list_tag_ptrs[list];

    bool integral = true;
    bool boolean = length > 0;
    for (int32_t i = 0; i < length; i++) {
        switch (tags[i]) {
        case PYIB_TAG_INT:
            boolean = false;
            break;
        case PYIB_TAG_BOOL:
            break;
        case PYIB_TAG_FLOAT:
            integral = false;
            boolean = false;
            break;
        default:
            pyib_array_trap("numpy: np.array needs a list of numbers");
            break;
        }
    }

    /* An empty list is float64, as `np.array([])` is. */
    int32_t dtype = boolean ? PYIB_DTYPE_BOOL :
                    (integral && length > 0) ? PYIB_DTYPE_I64 : PYIB_DTYPE_F64;
    double array = pyib_array_new(dtype, 1, (double)length, 0.0);
    for (int32_t i = 0; i < length; i++) {
        pyib_array_set(array, (double)i, values[i]);
    }
    return array;
}

/* Shared array-like coercion for NumPy ufuncs. Lists and tuples use the same
 * storage; ndarray views retain their descriptor. Python numbers become
 * typed zero-dimensional operands. */
double pyib_numpy_array_operand(double value, int32_t tag) {
    switch (tag) {
    case PYIB_TAG_ARRAY:
        (void)pyib_array_dtype(value); /* Check a possibly stale handle. */
        return value;
    case PYIB_TAG_LIST:
    case PYIB_TAG_TUPLE:
        return pyib_array_from_list(value);
    case PYIB_TAG_INT:
    case PYIB_TAG_FLOAT:
    case PYIB_TAG_BOOL: {
        int32_t dtype = tag == PYIB_TAG_INT ? PYIB_DTYPE_I64 :
                        tag == PYIB_TAG_BOOL ? PYIB_DTYPE_BOOL : PYIB_DTYPE_F64;
        double result = pyib_array_new(dtype, 0, 1, 0);
        pyib_array_set(result, 0, value);
        return result;
    }
    default:
        pyib_array_trap("numpy: expected a numeric scalar, ndarray, list or tuple");
        return 0;
    }
}

/* Constructor dtype names are runtime values, so parameterized calls work too. */
static int32_t numpy_dtype(double value, int32_t tag, int32_t fallback) {
    if (tag == PYIB_TAG_NONE) return fallback;
    if (tag != PYIB_TAG_STRING) pyib_array_trap("numpy: dtype must be a supported dtype name");
    const char *name = pyib_str_buffer(value);
    if (!strcmp(name, "float") || !strcmp(name, "float64") || !strcmp(name, "double") || !strcmp(name, "f8")) return PYIB_DTYPE_F64;
    if (!strcmp(name, "int") || !strcmp(name, "int64") || !strcmp(name, "i8")) return PYIB_DTYPE_I64;
    if (!strcmp(name, "bool") || !strcmp(name, "bool_") || !strcmp(name, "?")) return PYIB_DTYPE_BOOL;
    if (!strcmp(name, "float16") || !strcmp(name, "half") || !strcmp(name, "f2")) return PYIB_DTYPE_F16;
    if (!strcmp(name, "int8") || !strcmp(name, "i1")) return PYIB_DTYPE_I8;
    pyib_array_trap("numpy: unsupported dtype name");
    return fallback;
}

static int64_t numpy_extent(double value, int32_t tag) {
    if (tag != PYIB_TAG_INT || !isfinite(value) || value < 0 || value > INT32_MAX || trunc(value) != value)
        pyib_array_trap("numpy: shape must contain nonnegative integer dimensions");
    return (int64_t)value;
}

static int32_t numpy_shape(double value, int32_t tag, int64_t shape[2]) {
    shape[0] = 1; shape[1] = 0;
    if (tag == PYIB_TAG_INT) { shape[0] = numpy_extent(value, tag); return 1; }
    if (tag != PYIB_TAG_TUPLE && tag != PYIB_TAG_LIST) pyib_array_trap("numpy: expected an integer or shape tuple");
    int32_t list = pyib_list_index(value);
    int32_t ndim = pyib_list_lengths[list];
    if (ndim > PYIB_ARRAY_MAX_NDIM) pyib_array_trap("numpy: only 0, 1 and 2 dimensions are supported");
    for (int32_t axis = 0; axis < ndim; axis++)
        shape[axis] = numpy_extent(pyib_list_value_ptrs[list][axis], pyib_list_tag_ptrs[list][axis]);
    return ndim;
}

double pyib_numpy_array(double value, int32_t tag, double dtype, int32_t dtype_tag) {
    double operand = pyib_numpy_array_operand(value, tag);
    int32_t wanted = numpy_dtype(dtype, dtype_tag, pyib_array_dtype(operand));
    /* Python scalars/sequences use NumPy's strict int8 constructor bounds;
     * conversion from an existing ndarray instead uses wrapping casts. */
    if (wanted == PYIB_DTYPE_I8 && tag != PYIB_TAG_ARRAY) {
        for (int64_t i = 0; i < (int64_t)pyib_array_size(operand); i++) {
            double number = pyib_array_get(operand, (double)i);
            if (!isfinite(number) || trunc(number) < -128 || trunc(number) > 127)
                pyib_array_trap("numpy: number out of bounds for int8");
        }
    }
    /* array() always makes an ndarray copy, including from a NumPy scalar. */
    double result = pyib_array_cast(operand, wanted);
    if (tag != PYIB_TAG_ARRAY) pyib_array_release(operand);
    return result;
}

double pyib_numpy_full(double value, int32_t tag, double fill, double dtype, int32_t dtype_tag) {
    int64_t shape[2];
    int32_t ndim = numpy_shape(value, tag, shape);
    int32_t wanted = numpy_dtype(dtype, dtype_tag, PYIB_DTYPE_F64);
    double result = pyib_array_new(wanted, ndim, (double)shape[0], (double)shape[1]);
    int64_t size = (int64_t)pyib_array_size(result);
    for (int64_t i = 0; i < size; i++) pyib_array_set(result, (double)i, fill);
    return result;
}

double pyib_numpy_reshape(double id, double value, int32_t tag) {
    int64_t shape[2];
    int32_t ndim = numpy_shape(value, tag, shape);
    return pyib_array_reshape(id, ndim, (double)shape[0], (double)shape[1]);
}

static double numpy_mask(double value, int32_t tag) {
    if (tag == PYIB_TAG_ARRAY) {
        if (pyib_array_dtype(value) != PYIB_DTYPE_BOOL) pyib_array_trap("numpy: where array must have bool dtype (safe casting)");
        return value;
    }
    double original = pyib_numpy_array_operand(value, tag);
    double result = pyib_array_cast(original, PYIB_DTYPE_BOOL);
    pyib_array_release(original);
    return result;
}

double pyib_numpy_unary(double value, int32_t tag, int32_t op,
                        double out, int32_t out_tag, double where, int32_t where_tag) {
    if (out_tag == PYIB_TAG_TUPLE) {
        int32_t tuple = pyib_list_index(out);
        if (pyib_list_lengths[tuple] != 1) pyib_array_trap("numpy: out tuple must have exactly one entry");
        out_tag = pyib_list_tag_ptrs[tuple][0];
        out = pyib_list_value_ptrs[tuple][0];
    }
    if (out_tag != PYIB_TAG_NONE && out_tag != PYIB_TAG_ARRAY) pyib_array_trap("numpy: out must be an ndarray or None");
    double operand = pyib_numpy_array_operand(value, tag);
    double mask = numpy_mask(where, where_tag);
    double result = pyib_array_unary_into(operand, op, out_tag == PYIB_TAG_NONE ? -1 : out, mask);
    if (tag != PYIB_TAG_ARRAY) pyib_array_release(operand);
    if (where_tag != PYIB_TAG_ARRAY) pyib_array_release(mask);
    return result;
}

double pyib_numpy_scalar_number(double value, int32_t tag) {
    if (tag == PYIB_TAG_ARRAY) return pyib_array_scalar_value(value);
    if (tag != PYIB_TAG_INT && tag != PYIB_TAG_FLOAT && tag != PYIB_TAG_BOOL)
        pyib_array_trap("numpy: scalar conversion needs a numeric value");
    return value;
}

static void scalar_index(double id, double index, int32_t tag) {
    if (pyib_array_ndim(id) != 0 || tag != PYIB_TAG_TUPLE ||
        pyib_list_lengths[pyib_list_index(index)] != 0)
        pyib_array_trap("numpy: a 0-D value is indexed by the empty tuple ()");
}

double pyib_numpy_scalar_index(double id, double index, int32_t tag) {
    scalar_index(id, index, tag);
    return pyib_array_scalar_copy(id);
}

void pyib_numpy_scalar_set(double id, double index, int32_t tag, double value, int32_t value_tag) {
    scalar_index(id, index, tag);
    if (pyib_array_is_scalar(id)) pyib_array_trap("numpy: NumPy scalars do not support item assignment");
    pyib_array_set(id, 0, pyib_numpy_scalar_number(value, value_tag));
}

double pyib_numpy_binop_scalar(double array, double value, int32_t tag, int32_t op, bool left) {
    int32_t dtype = pyib_array_dtype(array);
    if (tag == PYIB_TAG_BOOL) dtype = PYIB_DTYPE_BOOL;
    else if (tag == PYIB_TAG_FLOAT && dtype != PYIB_DTYPE_F16) dtype = PYIB_DTYPE_F64;
    else if (tag == PYIB_TAG_INT && dtype == PYIB_DTYPE_BOOL) dtype = PYIB_DTYPE_I64;
    if (tag == PYIB_TAG_INT && dtype == PYIB_DTYPE_I8 && (value < -128 || value > 127))
        pyib_array_trap("numpy: Python integer out of bounds for int8");
    double scalar = pyib_array_new(dtype, 0, 1, 0);
    pyib_array_set(scalar, 0, value);
    double result = left ? pyib_array_binop(scalar, array, op) : pyib_array_binop(array, scalar, op);
    pyib_array_release(scalar);
    return result;
}
