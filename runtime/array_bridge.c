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
#include <stdlib.h>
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
 * float array is the kind of plausible wrong answer DESIGN.md#standard-library's rule exists to
 * prevent.
 */
typedef struct {
    int32_t rank;
    int64_t shape[PYIB_ARRAY_MAX_NDIM];
    bool seen_axis[PYIB_ARRAY_MAX_NDIM];
    int32_t dtype;
} SequenceShape;
static void measure_sequence(double value, int32_t level, SequenceShape *p) {
    if (level >= PYIB_ARRAY_MAX_NDIM) pyib_array_trap("numpy: rank exceeds 64 dimensions");
    int32_t list = pyib_list_index(value);
    int32_t count = pyib_list_lengths[list];
    if (p->seen_axis[level] && p->shape[level] != count) pyib_array_trap("numpy: ragged nested sequences are not supported");
    p->seen_axis[level] = true;
    p->shape[level] = count;
    if (!count) {
        if (p->rank >= 0 && p->rank != level + 1) pyib_array_trap("numpy: ragged nested sequences are not supported");
        p->rank = level + 1;
    }
    for (int32_t i = 0; i < count; i++) {
        int32_t tag = pyib_list_tag_ptrs[list][i];
        double item = pyib_list_value_ptrs[list][i];
        if (tag == PYIB_TAG_LIST || tag == PYIB_TAG_TUPLE) measure_sequence(item, level + 1, p);
        else {
            if (p->rank >= 0 && p->rank != level + 1) pyib_array_trap("numpy: ragged nested sequences are not supported");
            p->rank = level + 1;
            int32_t dtype;
            if (tag == PYIB_TAG_ARRAY) {
                if (pyib_array_ndim(item) != 0) pyib_array_trap("numpy: numeric sequence leaves need scalars");
                dtype = pyib_array_dtype(item);
            } else if (tag == PYIB_TAG_FLOAT) dtype = PYIB_DTYPE_F64;
            else if (tag == PYIB_TAG_INT) dtype = PYIB_DTYPE_I64;
            else if (tag == PYIB_TAG_BOOL) dtype = PYIB_DTYPE_BOOL;
            else { pyib_array_trap("numpy: np.array needs a list of numbers"); return; }
            p->dtype = p->dtype < 0 ? dtype : pyib_array_promote_dtype(p->dtype, dtype);
        }
    }
}
static void fill_sequence(double value, double array, int64_t *position) {
    int32_t list = pyib_list_index(value);
    for (int32_t i = 0; i < pyib_list_lengths[list]; i++) {
        int32_t tag = pyib_list_tag_ptrs[list][i];
        double item = pyib_list_value_ptrs[list][i];
        if (tag == PYIB_TAG_LIST || tag == PYIB_TAG_TUPLE) fill_sequence(item, array, position);
        else {
            if (tag == PYIB_TAG_ARRAY) pyib_array_set_scalar(array, (double)(*position), item);
            else pyib_array_set(array, (double)(*position), item);
            (*position)++;
        }
    }
}
double pyib_array_from_list(double value) {
    SequenceShape plan = {.rank = -1, .dtype = -1};
    measure_sequence(value, 0, &plan);
    int32_t dtype = plan.dtype < 0 ? PYIB_DTYPE_F64 : plan.dtype;
    double result = pyib_array_new_shape(dtype, plan.rank, plan.shape);
    int64_t position = 0;
    fill_sequence(value, result, &position);
    return result;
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

static int64_t numpy_extent(double value, int32_t tag) {
    if (tag != PYIB_TAG_INT || !isfinite(value) || value < 0 || value > INT32_MAX || trunc(value) != value)
        pyib_array_trap("numpy: shape must contain nonnegative integer dimensions");
    return (int64_t)value;
}

static int32_t numpy_shape(double value, int32_t tag, int64_t shape[PYIB_ARRAY_MAX_NDIM]) {
    memset(shape, 0, PYIB_ARRAY_MAX_NDIM * sizeof(int64_t));
    if (tag == PYIB_TAG_INT) { shape[0] = numpy_extent(value, tag); return 1; }
    if (tag != PYIB_TAG_TUPLE && tag != PYIB_TAG_LIST) pyib_array_trap("numpy: expected an integer or shape tuple");
    int32_t list = pyib_list_index(value);
    int32_t ndim = pyib_list_lengths[list];
    if (ndim > PYIB_ARRAY_MAX_NDIM) pyib_array_trap("numpy: rank exceeds 64 dimensions");
    for (int32_t axis = 0; axis < ndim; axis++)
        shape[axis] = numpy_extent(pyib_list_value_ptrs[list][axis], pyib_list_tag_ptrs[list][axis]);
    return ndim;
}

/* `np.load(path)`: a str and a pathlib.Path both carry a string id. */
double pyib_numpy_load(double path, int32_t *status) {
    return pyib_array_load_npy(pyib_str_buffer(path), status);
}

double pyib_numpy_array(double value, int32_t tag, double dtype, int32_t dtype_tag) {
    double operand = pyib_numpy_array_operand(value, tag);
    int32_t wanted = pyib_numpy_dtype_code(dtype, dtype_tag, pyib_array_dtype(operand));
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
    int64_t shape[PYIB_ARRAY_MAX_NDIM];
    int32_t ndim = numpy_shape(value, tag, shape);
    int32_t wanted = pyib_numpy_dtype_code(dtype, dtype_tag, PYIB_DTYPE_F64);
    double result = pyib_array_new_shape(wanted, ndim, shape);
    int64_t size = (int64_t)pyib_array_size(result);
    for (int64_t i = 0; i < size; i++) pyib_array_set(result, (double)i, fill);
    return result;
}

double pyib_numpy_reshape(double id, double value, int32_t tag) {
    int64_t shape[PYIB_ARRAY_MAX_NDIM];
    int32_t ndim;
    if (tag == PYIB_TAG_INT) { ndim = 1; shape[0] = (int64_t)value; }
    else {
        if (tag != PYIB_TAG_TUPLE && tag != PYIB_TAG_LIST) pyib_array_trap("numpy: reshape needs integer dimensions");
        int32_t list = pyib_list_index(value);
        ndim = pyib_list_lengths[list];
        if (ndim > PYIB_ARRAY_MAX_NDIM) pyib_array_trap("numpy: rank exceeds 64 dimensions");
        for (int32_t axis = 0; axis < ndim; axis++) {
            if (pyib_list_tag_ptrs[list][axis] != PYIB_TAG_INT) pyib_array_trap("numpy: reshape needs integer dimensions");
            shape[axis] = (int64_t)pyib_list_value_ptrs[list][axis];
        }
    }
    return pyib_array_reshape_shape(id, ndim, shape);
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

/* Extension containers can return native NumPy scalar handles. This remains
 * in the native table bridge so ordinary JIT code never pulls in C API TLS. */
double pyib_capi_scalar_operand(double value, int32_t tag, int32_t *out_tag) {
    *out_tag = tag;
    if (tag != PYIB_TAG_ARRAY) return value;
    double number = pyib_array_scalar_value(value); /* Checks int64 precision. */
    int32_t dtype = pyib_array_dtype(value);
    *out_tag = dtype == PYIB_DTYPE_BOOL ? PYIB_TAG_BOOL :
        dtype == PYIB_DTYPE_I64 || dtype == PYIB_DTYPE_I8 ? PYIB_TAG_INT : PYIB_TAG_FLOAT;
    return number;
}

static double tuple_index(double id, double index, int32_t tag) {
    if (tag != PYIB_TAG_TUPLE) pyib_array_trap("numpy: tuple indexing requires integer axes");
    int32_t tuple = pyib_list_index(index);
    int32_t count = pyib_list_lengths[tuple];
    if (count > PYIB_ARRAY_MAX_NDIM) pyib_array_trap("numpy: too many indices");
    int64_t indices[PYIB_ARRAY_MAX_NDIM];
    for (int32_t axis = 0; axis < count; axis++) {
        if (pyib_list_tag_ptrs[tuple][axis] != PYIB_TAG_INT) pyib_array_trap("numpy: tuple indexing requires integer axes");
        indices[axis] = (int64_t)pyib_list_value_ptrs[tuple][axis];
    }
    return pyib_array_index_tuple(id, count, indices);
}
double pyib_numpy_scalar_index(double id, double index, int32_t tag) {
    double view = tuple_index(id, index, tag);
    if (pyib_array_ndim(view) != 0) return view;
    double scalar = pyib_array_scalar_copy(view);
    pyib_array_release(view);
    return scalar;
}
void pyib_numpy_scalar_set(double id, double index, int32_t tag, double value, int32_t value_tag) {
    if (pyib_array_is_scalar(id)) pyib_array_trap("numpy: NumPy scalars do not support item assignment");
    double view = tuple_index(id, index, tag);
    if (pyib_array_ndim(view) != 0) pyib_array_trap("numpy: row assignment is not supported");
    pyib_numpy_set_element(view, 0, value, value_tag);
    pyib_array_release(view);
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

/* Public binary names and infix operators share scalar strength rules. */
double pyib_numpy_binary(double left, int32_t left_tag, double right, int32_t right_tag,
                         int32_t op, double out, int32_t out_tag, double where, int32_t where_tag) {
    if (out_tag == PYIB_TAG_TUPLE) {
        int32_t tuple = pyib_list_index(out);
        if (pyib_list_lengths[tuple] != 1) pyib_array_trap("numpy: out tuple must have exactly one entry");
        out_tag = pyib_list_tag_ptrs[tuple][0]; out = pyib_list_value_ptrs[tuple][0];
    }
    if (out_tag != PYIB_TAG_NONE && out_tag != PYIB_TAG_ARRAY) pyib_array_trap("numpy: out must be an ndarray or None");
    double a = pyib_numpy_array_operand(left, left_tag), b = pyib_numpy_array_operand(right, right_tag);
    bool a_owned = left_tag != PYIB_TAG_ARRAY, b_owned = right_tag != PYIB_TAG_ARRAY;
    if (a_owned != b_owned && (left_tag <= PYIB_TAG_BOOL || left_tag == PYIB_TAG_INT || right_tag <= PYIB_TAG_BOOL || right_tag == PYIB_TAG_INT)) {
        int32_t weak_tag = a_owned ? left_tag : right_tag;
        if (weak_tag == PYIB_TAG_INT || weak_tag == PYIB_TAG_FLOAT || weak_tag == PYIB_TAG_BOOL) {
            double weak = a_owned ? a : b, strong = a_owned ? b : a;
            int32_t dtype = pyib_array_dtype(strong);
            if (weak_tag == PYIB_TAG_BOOL) dtype = PYIB_DTYPE_BOOL;
            else if (weak_tag == PYIB_TAG_FLOAT && dtype != PYIB_DTYPE_F16) dtype = PYIB_DTYPE_F64;
            else if (weak_tag == PYIB_TAG_INT && dtype == PYIB_DTYPE_BOOL) dtype = PYIB_DTYPE_I64;
            if (weak_tag == PYIB_TAG_INT && dtype == PYIB_DTYPE_I8) {
                double value = pyib_array_scalar_value(weak);
                if (value < -128 || value > 127) pyib_array_trap("numpy: Python integer out of bounds for int8");
            }
            double cast = pyib_array_cast(weak, dtype);
            pyib_array_release(weak);
            if (a_owned) a = cast; else b = cast;
        }
    }
    double mask = numpy_mask(where, where_tag);
    double result = pyib_array_binary_into(a, b, op, out_tag == PYIB_TAG_NONE ? -1 : out, mask);
    if (a_owned) pyib_array_release(a);
    if (b_owned) pyib_array_release(b);
    if (where_tag != PYIB_TAG_ARRAY) pyib_array_release(mask);
    return result;
}

double pyib_numpy_reduce(double value, int32_t tag, int32_t op, double axis, int32_t axis_tag,
                         double keepdims, int32_t keepdims_tag, double dtype, int32_t dtype_tag,
                         double out, int32_t out_tag) {
    double input = pyib_numpy_array_operand(value, tag);
    int64_t axes[PYIB_ARRAY_MAX_NDIM];
    int32_t count = -1;
    if (axis_tag == PYIB_TAG_ARRAY) {
        int32_t axis_dtype = pyib_array_dtype(axis);
        if (axis_dtype != PYIB_DTYPE_I8 && axis_dtype != PYIB_DTYPE_I64) pyib_array_trap("numpy: axis needs an integer");
        axis = pyib_array_scalar_value(axis); axis_tag = PYIB_TAG_INT;
    }
    if (axis_tag == PYIB_TAG_INT) {
        if (pyib_array_ndim(input) == 0 && op != 1 && (axis == 0 || axis == -1)) count = 0;
        else { count = 1; axes[0] = (int64_t)axis; }
    }
    else if (axis_tag == PYIB_TAG_TUPLE) {
        int32_t tuple = pyib_list_index(axis);
        count = pyib_list_lengths[tuple];
        if (count > PYIB_ARRAY_MAX_NDIM) pyib_array_trap("numpy: too many reduction axes");
        for (int32_t i = 0; i < count; i++) {
            if (pyib_list_tag_ptrs[tuple][i] != PYIB_TAG_INT) pyib_array_trap("numpy: axis tuple needs integers");
            axes[i] = (int64_t)pyib_list_value_ptrs[tuple][i];
        }
    } else if (axis_tag != PYIB_TAG_NONE) pyib_array_trap("numpy: axis needs an integer, tuple or None");
    if (keepdims_tag != PYIB_TAG_BOOL && keepdims_tag != PYIB_TAG_INT) pyib_array_trap("numpy: keepdims needs an integer or bool");
    if (out_tag != PYIB_TAG_NONE && out_tag != PYIB_TAG_ARRAY) pyib_array_trap("numpy: reduction out needs an ndarray");
    int32_t wanted = pyib_array_dtype(input);
    if (op == 4 || op == 5) wanted = PYIB_DTYPE_BOOL;
    else if (op == 0 && (wanted == PYIB_DTYPE_BOOL || wanted == PYIB_DTYPE_I8)) wanted = PYIB_DTYPE_I64;
    else if (op == 1 && wanted != PYIB_DTYPE_F16 && wanted != PYIB_DTYPE_F64) wanted = PYIB_DTYPE_F64;
    if (op == 0 && dtype_tag == PYIB_TAG_NONE && out_tag == PYIB_TAG_ARRAY) wanted = pyib_array_promote_dtype(pyib_array_dtype(input), pyib_array_dtype(out));
    wanted = pyib_numpy_dtype_code(dtype, dtype_tag, wanted);
    /* Default half mean accumulates in float32; an explicit half dtype uses
     * the half sum loop, including rounding between outer chunks. */
    if (op == 1 && wanted == PYIB_DTYPE_F16 && dtype_tag != PYIB_TAG_NONE) op = 6;
    double result = pyib_array_reduce(input, op, count, axes, keepdims != 0, wanted, out_tag == PYIB_TAG_NONE ? -1 : out);
    if (tag != PYIB_TAG_ARRAY) pyib_array_release(input);
    return result;
}

void pyib_numpy_set_element(double id, double index, double value, int32_t tag) {
    if (tag == PYIB_TAG_ARRAY) pyib_array_set_scalar(id, index, value);
    else pyib_array_set(id, index, pyib_numpy_scalar_number(value, tag));
}

double pyib_numpy_astype(double value, double dtype, int32_t tag) {
    double result = pyib_numpy_array(value, PYIB_TAG_ARRAY, dtype, tag);
    if (!pyib_array_is_scalar(value)) return result;
    double scalar = pyib_array_scalar_copy(result);
    pyib_array_release(result);
    return scalar;
}

static int32_t numpy_casting(double casting, int32_t casting_tag) {
    if (casting_tag != PYIB_TAG_STRING) pyib_array_trap("numpy: casting needs a rule name");
    const char *rule = pyib_str_buffer(casting);
    int32_t mode = !strcmp(rule, "no") ? 0 : !strcmp(rule, "equiv") ? 1 : !strcmp(rule, "safe") ? 2 :
                   !strcmp(rule, "same_kind") ? 3 : !strcmp(rule, "unsafe") ? 4 : -1;
    if (mode < 0) pyib_array_trap("numpy: invalid casting rule");
    return mode;
}

double pyib_numpy_matmul(double left, int32_t left_tag, double right, int32_t right_tag,
                         double out, int32_t out_tag, double dtype, int32_t dtype_tag,
                         double casting, int32_t casting_tag) {
    if (out_tag == PYIB_TAG_TUPLE) {
        int32_t tuple = pyib_list_index(out);
        if (pyib_list_lengths[tuple] != 1) pyib_array_trap("numpy: out tuple must have exactly one entry");
        out_tag = pyib_list_tag_ptrs[tuple][0]; out = pyib_list_value_ptrs[tuple][0];
    }
    if (out_tag != PYIB_TAG_NONE && out_tag != PYIB_TAG_ARRAY) pyib_array_trap("numpy: matmul out must be an ndarray or None");
    int32_t wanted = pyib_numpy_dtype_code(dtype, dtype_tag, -1), mode = numpy_casting(casting, casting_tag);
    double a = pyib_numpy_array_operand(left, left_tag), b = pyib_numpy_array_operand(right, right_tag);
    double result = pyib_array_matmul(a, b, out_tag == PYIB_TAG_NONE ? -1 : out, wanted, mode);
    if (left_tag != PYIB_TAG_ARRAY) pyib_array_release(a);
    if (right_tag != PYIB_TAG_ARRAY) pyib_array_release(b);
    return result;
}

/* A sequence of array-like operands, or a single ndarray interpreted as a
 * sequence along its leading axis, as NumPy's join functions do. */
double pyib_numpy_join(double values, int32_t tag, bool stack,
                       double axis, int32_t axis_tag, double out, int32_t out_tag,
                       double dtype, int32_t dtype_tag, double casting, int32_t casting_tag) {
    int32_t count, list = -1;
    if (tag == PYIB_TAG_ARRAY) {
        if (!pyib_array_ndim(values)) pyib_array_trap("numpy: cannot iterate a 0-D join input");
        double extent = pyib_array_shape_at(values, 0);
        if (extent > INT32_MAX) pyib_array_trap("numpy: too many join inputs");
        count = (int32_t)extent;
    } else if (tag == PYIB_TAG_LIST || tag == PYIB_TAG_TUPLE) {
        list = pyib_list_index(values);
        count = pyib_list_lengths[list];
    } else { pyib_array_trap("numpy: join needs a sequence of arrays"); return 0; }
    if (!count) pyib_array_trap("numpy: need at least one array to join");
    int32_t join_axis;
    if (axis_tag == PYIB_TAG_NONE && !stack) join_axis = PYIB_ARRAY_MAX_NDIM;
    else {
        if (axis_tag == PYIB_TAG_ARRAY) {
            int32_t kind = pyib_array_dtype(axis);
            if (kind != PYIB_DTYPE_I8 && kind != PYIB_DTYPE_I64) pyib_array_trap("numpy: join axis needs an integer");
            axis = pyib_array_scalar_value(axis); axis_tag = PYIB_TAG_INT;
        }
        if (stack && axis_tag == PYIB_TAG_BOOL) axis_tag = PYIB_TAG_INT;
        if (axis_tag != PYIB_TAG_INT || axis < -PYIB_ARRAY_MAX_NDIM || axis >= PYIB_ARRAY_MAX_NDIM)
            pyib_array_trap("numpy: join axis needs an integer within the supported rank");
        join_axis = (int32_t)axis;
    }
    if (out_tag != PYIB_TAG_NONE && out_tag != PYIB_TAG_ARRAY) pyib_array_trap("numpy: join out needs an ndarray");
    int32_t wanted = pyib_numpy_dtype_code(dtype, dtype_tag, -1);
    int32_t mode = numpy_casting(casting, casting_tag);
    double *inputs = malloc((size_t)count * sizeof(double));
    bool *owned = malloc((size_t)count * sizeof(bool));
    if (!inputs || !owned) pyib_array_trap("numpy: out of memory joining arrays");
    for (int32_t k = 0; k < count; k++) {
        if (list < 0) {
            inputs[k] = pyib_array_ndim(values) == 1 ? pyib_array_scalar_element(values, (double)k) : pyib_array_row(values, (double)k);
            owned[k] = true;
        } else {
            int32_t item_tag = pyib_list_tag_ptrs[list][k];
            inputs[k] = pyib_numpy_array_operand(pyib_list_value_ptrs[list][k], item_tag);
            owned[k] = item_tag != PYIB_TAG_ARRAY;
        }
    }
    double result = pyib_array_join(count, inputs, join_axis, stack, wanted, out_tag == PYIB_TAG_NONE ? -1 : out, mode);
    for (int32_t k = 0; k < count; k++) if (owned[k]) pyib_array_release(inputs[k]);
    free(inputs); free(owned);
    return result;
}
