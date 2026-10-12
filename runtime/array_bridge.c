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
 * storage; ndarray views retain their descriptor. Scalars would require a
 * zero-dimensional result, which this array representation does not model. */
double pyib_numpy_array_operand(double value, int32_t tag) {
    switch (tag) {
    case PYIB_TAG_ARRAY:
        (void)pyib_array_dtype(value); /* Check a possibly stale handle. */
        return value;
    case PYIB_TAG_LIST:
    case PYIB_TAG_TUPLE:
        return pyib_array_from_list(value);
    default:
        pyib_array_trap("numpy: unary ufunc needs an ndarray or a numeric list; scalar/0-d inputs are not supported");
        return 0;
    }
}
