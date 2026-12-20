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
#include <stdio.h>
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
    if (tag == PYIB_TAG_BIGINT) return pyib_bigint_to_double(value, tag);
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
/* `w[:, a:b]` from generated code: three tagged values per axis, a slice's
 * start/stop/step or an integer repeated. Tags are checked here, where the
 * table constants live; the view itself is `pyib_array_basic_index`. */
double pyib_numpy_index_parts(double id, int32_t id_tag, int32_t count, const uint8_t *slices,
                              const double *values, const int32_t *tags) {
    if (id_tag != PYIB_TAG_ARRAY) pyib_array_trap("numpy: indexing with a slice and another axis needs an ndarray");
    if (count > PYIB_ARRAY_MAX_NDIM) pyib_array_trap("numpy: too many indices");
    /* An Ellipsis stands for as many whole slices as the axes the other
     * parts leave; a None (np.newaxis) in an integer position adds an axis of
     * length one and consumes none. */
    int32_t rank = pyib_array_ndim(id);
    int32_t consumed = 0, ellipses = 0;
    for (int32_t axis = 0; axis < count; axis++) {
        if (slices[axis] == PYIB_INDEX_ELLIPSIS) ellipses++;
        else if (slices[axis] != PYIB_INDEX_SLICE && tags[axis * 3] == PYIB_TAG_NONE) continue;
        else consumed++;
    }
    if (ellipses > 1) pyib_array_trap("numpy: an index can only have a single ellipsis ('...')");
    if (consumed > rank) pyib_array_trap("numpy: too many indices for array");
    int32_t fill = ellipses ? rank - consumed : 0;
    enum { CAP = 2 * PYIB_ARRAY_MAX_NDIM };
    uint8_t kind[CAP], omitted[CAP];
    int64_t start[CAP], stop[CAP], step[CAP];
    int32_t parts = 0;
    for (int32_t axis = 0; axis < count; axis++) {
        if (slices[axis] == PYIB_INDEX_ELLIPSIS) {
            for (int32_t whole = 0; whole < fill; whole++, parts++) {
                kind[parts] = PYIB_INDEX_SLICE;
                omitted[parts] = 7;
                start[parts] = stop[parts] = 0;
                step[parts] = 1;
            }
            continue;
        }
        if (parts >= CAP) pyib_array_trap("numpy: too many indices");
        bool slice = slices[axis] == PYIB_INDEX_SLICE;
        omitted[parts] = 0;
        if (!slice && tags[axis * 3] == PYIB_TAG_NONE) {
            kind[parts] = PYIB_INDEX_NEWAXIS;
            start[parts] = stop[parts] = step[parts] = 0;
            parts++;
            continue;
        }
        kind[parts] = slice ? PYIB_INDEX_SLICE : PYIB_INDEX_INTEGER;
        int64_t *bounds[3] = {&start[parts], &stop[parts], &step[parts]};
        for (int32_t part = 0; part < 3; part++) {
            int32_t tag = tags[axis * 3 + part];
            *bounds[part] = 0;
            if (!slice) {
                /* NumPy reads a bool here as a mask, not as 0/1. */
                if (tag == PYIB_TAG_BOOL) pyib_array_trap("numpy: a boolean index is not supported");
                if (tag != PYIB_TAG_INT) pyib_array_trap("numpy: only integers, slices (`:`), ellipsis (`...`), numpy.newaxis (`None`) and integer or boolean arrays are valid indices");
                *bounds[part] = (int64_t)values[axis * 3 + part];
            } else if (tag == PYIB_TAG_NONE) {
                omitted[parts] |= (uint8_t)(1 << part);
            } else if (tag == PYIB_TAG_INT || tag == PYIB_TAG_BOOL) {
                *bounds[part] = (int64_t)values[axis * 3 + part];
            } else {
                pyib_array_trap("numpy: slice indices must be integers or None");
            }
        }
        parts++;
    }
    return pyib_array_basic_index(id, parts, kind, start, stop, step, omitted);
}

/* `array[key]` where the key was built at run time -- a tuple handed through a
 * call, `self.data[key]` inside a `__getitem__`. Each element is an integer, a
 * slice object (`TAG_SLICE`, a row of start, stop and step) or None, and goes
 * to the same parts an index written in place does. A bare slice object is a
 * one-element key. */
double pyib_array_index_key(double id, double key, int32_t key_tag) {
    int32_t count = 1;
    const double *items = &key;
    const int32_t *item_tags = &key_tag;
    if (key_tag == PYIB_TAG_TUPLE) {
        int32_t row = pyib_list_index(key);
        count = pyib_list_lengths[row];
        items = pyib_list_value_ptrs[row];
        item_tags = pyib_list_tag_ptrs[row];
    }
    enum { CAP = 2 * PYIB_ARRAY_MAX_NDIM };
    if (count > CAP) pyib_array_trap("numpy: too many indices");
    uint8_t slices[CAP];
    double values[3 * CAP];
    int32_t tags[3 * CAP];
    for (int32_t axis = 0; axis < count; axis++) {
        double value = items[axis];
        int32_t tag = item_tags[axis];
        if (tag == PYIB_TAG_SLICE) {
            int32_t parts = pyib_list_index(value);
            slices[axis] = PYIB_INDEX_SLICE;
            for (int32_t part = 0; part < 3; part++) {
                values[axis * 3 + part] = pyib_list_value_ptrs[parts][part];
                tags[axis * 3 + part] = pyib_list_tag_ptrs[parts][part];
            }
        } else {
            if (tag != PYIB_TAG_INT && tag != PYIB_TAG_BOOL && tag != PYIB_TAG_NONE)
                pyib_array_trap("numpy: only integers, slices and None are valid indices");
            slices[axis] = PYIB_INDEX_INTEGER;
            for (int32_t part = 0; part < 3; part++) {
                values[axis * 3 + part] = value;
                tags[axis * 3 + part] = tag;
            }
        }
    }
    return pyib_numpy_index_parts(id, PYIB_TAG_ARRAY, count, slices, values, tags);
}

/* Whether a run-time tuple key holds a slice or a None, the elements the
 * integer-only `tuple_index` cannot take. */
static bool key_needs_parts(double index) {
    int32_t tuple = pyib_list_index(index);
    for (int32_t axis = 0; axis < pyib_list_lengths[tuple]; axis++) {
        int32_t tag = pyib_list_tag_ptrs[tuple][axis];
        if (tag == PYIB_TAG_SLICE || tag == PYIB_TAG_NONE) return true;
    }
    return false;
}

/* `a[rows, cols]` with integer arrays (or lists, or ints) for every axis:
 * NumPy's advanced indexing, gathering `a[rows[i], cols[i]]` into a 1-D array
 * of the source's dtype. The index arrays broadcast in the simple way: each is
 * one-dimensional of a common length, or a single int. NaN when the tuple is
 * not of that shape, so the basic path runs. */
static double advanced_tuple_index(double id, double index) {
    int32_t tuple = pyib_list_index(index);
    int32_t count = pyib_list_lengths[tuple];
    bool any_array = false;
    for (int32_t axis = 0; axis < count; axis++) {
        int32_t tag = pyib_list_tag_ptrs[tuple][axis];
        if (tag == PYIB_TAG_ARRAY || tag == PYIB_TAG_LIST) any_array = true;
        else if (tag != PYIB_TAG_INT) return NAN;
    }
    if (!any_array) return NAN;
    if (count != pyib_array_ndim(id) || count > PYIB_ARRAY_MAX_NDIM)
        pyib_array_trap("numpy: advanced indexing needs one integer array per axis");
    double operands[PYIB_ARRAY_MAX_NDIM];
    bool owned[PYIB_ARRAY_MAX_NDIM];
    int64_t length = -1;
    for (int32_t axis = 0; axis < count; axis++) {
        int32_t tag = pyib_list_tag_ptrs[tuple][axis];
        double value = pyib_list_value_ptrs[tuple][axis];
        owned[axis] = false;
        operands[axis] = value;
        if (tag == PYIB_TAG_INT) continue;
        if (tag == PYIB_TAG_LIST) { operands[axis] = pyib_numpy_array_operand(value, tag); owned[axis] = true; }
        int32_t dtype = pyib_array_dtype(operands[axis]);
        if (pyib_array_ndim(operands[axis]) != 1 || (dtype != PYIB_DTYPE_I64 && dtype != PYIB_DTYPE_I8))
            pyib_array_trap("numpy: advanced indexing needs one-dimensional integer arrays");
        int64_t size = (int64_t)pyib_array_size(operands[axis]);
        if (length >= 0 && size != length)
            pyib_array_trap("numpy: shape mismatch: indexing arrays could not be broadcast together");
        length = size;
    }
    double result = pyib_array_new(pyib_array_dtype(id), 1, (double)length, 0);
    for (int64_t i = 0; i < length; i++) {
        int64_t at[PYIB_ARRAY_MAX_NDIM];
        for (int32_t axis = 0; axis < count; axis++) {
            int32_t tag = pyib_list_tag_ptrs[tuple][axis];
            double raw = tag == PYIB_TAG_INT ? pyib_list_value_ptrs[tuple][axis] : pyib_array_get(operands[axis], (double)i);
            int64_t extent = (int64_t)pyib_array_shape_at(id, axis);
            int64_t position = (int64_t)raw < 0 ? (int64_t)raw + extent : (int64_t)raw;
            if (position < 0 || position >= extent) pyib_array_trap("numpy: index out of bounds");
            at[axis] = position;
        }
        double element = pyib_array_index_tuple(id, count, at);
        pyib_array_set(result, (double)i, pyib_array_scalar_value(element));
        pyib_array_release(element);
    }
    for (int32_t axis = 0; axis < count; axis++) if (owned[axis]) pyib_array_release(operands[axis]);
    return result;
}

double pyib_numpy_scalar_index(double id, double index, int32_t tag) {
    if (tag == PYIB_TAG_SLICE) return pyib_array_index_key(id, index, tag);
    if (tag == PYIB_TAG_TUPLE) {
        double gathered = advanced_tuple_index(id, index);
        if (!isnan(gathered)) return gathered;
    }
    double view = tag == PYIB_TAG_TUPLE && key_needs_parts(index)
        ? pyib_array_index_key(id, index, tag) : tuple_index(id, index, tag);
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
    else if (tag == PYIB_TAG_FLOAT && dtype != PYIB_DTYPE_F16 && dtype != PYIB_DTYPE_F32) dtype = PYIB_DTYPE_F64;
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
            else if (weak_tag == PYIB_TAG_FLOAT && dtype != PYIB_DTYPE_F16 && dtype != PYIB_DTYPE_F32)
                dtype = PYIB_DTYPE_F64;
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

/* `left op= right` with an array on the left. An ndarray is updated in its own
 * buffer and stays the same object, which every other name for it sees. A
 * NumPy scalar is immutable, so -- as in NumPy -- the name is rebound to a
 * fresh `left op right`: `t = np.float64(0.5); t += v` must not try to write
 * into `t`. Returns the value the name holds afterwards. */
double pyib_numpy_inplace(double left, int32_t left_tag, double right, int32_t right_tag, int32_t op) {
    if (left_tag != PYIB_TAG_ARRAY || pyib_array_is_scalar(left))
        return pyib_numpy_binary(left, left_tag, right, right_tag, op, 0, PYIB_TAG_NONE, 1, PYIB_TAG_BOOL);
    pyib_numpy_binary(left, left_tag, right, right_tag, op, left, PYIB_TAG_ARRAY, 1, PYIB_TAG_BOOL);
    return left;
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
    else if (op == 1 && wanted != PYIB_DTYPE_F16 && wanted != PYIB_DTYPE_F32 && wanted != PYIB_DTYPE_F64)
        wanted = PYIB_DTYPE_F64;
    if (op == 0 && dtype_tag == PYIB_TAG_NONE && out_tag == PYIB_TAG_ARRAY) wanted = pyib_array_promote_dtype(pyib_array_dtype(input), pyib_array_dtype(out));
    /* NumPy's mean sums through `add.reduce(..., out=out)` with no dtype for a
     * float32 input, so the loop dtype comes from promoting with `out`: a
     * float64 out accumulates in float64. */
    if (op == 1 && dtype_tag == PYIB_TAG_NONE && out_tag == PYIB_TAG_ARRAY && wanted == PYIB_DTYPE_F32)
        wanted = pyib_array_promote_dtype(PYIB_DTYPE_F32, pyib_array_dtype(out));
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

/* ---------------------------------------------------------- safetensors */

/* A safetensors file is an 8-byte little-endian header length, a JSON header,
 * then raw little-endian tensor data. The header maps each tensor name to
 * {"dtype", "shape", "data_offsets": [begin, end]} relative to the data, plus
 * an optional "__metadata__" object of strings. This reader parses exactly
 * that shape of JSON -- nothing else is valid in a header -- and reads each
 * tensor straight into a new array.
 *
 * dtypes: F64, F32, F16, I64, I8 and BOOL load as themselves. Other dtypes
 * (BF16, the unsigned and 16/32-bit integers, the F8 formats) stop with a
 * message naming them. Keys go into the dict in sorted order. */

typedef struct { const char *at; const char *end; } SafeJson;

static void sj_space(SafeJson *j) {
    while (j->at < j->end && (*j->at == ' ' || *j->at == '\t' || *j->at == '\n' || *j->at == '\r')) j->at++;
}

static bool sj_take(SafeJson *j, char c) {
    sj_space(j);
    if (j->at < j->end && *j->at == c) { j->at++; return true; }
    return false;
}

static int sj_hex(char c) {
    if (c >= '0' && c <= '9') return c - '0';
    if (c >= 'a' && c <= 'f') return c - 'a' + 10;
    if (c >= 'A' && c <= 'F') return c - 'A' + 10;
    return -1;
}

static bool sj_hex4(SafeJson *j, uint32_t *out) {
    if (j->end - j->at < 4) return false;
    uint32_t value = 0;
    for (int i = 0; i < 4; i++) {
        int digit = sj_hex(j->at[i]);
        if (digit < 0) return false;
        value = value * 16 + (uint32_t)digit;
    }
    j->at += 4;
    *out = value;
    return true;
}

/* A JSON string, unescaped to UTF-8 in a fresh buffer the caller frees. */
static bool sj_string(SafeJson *j, char **out, size_t *length) {
    sj_space(j);
    if (j->at >= j->end || *j->at != '"') return false;
    j->at++;
    size_t cap = (size_t)(j->end - j->at) + 1, n = 0;
    char *text = malloc(cap * 2 + 4);
    if (!text) return false;
    while (j->at < j->end && *j->at != '"') {
        unsigned char c = (unsigned char)*j->at++;
        if (c < 0x20) { free(text); return false; }
        if (c != '\\') { text[n++] = (char)c; continue; }
        if (j->at >= j->end) { free(text); return false; }
        char e = *j->at++;
        uint32_t code;
        switch (e) {
        case '"': text[n++] = '"'; break;
        case '\\': text[n++] = '\\'; break;
        case '/': text[n++] = '/'; break;
        case 'b': text[n++] = '\b'; break;
        case 'f': text[n++] = '\f'; break;
        case 'n': text[n++] = '\n'; break;
        case 'r': text[n++] = '\r'; break;
        case 't': text[n++] = '\t'; break;
        case 'u':
            if (!sj_hex4(j, &code)) { free(text); return false; }
            if (code >= 0xD800 && code <= 0xDBFF) {
                uint32_t low;
                if (j->end - j->at < 2 || j->at[0] != '\\' || j->at[1] != 'u') { free(text); return false; }
                j->at += 2;
                if (!sj_hex4(j, &low) || low < 0xDC00 || low > 0xDFFF) { free(text); return false; }
                code = 0x10000 + ((code - 0xD800) << 10) + (low - 0xDC00);
            } else if (code >= 0xDC00 && code <= 0xDFFF) { free(text); return false; }
            if (code < 0x80) text[n++] = (char)code;
            else if (code < 0x800) { text[n++] = (char)(0xC0 | (code >> 6)); text[n++] = (char)(0x80 | (code & 0x3F)); }
            else if (code < 0x10000) {
                text[n++] = (char)(0xE0 | (code >> 12)); text[n++] = (char)(0x80 | ((code >> 6) & 0x3F));
                text[n++] = (char)(0x80 | (code & 0x3F));
            } else {
                text[n++] = (char)(0xF0 | (code >> 18)); text[n++] = (char)(0x80 | ((code >> 12) & 0x3F));
                text[n++] = (char)(0x80 | ((code >> 6) & 0x3F)); text[n++] = (char)(0x80 | (code & 0x3F));
            }
            break;
        default: free(text); return false;
        }
    }
    if (j->at >= j->end) { free(text); return false; }
    j->at++;
    text[n] = 0;
    *out = text;
    *length = n;
    return true;
}

/* A non-negative integer (shapes and offsets are unsigned in the format). */
static bool sj_count(SafeJson *j, int64_t *out) {
    sj_space(j);
    if (j->at >= j->end || *j->at < '0' || *j->at > '9') return false;
    if (*j->at == '0' && j->at + 1 < j->end && j->at[1] >= '0' && j->at[1] <= '9') return false;
    int64_t value = 0;
    while (j->at < j->end && *j->at >= '0' && *j->at <= '9') {
        int digit = *j->at++ - '0';
        if (value > (INT64_MAX - digit) / 10) return false;
        value = value * 10 + digit;
    }
    *out = value;
    return true;
}

/* Skip any JSON value; only "__metadata__" needs it. */
static bool sj_skip(SafeJson *j, int depth) {
    if (depth > 64) return false;
    sj_space(j);
    if (j->at >= j->end) return false;
    char c = *j->at;
    if (c == '"') { char *text; size_t n; if (!sj_string(j, &text, &n)) return false; free(text); return true; }
    if (c == '{' || c == '[') {
        char close = c == '{' ? '}' : ']';
        j->at++;
        if (sj_take(j, close)) return true;
        for (;;) {
            if (c == '{') {
                char *key; size_t n;
                if (!sj_string(j, &key, &n)) return false;
                free(key);
                if (!sj_take(j, ':')) return false;
            }
            if (!sj_skip(j, depth + 1)) return false;
            if (sj_take(j, close)) return true;
            if (!sj_take(j, ',')) return false;
        }
    }
    const char *start = j->at;
    while (j->at < j->end && *j->at && (strchr("+-.eE0123456789", *j->at) || (*j->at >= 'a' && *j->at <= 'z'))) j->at++;
    return j->at > start;
}

typedef struct {
    char *name;
    size_t name_length;
    int32_t dtype;      /* pyib dtype of the result */
    int32_t source;     /* bytes per stored element */
    int32_t ndim;
    int64_t shape[PYIB_ARRAY_MAX_NDIM];
    int64_t begin, end;
} SafeTensor;

static bool safetensor_dtype(const char *name, SafeTensor *t) {
    if (!strcmp(name, "F64")) { t->dtype = PYIB_DTYPE_F64; t->source = 8; }
    else if (!strcmp(name, "F32")) { t->dtype = PYIB_DTYPE_F32; t->source = 4; }
    else if (!strcmp(name, "F16")) { t->dtype = PYIB_DTYPE_F16; t->source = 2; }
    else if (!strcmp(name, "I64")) { t->dtype = PYIB_DTYPE_I64; t->source = 8; }
    else if (!strcmp(name, "I8")) { t->dtype = PYIB_DTYPE_I8; t->source = 1; }
    else if (!strcmp(name, "BOOL")) { t->dtype = PYIB_DTYPE_BOOL; t->source = 1; }
    else if (!strcmp(name, "BF16") || !strcmp(name, "I32") || !strcmp(name, "I16") ||
             !strcmp(name, "U8") || !strcmp(name, "U16") || !strcmp(name, "U32") ||
             !strcmp(name, "U64") || !strncmp(name, "F8_", 3)) {
        char message[96];
        snprintf(message, sizeof message, "pyib: safetensors dtype %s is not supported", name);
        pyib_array_trap(message);
    } else return false;
    return true;
}

/* One tensor's {"dtype", "shape", "data_offsets"} object, in any key order. */
static bool safetensor_entry(SafeJson *j, SafeTensor *t) {
    if (!sj_take(j, '{')) return false;
    bool dtype = false, shape = false, offsets = false;
    if (sj_take(j, '}')) return false;
    for (;;) {
        char *key; size_t n;
        if (!sj_string(j, &key, &n) || !sj_take(j, ':')) return false;
        bool ok = true;
        if (!strcmp(key, "dtype") && !dtype) {
            char *text; size_t length;
            ok = sj_string(j, &text, &length);
            if (ok) { ok = safetensor_dtype(text, t); free(text); }
            dtype = true;
        } else if (!strcmp(key, "shape") && !shape) {
            t->ndim = 0;
            ok = sj_take(j, '[');
            if (ok && !sj_take(j, ']')) {
                for (;;) {
                    if (t->ndim == PYIB_ARRAY_MAX_NDIM || !sj_count(j, &t->shape[t->ndim])) { ok = false; break; }
                    t->ndim++;
                    if (sj_take(j, ']')) break;
                    if (!sj_take(j, ',')) { ok = false; break; }
                }
            }
            shape = true;
        } else if (!strcmp(key, "data_offsets") && !offsets) {
            ok = sj_take(j, '[') && sj_count(j, &t->begin) && sj_take(j, ',') &&
                 sj_count(j, &t->end) && sj_take(j, ']');
            offsets = true;
        } else ok = false;
        free(key);
        if (!ok) return false;
        if (sj_take(j, '}')) break;
        if (!sj_take(j, ',')) return false;
    }
    return dtype && shape && offsets;
}

static int safetensor_order(const void *left, const void *right) {
    const SafeTensor *a = left, *b = right;
    size_t common = a->name_length < b->name_length ? a->name_length : b->name_length;
    int c = memcmp(a->name, b->name, common);
    if (c) return c;
    return a->name_length < b->name_length ? -1 : a->name_length > b->name_length;
}

static void safetensors_free(SafeTensor *tensors, int32_t count) {
    for (int32_t i = 0; i < count; i++) free(tensors[i].name);
    free(tensors);
}

double pyib_safetensors_load(double path, int32_t *status) {
    *status = 0;
    FILE *file = fopen(pyib_str_buffer(path), "rb");
    if (!file) { *status = 1; return 0; }
    unsigned char prefix[8];
    if (fseek(file, 0, SEEK_END) != 0) { fclose(file); *status = 1; return 0; }
    long file_size = ftell(file);
    if (file_size < 0 || fseek(file, 0, SEEK_SET) != 0) { fclose(file); *status = 1; return 0; }
    if (fread(prefix, 1, 8, file) != 8) { int failed = ferror(file); fclose(file); *status = failed ? 1 : 2; return 0; }
    uint64_t header_length = 0;
    for (int i = 7; i >= 0; i--) header_length = (header_length << 8) | prefix[i];
    /* The package's own ceiling on header size. */
    if (header_length < 2 || header_length > 100000000 || header_length > (uint64_t)file_size - 8) {
        fclose(file); *status = 2; return 0;
    }
    char *header = malloc((size_t)header_length);
    if (!header) { fclose(file); pyib_array_trap("array: out of memory"); }
    if (fread(header, 1, (size_t)header_length, file) != header_length) {
        int failed = ferror(file); free(header); fclose(file); *status = failed ? 1 : 2; return 0;
    }
    int64_t data_length = (int64_t)file_size - 8 - (int64_t)header_length;

    SafeJson j = {header, header + header_length};
    int32_t count = 0, capacity = 16;
    SafeTensor *tensors = calloc((size_t)capacity, sizeof *tensors);
    bool ok = tensors && sj_take(&j, '{');
    if (ok && !sj_take(&j, '}')) {
        for (;;) {
            char *name; size_t length;
            if (!sj_string(&j, &name, &length) || !sj_take(&j, ':')) { ok = false; break; }
            if (!strcmp(name, "__metadata__")) {
                free(name);
                if (!sj_skip(&j, 0)) { ok = false; break; }
            } else {
                if (count == capacity) {
                    SafeTensor *grown = realloc(tensors, (size_t)capacity * 2 * sizeof *tensors);
                    if (!grown) { free(name); ok = false; break; }
                    tensors = grown;
                    memset(tensors + capacity, 0, (size_t)capacity * sizeof *tensors);
                    capacity *= 2;
                }
                SafeTensor *t = &tensors[count++];
                t->name = name;
                t->name_length = length;
                if (!safetensor_entry(&j, t)) { ok = false; break; }
            }
            if (sj_take(&j, '}')) break;
            if (!sj_take(&j, ',')) { ok = false; break; }
        }
    }
    sj_space(&j);
    if (ok && j.at != j.end) ok = false;
    free(header);
    /* Every tensor's bytes must be exactly its shape at its dtype, inside the
     * data section. A duplicate name is not a valid header either. */
    for (int32_t i = 0; ok && i < count; i++) {
        SafeTensor *t = &tensors[i];
        int64_t elements = 1;
        for (int32_t axis = 0; axis < t->ndim; axis++) {
            if (t->shape[axis] && elements > INT64_MAX / t->shape[axis]) { ok = false; break; }
            elements *= t->shape[axis];
        }
        if (!ok || elements > INT64_MAX / t->source || t->begin > t->end || t->end > data_length ||
            t->end - t->begin != elements * t->source) ok = false;
    }
    if (ok && count > 1) {
        qsort(tensors, (size_t)count, sizeof *tensors, safetensor_order);
        for (int32_t i = 1; i < count; i++)
            if (!safetensor_order(&tensors[i - 1], &tensors[i])) ok = false;
    }
    if (!ok) {
        if (tensors) safetensors_free(tensors, count);
        fclose(file);
        *status = 2;
        return 0;
    }

    double dict = pyib_dict_new();
    long data_start = 8 + (long)header_length;
    for (int32_t i = 0; i < count; i++) {
        SafeTensor *t = &tensors[i];
        double array = pyib_array_new_shape(t->dtype, t->ndim, t->shape);
        void *buffer = pyib_array_buffer(array);
        size_t bytes = (size_t)(t->end - t->begin);
        bool read = true;
        if (bytes) {
            read = fseek(file, data_start + (long)t->begin, SEEK_SET) == 0;
            if (read) {
                read = fread(buffer, 1, bytes, file) == bytes;
                if (read && t->dtype == PYIB_DTYPE_BOOL)
                    for (size_t k = 0; k < bytes; k++) ((uint8_t *)buffer)[k] = ((uint8_t *)buffer)[k] != 0;
            }
        }
        if (!read) {
            int failed = ferror(file);
            pyib_array_release(array);
            safetensors_free(tensors, count);
            fclose(file);
            *status = failed ? 1 : 2;
            return dict;
        }
        double key = pyib_str_new(t->name, (int32_t)t->name_length);
        pyib_dict_store(dict, key, PYIB_TAG_STRING, array, PYIB_TAG_ARRAY);
    }
    safetensors_free(tensors, count);
    fclose(file);
    return dict;
}

/* ------------------------------------- argmax, where, tril, var (NumPy) */

static bool numpy_flag(double value, int32_t tag, const char *what) {
    if (tag != PYIB_TAG_BOOL && tag != PYIB_TAG_INT) pyib_array_trap(what);
    return value != 0;
}

/* An integer axis or None; an int8/int64 0-d array counts as an integer. */
static bool numpy_single_axis(double axis, int32_t axis_tag, int64_t *out) {
    if (axis_tag == PYIB_TAG_ARRAY) {
        int32_t dtype = pyib_array_dtype(axis);
        if (dtype != PYIB_DTYPE_I8 && dtype != PYIB_DTYPE_I64) pyib_array_trap("numpy: axis needs an integer");
        axis = pyib_array_scalar_value(axis);
        axis_tag = PYIB_TAG_INT;
    }
    if (axis_tag == PYIB_TAG_NONE) return false;
    if (axis_tag != PYIB_TAG_INT) pyib_array_trap("numpy: axis needs an integer or None");
    *out = (int64_t)axis;
    return true;
}

/* `np.argmax(a, axis=None, keepdims=False)` and `np.argmin`. */
double pyib_numpy_arg_reduce(double value, int32_t tag, int32_t want_max, double axis, int32_t axis_tag,
                             double keepdims, int32_t keepdims_tag) {
    double input = pyib_numpy_array_operand(value, tag);
    int64_t which = 0;
    bool given = numpy_single_axis(axis, axis_tag, &which);
    bool keep = numpy_flag(keepdims, keepdims_tag, "numpy: keepdims needs an integer or bool");
    double result = pyib_array_arg_reduce(input, want_max != 0, given, which, keep);
    if (tag != PYIB_TAG_ARRAY) pyib_array_release(input);
    return result;
}

/* The operands of a two-input operation, with a Python scalar on one side
 * taking the other side's dtype as NumPy 2's weak promotion has it -- the
 * rule `pyib_numpy_binary` applies. `*a_owned`/`*b_owned` say which the
 * caller must release. */
static void numpy_weak_pair(double left, int32_t left_tag, double right, int32_t right_tag,
                            double *a, double *b, bool *a_owned, bool *b_owned) {
    *a = pyib_numpy_array_operand(left, left_tag);
    *b = pyib_numpy_array_operand(right, right_tag);
    *a_owned = left_tag != PYIB_TAG_ARRAY;
    *b_owned = right_tag != PYIB_TAG_ARRAY;
    if (*a_owned == *b_owned) return;
    int32_t weak_tag = *a_owned ? left_tag : right_tag;
    if (weak_tag != PYIB_TAG_INT && weak_tag != PYIB_TAG_FLOAT && weak_tag != PYIB_TAG_BOOL) return;
    double weak = *a_owned ? *a : *b, strong = *a_owned ? *b : *a;
    int32_t dtype = pyib_array_dtype(strong);
    if (weak_tag == PYIB_TAG_BOOL) dtype = PYIB_DTYPE_BOOL;
    else if (weak_tag == PYIB_TAG_FLOAT && dtype != PYIB_DTYPE_F16 && dtype != PYIB_DTYPE_F32)
        dtype = PYIB_DTYPE_F64;
    else if (weak_tag == PYIB_TAG_INT && dtype == PYIB_DTYPE_BOOL) dtype = PYIB_DTYPE_I64;
    if (weak_tag == PYIB_TAG_INT && dtype == PYIB_DTYPE_I8) {
        double number = pyib_array_scalar_value(weak);
        if (number < -128 || number > 127) pyib_array_trap("numpy: Python integer out of bounds for int8");
    }
    double cast = pyib_array_cast(weak, dtype);
    pyib_array_release(weak);
    if (*a_owned) *a = cast; else *b = cast;
}

/* `np.where(condition, x, y)`. The one-argument form, which is `nonzero`, is
 * refused by the compiler before this is reached. */
double pyib_numpy_where(double condition, int32_t condition_tag, double x, int32_t x_tag,
                        double y, int32_t y_tag) {
    double c = pyib_numpy_array_operand(condition, condition_tag);
    double a, b;
    bool a_owned, b_owned;
    numpy_weak_pair(x, x_tag, y, y_tag, &a, &b, &a_owned, &b_owned);
    int32_t dtype = pyib_array_promote_dtype(pyib_array_dtype(a), pyib_array_dtype(b));
    double result = pyib_array_where(c, a, b, dtype);
    if (condition_tag != PYIB_TAG_ARRAY) pyib_array_release(c);
    if (a_owned) pyib_array_release(a);
    if (b_owned) pyib_array_release(b);
    return result;
}

/* An index operand: a 0-d integer array (`np.argmax(a)`, `order[-1]`) is an
 * int, as `operator.index` makes it; anything else passes through for the
 * caller's own checks, a mask or an index array among them. */
double pyib_numpy_index_operand(double value, int32_t tag, int32_t *out_tag) {
    *out_tag = tag;
    if (tag != PYIB_TAG_ARRAY || !pyib_array_is_scalar(value)) return value;
    int32_t dtype = pyib_array_dtype(value);
    if (dtype != PYIB_DTYPE_I64 && dtype != PYIB_DTYPE_I8) return value;
    *out_tag = PYIB_TAG_INT;
    return pyib_array_scalar_value(value);
}

/* `np.argsort(a, axis=-1)`. */
double pyib_numpy_argsort(double value, int32_t tag, double axis, int32_t axis_tag) {
    double input = pyib_numpy_array_operand(value, tag);
    int64_t which = 0;
    bool given = numpy_single_axis(axis, axis_tag, &which);
    double result = pyib_array_argsort(input, given, which);
    if (tag != PYIB_TAG_ARRAY) pyib_array_release(input);
    return result;
}

/* `np.tril(m, k=0)`. */
double pyib_numpy_tril(double value, int32_t tag, double k, int32_t k_tag) {
    if (k_tag != PYIB_TAG_INT && k_tag != PYIB_TAG_BOOL) pyib_array_trap("numpy: tril's k needs an integer");
    double input = pyib_numpy_array_operand(value, tag);
    double result = pyib_array_tril(input, (int64_t)k);
    if (tag != PYIB_TAG_ARRAY) pyib_array_release(input);
    return result;
}

/* `np.std(...)`: NumPy's `_std`, the square root of `_var`'s result. */
double pyib_numpy_std(double value, int32_t tag, double axis, int32_t axis_tag, double ddof,
                      int32_t ddof_tag, double keepdims, int32_t keepdims_tag) {
    double variance = pyib_numpy_var(value, tag, axis, axis_tag, ddof, ddof_tag, keepdims, keepdims_tag);
    double result = pyib_array_unary(variance, 2 /* sqrt */);
    pyib_array_release(variance);
    return result;
}

/* `np.triu(m, k=0)`. */
double pyib_numpy_triu(double value, int32_t tag, double k, int32_t k_tag) {
    if (k_tag != PYIB_TAG_INT && k_tag != PYIB_TAG_BOOL) pyib_array_trap("numpy: triu's k needs an integer");
    double input = pyib_numpy_array_operand(value, tag);
    double result = pyib_array_triu(input, (int64_t)k);
    if (tag != PYIB_TAG_ARRAY) pyib_array_release(input);
    return result;
}

/* The dtype `np.full` infers from a Python fill value, as NumPy does for a
 * scalar: bool, int64 or float64. */
static int32_t fill_dtype(int32_t fill_tag) {
    switch (fill_tag) {
    case PYIB_TAG_BOOL: return PYIB_DTYPE_BOOL;
    case PYIB_TAG_INT: return PYIB_DTYPE_I64;
    case PYIB_TAG_FLOAT: return PYIB_DTYPE_F64;
    default: pyib_array_trap("numpy: full's fill_value must be a bool, int or float");
    }
    return PYIB_DTYPE_F64;
}

static double fill_array(double result, double fill) {
    int64_t size = (int64_t)pyib_array_size(result);
    for (int64_t i = 0; i < size; i++) pyib_array_set(result, (double)i, fill);
    return result;
}

/* `np.full(shape, fill_value, dtype=None)`. */
double pyib_numpy_full_value(double shape, int32_t shape_tag, double fill, int32_t fill_tag,
                             double dtype, int32_t dtype_tag) {
    int64_t extents[PYIB_ARRAY_MAX_NDIM];
    int32_t ndim = numpy_shape(shape, shape_tag, extents);
    int32_t inferred = fill_dtype(fill_tag);
    int32_t wanted = pyib_numpy_dtype_code(dtype, dtype_tag, inferred);
    return fill_array(pyib_array_new_shape(wanted, ndim, extents), fill);
}

/* `np.full_like(a, fill_value, dtype=None)` (and zeros_like/ones_like): a's
 * shape, and a's dtype unless one is given. */
double pyib_numpy_full_like(double value, int32_t tag, double fill, int32_t fill_tag,
                            double dtype, int32_t dtype_tag) {
    (void)fill_dtype(fill_tag);
    double input = pyib_numpy_array_operand(value, tag);
    int32_t ndim = pyib_array_ndim(input);
    int64_t extents[PYIB_ARRAY_MAX_NDIM];
    for (int32_t axis = 0; axis < ndim; axis++) extents[axis] = (int64_t)pyib_array_shape_at(input, axis);
    int32_t wanted = pyib_numpy_dtype_code(dtype, dtype_tag, pyib_array_dtype(input));
    if (tag != PYIB_TAG_ARRAY) pyib_array_release(input);
    return fill_array(pyib_array_new_shape(wanted, ndim, extents), fill);
}

/* An axis argument normalized against `ndim`, with NumPy's AxisError text. */
static int64_t normalized_axis(double axis, int32_t axis_tag, int32_t ndim) {
    if (axis_tag != PYIB_TAG_INT && axis_tag != PYIB_TAG_BOOL)
        pyib_array_trap("numpy: an axis must be an integer");
    int64_t which = (int64_t)axis;
    if (which < -(int64_t)ndim || which >= ndim) {
        char message[96];
        snprintf(message, sizeof message, "numpy: axis %lld is out of bounds for array of dimension %d",
                 (long long)which, ndim);
        pyib_array_trap(message);
    }
    return which < 0 ? which + ndim : which;
}

/* A view of a list operand would outlive the temporary array it reads, so a
 * non-array input's view is copied out and the temporary released. */
static double view_result(double view, double input, int32_t tag) {
    if (tag == PYIB_TAG_ARRAY) return view;
    double copied = pyib_array_copy(view);
    pyib_array_release(view);
    pyib_array_release(input);
    return copied;
}

/* `np.transpose(a, axes=None)` / `a.transpose(*axes)`: a view. */
double pyib_numpy_transpose(double value, int32_t tag, double axes, int32_t axes_tag) {
    double input = pyib_numpy_array_operand(value, tag);
    int32_t ndim = pyib_array_ndim(input);
    int64_t perm[PYIB_ARRAY_MAX_NDIM];
    if (axes_tag == PYIB_TAG_NONE) {
        for (int32_t axis = 0; axis < ndim; axis++) perm[axis] = ndim - 1 - axis;
    } else {
        if (axes_tag != PYIB_TAG_TUPLE && axes_tag != PYIB_TAG_LIST)
            pyib_array_trap("numpy: transpose's axes must be a tuple of integers");
        int32_t list = pyib_list_index(axes);
        if (pyib_list_lengths[list] != ndim) pyib_array_trap("numpy: axes don't match array");
        bool seen[PYIB_ARRAY_MAX_NDIM] = {false};
        for (int32_t axis = 0; axis < ndim; axis++) {
            int64_t source = normalized_axis(pyib_list_value_ptrs[list][axis], pyib_list_tag_ptrs[list][axis], ndim);
            if (seen[source]) pyib_array_trap("numpy: repeated axis in transpose");
            seen[source] = true;
            perm[axis] = source;
        }
    }
    return view_result(pyib_array_permute(input, perm), input, tag);
}

/* `np.swapaxes(a, axis1, axis2)` / `a.swapaxes(axis1, axis2)`: a view. */
double pyib_numpy_swapaxes(double value, int32_t tag, double first, int32_t first_tag,
                           double second, int32_t second_tag) {
    double input = pyib_numpy_array_operand(value, tag);
    int32_t ndim = pyib_array_ndim(input);
    int64_t a = normalized_axis(first, first_tag, ndim);
    int64_t b = normalized_axis(second, second_tag, ndim);
    int64_t perm[PYIB_ARRAY_MAX_NDIM];
    for (int32_t axis = 0; axis < ndim; axis++) perm[axis] = axis;
    perm[a] = b;
    perm[b] = a;
    return view_result(pyib_array_permute(input, perm), input, tag);
}

/* The source's shape and element strides, for building a reshaped view. */
static int32_t shape_and_strides(double input, int64_t shape[PYIB_ARRAY_MAX_NDIM],
                                 int64_t strides[PYIB_ARRAY_MAX_NDIM]) {
    int32_t ndim = pyib_array_ndim(input);
    int64_t item = (int64_t)pyib_array_itemsize(input);
    for (int32_t axis = 0; axis < ndim; axis++) {
        shape[axis] = (int64_t)pyib_array_shape_at(input, axis);
        strides[axis] = (int64_t)pyib_array_stride_at(input, axis) / item;
    }
    return ndim;
}

/* An integer, or a tuple or list of them, normalized against `ndim` with no
 * axis named twice: `expand_dims`'s and `squeeze`'s `axis`. */
static int32_t axis_set(double axis, int32_t axis_tag, int32_t ndim, bool chosen[PYIB_ARRAY_MAX_NDIM]) {
    memset(chosen, 0, PYIB_ARRAY_MAX_NDIM * sizeof(bool));
    if (axis_tag != PYIB_TAG_TUPLE && axis_tag != PYIB_TAG_LIST) {
        chosen[normalized_axis(axis, axis_tag, ndim)] = true;
        return 1;
    }
    int32_t list = pyib_list_index(axis);
    int32_t count = pyib_list_lengths[list];
    for (int32_t i = 0; i < count; i++) {
        int64_t which = normalized_axis(pyib_list_value_ptrs[list][i], pyib_list_tag_ptrs[list][i], ndim);
        if (chosen[which]) pyib_array_trap("numpy: repeated axis");
        chosen[which] = true;
    }
    return count;
}

/* `np.expand_dims(a, axis)`: a view with a length-one axis at each position
 * `axis` names in the result. */
double pyib_numpy_expand_dims(double value, int32_t tag, double axis, int32_t axis_tag) {
    double input = pyib_numpy_array_operand(value, tag);
    int64_t shape[PYIB_ARRAY_MAX_NDIM], strides[PYIB_ARRAY_MAX_NDIM];
    int32_t ndim = shape_and_strides(input, shape, strides);
    int32_t added = axis_tag == PYIB_TAG_TUPLE || axis_tag == PYIB_TAG_LIST
        ? pyib_list_lengths[pyib_list_index(axis)] : 1;
    if (ndim + added > PYIB_ARRAY_MAX_NDIM) pyib_array_trap("numpy: rank exceeds 64 dimensions");
    int32_t out_ndim = ndim + added;
    bool chosen[PYIB_ARRAY_MAX_NDIM];
    (void)axis_set(axis, axis_tag, out_ndim, chosen);
    int64_t out_shape[PYIB_ARRAY_MAX_NDIM], out_strides[PYIB_ARRAY_MAX_NDIM];
    for (int32_t at = 0, from = 0; at < out_ndim; at++) {
        if (chosen[at]) { out_shape[at] = 1; out_strides[at] = 0; }
        else { out_shape[at] = shape[from]; out_strides[at] = strides[from]; from++; }
    }
    return view_result(pyib_array_strided_view(input, out_ndim, out_shape, out_strides), input, tag);
}

/* `np.squeeze(a, axis=None)` / `a.squeeze(axis=None)`: a view without the
 * length-one axes, or without the ones `axis` names, each of which must be
 * length one. */
double pyib_numpy_squeeze(double value, int32_t tag, double axis, int32_t axis_tag) {
    double input = pyib_numpy_array_operand(value, tag);
    int64_t shape[PYIB_ARRAY_MAX_NDIM], strides[PYIB_ARRAY_MAX_NDIM];
    int32_t ndim = shape_and_strides(input, shape, strides);
    bool chosen[PYIB_ARRAY_MAX_NDIM];
    if (axis_tag == PYIB_TAG_NONE) {
        for (int32_t at = 0; at < ndim; at++) chosen[at] = shape[at] == 1;
    } else {
        (void)axis_set(axis, axis_tag, ndim, chosen);
        for (int32_t at = 0; at < ndim; at++)
            if (chosen[at] && shape[at] != 1)
                pyib_array_trap("numpy: cannot select an axis to squeeze out which has size not equal to one");
    }
    int64_t out_shape[PYIB_ARRAY_MAX_NDIM], out_strides[PYIB_ARRAY_MAX_NDIM];
    int32_t out_ndim = 0;
    for (int32_t at = 0; at < ndim; at++) {
        if (chosen[at]) continue;
        out_shape[out_ndim] = shape[at];
        out_strides[out_ndim] = strides[at];
        out_ndim++;
    }
    return view_result(pyib_array_strided_view(input, out_ndim, out_shape, out_strides), input, tag);
}

/* `(3,)`, `(2,3)`: a shape the way NumPy's broadcast messages write it. Writes
 * at most `cap` bytes and returns how many it wrote. */
static int compact_shape(char *out, size_t cap, int32_t ndim, const int64_t *shape) {
    size_t used = 0;
    if (cap == 0) return 0;
    used += (size_t)snprintf(out, cap, "(");
    for (int32_t axis = 0; axis < ndim && used < cap; axis++)
        used += (size_t)snprintf(out + used, cap - used, axis + 1 < ndim || ndim == 1 ? "%lld," : "%lld",
                                 (long long)shape[axis]);
    if (used < cap) used += (size_t)snprintf(out + used, cap - used, ")");
    return (int)(used < cap ? used : cap - 1);
}

/* `np.broadcast_to(a, shape)`: `a` repeated to `shape` under the broadcasting
 * rules. NumPy returns a read-only view; this returns a copy, which reads the
 * same and costs the memory of the full shape. Writing into the result, which
 * NumPy refuses, succeeds here and leaves `a` alone. */
double pyib_numpy_broadcast_to(double value, int32_t tag, double target, int32_t target_tag) {
    double input = pyib_numpy_array_operand(value, tag);
    int64_t shape[PYIB_ARRAY_MAX_NDIM], strides[PYIB_ARRAY_MAX_NDIM];
    int32_t ndim = shape_and_strides(input, shape, strides);
    int64_t wanted[PYIB_ARRAY_MAX_NDIM];
    int32_t out_ndim = numpy_shape(target, target_tag, wanted);
    bool fits = true;
    int64_t out_strides[PYIB_ARRAY_MAX_NDIM] = {0};
    if (out_ndim < ndim) pyib_array_trap("numpy: input operand has more dimensions than allowed by the axis remapping");
    for (int32_t at = 0; fits && at < ndim; at++) {
        int32_t out = out_ndim - ndim + at;
        if (shape[at] == wanted[out]) out_strides[out] = strides[at];
        else if (shape[at] == 1) out_strides[out] = 0;
        else fits = false;
    }
    if (!fits) {
        char message[4096]; /* 64 axes of 20 digits, twice, fit. */
        int used = snprintf(message, sizeof message,
                            "numpy: operands could not be broadcast together with remapped shapes [original->remapped]: ");
        used += compact_shape(message + used, sizeof message - (size_t)used, ndim, shape);
        used += snprintf(message + used, sizeof message - (size_t)used, "  and requested shape ");
        (void)compact_shape(message + used, sizeof message - (size_t)used, out_ndim, wanted);
        pyib_array_trap(message);
    }
    double view = pyib_array_strided_view(input, out_ndim, wanted, out_strides);
    double result = pyib_array_copy(view);
    pyib_array_release(view);
    if (tag != PYIB_TAG_ARRAY) pyib_array_release(input);
    return result;
}

/* `np.isclose` (`all` false) and `np.allclose` (`all` true): see
 * `pyib_array_isclose`. A Python number is a weak operand; a list is not. */
double pyib_numpy_isclose(double left, int32_t left_tag, double right, int32_t right_tag,
                          double rtol, int32_t rtol_tag, double atol, int32_t atol_tag,
                          double equal_nan, int32_t equal_nan_tag, int32_t all) {
    if ((rtol_tag != PYIB_TAG_INT && rtol_tag != PYIB_TAG_FLOAT && rtol_tag != PYIB_TAG_BOOL)
        || (atol_tag != PYIB_TAG_INT && atol_tag != PYIB_TAG_FLOAT && atol_tag != PYIB_TAG_BOOL))
        pyib_array_trap("numpy: rtol and atol must be numbers here");
    if (equal_nan_tag != PYIB_TAG_BOOL && equal_nan_tag != PYIB_TAG_INT)
        pyib_array_trap("numpy: equal_nan must be a bool");
    bool weak_left = left_tag == PYIB_TAG_INT || left_tag == PYIB_TAG_FLOAT || left_tag == PYIB_TAG_BOOL;
    bool weak_right = right_tag == PYIB_TAG_INT || right_tag == PYIB_TAG_FLOAT || right_tag == PYIB_TAG_BOOL;
    double a = pyib_numpy_array_operand(left, left_tag);
    double b = pyib_numpy_array_operand(right, right_tag);
    double result = pyib_array_isclose(a, b, weak_left, weak_right, rtol, atol, equal_nan != 0, all != 0);
    if (left_tag != PYIB_TAG_ARRAY) pyib_array_release(a);
    if (right_tag != PYIB_TAG_ARRAY) pyib_array_release(b);
    return result;
}

/* `np.split(a, indices_or_sections, axis=0)`: a list of views. An integer
 * must divide the axis evenly; a list or tuple of indices cuts at each,
 * clipped to the axis like a slice. */
double pyib_numpy_split(double value, int32_t tag, double sections, int32_t sections_tag,
                        double axis, int32_t axis_tag) {
    double input = pyib_numpy_array_operand(value, tag);
    int32_t ndim = pyib_array_ndim(input);
    if (ndim == 0) pyib_array_trap("numpy: split needs an array of at least one dimension");
    int32_t which = (int32_t)normalized_axis(axis, axis_tag, ndim);
    int64_t extent = (int64_t)pyib_array_shape_at(input, which);
    double out = pyib_list_new();
    if (sections_tag == PYIB_TAG_INT || sections_tag == PYIB_TAG_BOOL) {
        int64_t count = (int64_t)sections;
        if (count <= 0) pyib_array_trap("numpy: number sections must be larger than 0.");
        if (extent % count) pyib_array_trap("numpy: array split does not result in an equal division");
        int64_t step = extent / count;
        for (int64_t i = 0; i < count; i++) {
            double piece = pyib_array_axis_slice(input, which, i * step, (i + 1) * step);
            pyib_list_append(out, piece, PYIB_TAG_ARRAY);
        }
    } else if (sections_tag == PYIB_TAG_LIST || sections_tag == PYIB_TAG_TUPLE) {
        int32_t list = pyib_list_index(sections);
        int32_t cuts = pyib_list_lengths[list];
        int64_t start = 0;
        for (int32_t i = 0; i <= cuts; i++) {
            int64_t stop = extent;
            if (i < cuts) {
                if (pyib_list_tag_ptrs[list][i] != PYIB_TAG_INT)
                    pyib_array_trap("numpy: split indices must be integers");
                stop = (int64_t)pyib_list_value_ptrs[list][i];
                if (stop < 0) stop += extent;
                if (stop < 0) stop = 0;
                if (stop > extent) stop = extent;
            }
            int64_t from = start < extent ? start : extent;
            int64_t to = stop > from ? stop : from;
            pyib_list_append(out, pyib_array_axis_slice(input, which, from, to), PYIB_TAG_ARRAY);
            start = stop;
        }
    } else {
        pyib_array_trap("numpy: split's indices_or_sections must be an integer or a list of indices");
    }
    if (tag != PYIB_TAG_ARRAY) {
        /* Pieces of a temporary are copied out so the temporary can go. */
        double copies = pyib_list_new();
        int32_t list = pyib_list_index(out);
        for (int32_t i = 0; i < pyib_list_lengths[list]; i++) {
            double piece = pyib_list_value_ptrs[list][i];
            pyib_list_append(copies, pyib_array_copy(piece), PYIB_TAG_ARRAY);
            pyib_array_release(piece);
        }
        pyib_array_release(input);
        return copies;
    }
    return out;
}

/* A 0-d array of `dtype` holding `number`, for the divisions below. */
static double numpy_scalar_of(int32_t dtype, double number) {
    double scalar = pyib_array_new(dtype, 0, 1, 0);
    pyib_array_set(scalar, 0, number);
    return scalar;
}

/* `np.var(a, axis=None, ddof=0, keepdims=False)`, in the order NumPy's
 * `_methods._var` computes it, so the result rounds the same way: the mean
 * as a keepdims sum divided by the count, the deviations `a - mean`, their
 * squares, a second sum, and a division by `count - ddof`. Integer and bool
 * inputs compute in float64; float16 computes in float32 and rounds back at
 * the end. */
double pyib_numpy_var(double value, int32_t tag, double axis, int32_t axis_tag, double ddof,
                      int32_t ddof_tag, double keepdims, int32_t keepdims_tag) {
    double input = pyib_numpy_array_operand(value, tag);
    int64_t axes[PYIB_ARRAY_MAX_NDIM];
    int32_t count = -1;
    if (axis_tag == PYIB_TAG_TUPLE) {
        int32_t tuple = pyib_list_index(axis);
        count = pyib_list_lengths[tuple];
        if (count > PYIB_ARRAY_MAX_NDIM) pyib_array_trap("numpy: too many reduction axes");
        for (int32_t i = 0; i < count; i++) {
            if (pyib_list_tag_ptrs[tuple][i] != PYIB_TAG_INT) pyib_array_trap("numpy: axis tuple needs integers");
            axes[i] = (int64_t)pyib_list_value_ptrs[tuple][i];
        }
    } else if (numpy_single_axis(axis, axis_tag, &axes[0])) {
        count = 1;
    }
    if (ddof_tag != PYIB_TAG_INT && ddof_tag != PYIB_TAG_BOOL && ddof_tag != PYIB_TAG_FLOAT)
        pyib_array_trap("numpy: ddof needs a number");
    bool keep = numpy_flag(keepdims, keepdims_tag, "numpy: keepdims needs an integer or bool");
    int32_t in_dtype = pyib_array_dtype(input);
    bool half = in_dtype == PYIB_DTYPE_F16;
    int32_t calc = in_dtype == PYIB_DTYPE_F32 || in_dtype == PYIB_DTYPE_F64 ? in_dtype
                 : half ? PYIB_DTYPE_F32 : PYIB_DTYPE_F64;

    double total = pyib_array_reduce(input, 0, count, axes, true, calc, -1);
    double size = pyib_array_size(input), lanes = pyib_array_size(total);
    double n = lanes > 0 ? size / lanes : 0;
    if (n - ddof <= 0) pyib_array_trap("numpy: floating-point warnings from a var with no degrees of freedom are not supported");
    double divisor = numpy_scalar_of(calc, n);
    double mean = pyib_array_binop(total, divisor, PYIB_OP_TRUEDIV);
    pyib_array_release(divisor);
    pyib_array_release(total);
    double deviation = pyib_array_binop(input, mean, PYIB_OP_SUB);
    pyib_array_release(mean);
    double squares = pyib_array_binop(deviation, deviation, PYIB_OP_MUL);
    pyib_array_release(deviation);
    double sum = pyib_array_reduce(squares, 0, count, axes, keep, calc, -1);
    pyib_array_release(squares);
    double degrees = numpy_scalar_of(calc, n - ddof);
    double result = pyib_array_binop(sum, degrees, PYIB_OP_TRUEDIV);
    pyib_array_release(degrees);
    pyib_array_release(sum);
    if (half) {
        double narrowed = pyib_array_cast(result, PYIB_DTYPE_F16);
        pyib_array_release(result);
        result = narrowed;
    }
    if (tag != PYIB_TAG_ARRAY) pyib_array_release(input);
    return result;
}

/* `np.round(x, decimals)` for any operand: a Python number becomes an array
 * scalar first, as NumPy's `around` does. */
double pyib_numpy_round(double value, int32_t tag, double decimals, int32_t decimals_tag) {
    if (decimals_tag != PYIB_TAG_INT && decimals_tag != PYIB_TAG_BOOL)
        pyib_array_trap("numpy: round's decimals needs an integer");
    double input = pyib_numpy_array_operand(value, tag);
    double result = pyib_array_round(input, (int64_t)decimals);
    if (tag != PYIB_TAG_ARRAY) pyib_array_release(input);
    return result;
}

/* `a[index]` with an index array or list (`pyib_array_fancy_index`):
 * IndexError (-3) with NumPy's message on a bad index. */
double pyib_numpy_fancy_index(double value, double index, int32_t index_tag, int32_t *status, double *message) {
    *status = 0;
    double operand = pyib_numpy_array_operand(index, index_tag);
    char error[256] = "";
    double result = pyib_array_fancy_index(value, operand, error, sizeof error);
    if (index_tag != PYIB_TAG_ARRAY) pyib_array_release(operand);
    if (isnan(result)) {
        *status = -3;
        *message = pyib_str_new(error, (int32_t)strlen(error));
        return 0;
    }
    return result;
}

/* `a.tolist()`: nested lists of Python numbers in C order -- ints for integer
 * dtypes, floats for float dtypes, bools for bool -- and the bare number for
 * a 0-d array, as NumPy returns. `*out_tag` is the result's tag. */
static double tolist_level(double id, int32_t axis, int32_t ndim, int64_t *flat, int32_t tag) {
    int64_t extent = (int64_t)pyib_array_shape_at(id, axis);
    double out = pyib_list_new();
    for (int64_t i = 0; i < extent; i++) {
        if (axis + 1 == ndim) {
            pyib_list_append(out, pyib_array_get(id, (double)*flat), tag);
            (*flat)++;
        } else {
            pyib_list_append(out, tolist_level(id, axis + 1, ndim, flat, tag), PYIB_TAG_LIST);
        }
    }
    return out;
}

double pyib_array_tolist(double id, int32_t *out_tag) {
    int32_t dtype = pyib_array_dtype(id);
    int32_t tag = dtype == PYIB_DTYPE_BOOL ? PYIB_TAG_BOOL
                : (dtype == PYIB_DTYPE_I64 || dtype == PYIB_DTYPE_I8) ? PYIB_TAG_INT : PYIB_TAG_FLOAT;
    int32_t ndim = pyib_array_ndim(id);
    if (ndim == 0) {
        *out_tag = tag;
        return pyib_array_get(id, 0);
    }
    int64_t flat = 0;
    *out_tag = PYIB_TAG_LIST;
    return tolist_level(id, 0, ndim, &flat, tag);
}

/* `x == y` (and the orderings) where the compiler could not tell whether an
 * operand is an array, taken when one turns out to be. A number, a list or a
 * tuple broadcasts the way the typed path does; anything else is not a
 * numeric operand, so `==`/`!=` answer elementwise all-False/all-True (NumPy's
 * object comparison) and an ordering is a TypeError with NumPy's text. The
 * status protocol is `pyib_bytes_from`'s: -2 with `*message` set. */
static const char *dtype_class_name(int32_t dtype) {
    switch (dtype) {
    case PYIB_DTYPE_F64: return "Float64DType";
    case PYIB_DTYPE_I64: return "Int64DType";
    case PYIB_DTYPE_BOOL: return "BoolDType";
    case PYIB_DTYPE_F16: return "Float16DType";
    case PYIB_DTYPE_I8: return "Int8DType";
    case PYIB_DTYPE_F32: return "Float32DType";
    default: return "ObjectDType";
    }
}
static const char *dtype_element_name(int32_t dtype) {
    switch (dtype) {
    case PYIB_DTYPE_I64: case PYIB_DTYPE_I8: return "int";
    case PYIB_DTYPE_BOOL: return "bool";
    default: return "float";
    }
}
double pyib_value_array_compare(double left, int32_t left_tag, double right, int32_t right_tag,
                                int32_t op, int32_t *status, double *message) {
    *status = 0;
    bool array_left = left_tag == PYIB_TAG_ARRAY;
    int32_t other_tag = array_left ? right_tag : left_tag;
    if (other_tag == PYIB_TAG_ARRAY || other_tag == PYIB_TAG_INT || other_tag == PYIB_TAG_FLOAT ||
        other_tag == PYIB_TAG_BOOL || other_tag == PYIB_TAG_LIST || other_tag == PYIB_TAG_TUPLE)
        return pyib_numpy_binary(left, left_tag, right, right_tag, op, 0, PYIB_TAG_NONE, 1, PYIB_TAG_BOOL);
    double array = array_left ? left : right;
    if (op == PYIB_OP_EQ || op == PYIB_OP_NE) {
        /* Any bool array of the right shape, then a comparison against False
         * that every element answers the same way. */
        double flags = pyib_array_cast(array, PYIB_DTYPE_BOOL);
        double result = pyib_numpy_binop_scalar(flags, 0, PYIB_TAG_BOOL,
                                                op == PYIB_OP_EQ ? PYIB_OP_LT : PYIB_OP_GE, false);
        pyib_array_release(flags);
        return result;
    }
    /* NumPy reports the array's side first, so the operator flips when the
     * array was on the right. */
    if (!array_left) {
        if (op == PYIB_OP_LT) op = PYIB_OP_GT;
        else if (op == PYIB_OP_GT) op = PYIB_OP_LT;
        else if (op == PYIB_OP_LE) op = PYIB_OP_GE;
        else if (op == PYIB_OP_GE) op = PYIB_OP_LE;
    }
    int32_t dtype = pyib_array_dtype(array);
    char text[256];
    if (other_tag == PYIB_TAG_STRING) {
        static const char *const ufuncs[] = {"less", "less_equal", "greater", "greater_equal"};
        snprintf(text, sizeof text,
                 "ufunc '%s' did not contain a loop with signature matching types "
                 "(<class 'numpy.dtypes.%s'>, <class 'numpy.dtypes.StrDType'>) -> None",
                 ufuncs[op - PYIB_OP_LT], dtype_class_name(dtype));
    } else {
        static const char *const symbols[] = {"<", "<=", ">", ">="};
        snprintf(text, sizeof text, "'%s' not supported between instances of '%s' and '%s'",
                 symbols[op - PYIB_OP_LT], dtype_element_name(dtype),
                 pyib_type_name(array_left ? right : left, other_tag));
    }
    *status = -2;
    *message = pyib_str_new(text, (int32_t)strlen(text));
    return 0;
}

/* `s[i]`, `s[a:b]` or `s[i] = v` on a NumPy scalar (`a[0]`, `a.sum()`): NumPy
 * refuses both before looking at the index. `store` picks the assignment's
 * TypeError over the read's IndexError. Status as `pyib_bytes_from`. */
void pyib_numpy_scalar_index_check(double id, bool store, int32_t *status, double *message) {
    *status = 0;
    if (!pyib_array_is_scalar(id)) return;
    char text[96];
    if (store) {
        snprintf(text, sizeof text, "'%s' object does not support item assignment",
                 pyib_type_name(id, PYIB_TAG_ARRAY));
        *status = -2;
    } else {
        snprintf(text, sizeof text, "invalid index to scalar variable.");
        *status = -3;
    }
    *message = pyib_str_new(text, (int32_t)strlen(text));
}

/* `~a` / np.invert / np.bitwise_not: logical negation on bool, two's
 * complement on integers (`a ^ -1` in a's own dtype), refused on floats as
 * NumPy refuses them. */
double pyib_numpy_invert(double value, int32_t tag) {
    double input = pyib_numpy_array_operand(value, tag);
    int32_t dtype = pyib_array_dtype(input);
    if (dtype != PYIB_DTYPE_BOOL && dtype != PYIB_DTYPE_I64 && dtype != PYIB_DTYPE_I8)
        pyib_array_trap("numpy: ufunc 'invert' not supported for the input types");
    double mask = numpy_scalar_of(dtype, dtype == PYIB_DTYPE_BOOL ? 1 : -1);
    double result = pyib_array_binop(input, mask, PYIB_OP_XOR);
    pyib_array_release(mask);
    if (tag != PYIB_TAG_ARRAY) pyib_array_release(input);
    return result;
}

/* np.logical_and/or/xor(a, b): each operand's truth, combined; always bool. */
double pyib_numpy_logical(double left, int32_t left_tag, double right, int32_t right_tag, int32_t op) {
    double a = pyib_numpy_array_operand(left, left_tag);
    double b = pyib_numpy_array_operand(right, right_tag);
    double x = pyib_array_cast(a, PYIB_DTYPE_BOOL);
    double y = pyib_array_cast(b, PYIB_DTYPE_BOOL);
    if (left_tag != PYIB_TAG_ARRAY) pyib_array_release(a);
    if (right_tag != PYIB_TAG_ARRAY) pyib_array_release(b);
    double result = pyib_array_binop(x, y, op);
    pyib_array_release(x);
    pyib_array_release(y);
    return result;
}
