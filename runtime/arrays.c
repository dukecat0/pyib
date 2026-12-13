/* runtime/arrays.c -- `numpy.ndarray`, reimplemented rather than linked.
 *
 * A C extension is written against CPython's C API -- `PyObject *` with a
 * refcount header, `PyTypeObject` slots, a GIL -- and pyib has none of it: a
 * value is `{double payload, i32 tag}` where the payload is an id into a table
 * like the ones in this directory. So numpy is *rebuilt* here, the way `set`
 * was rebuilt from `setobject.c`, and the subset that exists is exact rather
 * than the whole library being approximate. DESIGN.md's *Arrays* section has
 * the argument and the scope.
 *
 * THE DESCRIPTOR. An array is a row of columns below: a pointer to the element
 * buffer, a dtype, up to 64 dimensions of shape and stride, an offset into the
 * buffer, and the id of the array it is a view of. Everything except the buffer
 * is small and fixed, which is what lets `a[1:]`, `.reshape` and `.T` be rows
 * of their own that share one allocation.
 *
 * VIEWS ALIAS, AND THAT IS THE POINT. `b = a[1:]; b[0] = 9` mutates `a`. So a
 * view owns no buffer (`owns` is false) and names its `base`, and the collector
 * must mark base-through-view or a live view's data is swept. `collect.c` reads
 * `pyib_array_bases` directly for that, the way it reads the set table's
 * columns, and `a_live_view_keeps_its_base_alive` in src/runtime_api.rs is the
 * check that it does.
 *
 * DTYPES. bool, int8, int64, float16 and float64 have genuine typed buffers.
 * int8/half are needed by NumPy's bool ufunc promotions; scalar results share
 * rank-zero descriptors with ndarrays, distinguished by their scalar flag.
 * Extracting a stored int64 still uses pyib's double payload and therefore
 * refuses values above its exact integer range rather than silently rounding.
 */

#include <fenv.h>
#include <math.h>
#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "arrays.h"
#include "gc_debt.h"
#include "numpy_blas.h"
#include "pyib_id.h"
#include "shortest_float.h"


/* Buffers here are `n * 8` bytes, which is past `PYIB_POOL_MAX` for all but the
 * smallest arrays, so they come from `malloc` -- which is where the pool would
 * send them anyway. Keeping the dependency out also lets this file be compiled
 * and checked against numpy on its own, before it is wired into the runtime. */
#define array_alloc(bytes) malloc(bytes)
#define array_free(pointer) free(pointer)


/* The internal layer, in row indices and `int64_t` extents. Declared here
 * rather than in arrays.h because nothing outside this file calls it: the
 * header carries the double-taking ABI at the bottom of this file, which is
 * what generated code links against. */
static int32_t array_new_at(int32_t dtype, int32_t ndim, int64_t rows, int64_t columns);
static int32_t array_copy_at(int32_t id);
static int32_t array_new_shape_at(int32_t dtype, int32_t ndim, const int64_t *shape);
static int64_t array_size_at(int32_t id);
static int32_t array_ndim_at(int32_t id);
static int32_t array_dtype_at(int32_t id);
static int64_t array_shape_at_at(int32_t id, int32_t axis);
static double array_get_at(int32_t id, int64_t index);
static int64_t array_get_i64_at(int32_t id, int64_t index);
static void array_set_at(int32_t id, int64_t index, double value);
static void array_set_i64_at(int32_t id, int64_t index, int64_t value);
static int32_t array_zeros_at(int64_t count);
static int32_t array_ones_at(int64_t count);
static int32_t array_arange_at(double start, double stop, double step, int32_t dtype);
static int32_t array_linspace_at(double start, double stop, int64_t count);
static int32_t array_slice_at(int32_t id, int64_t start, int64_t stop, int64_t step);
static int32_t array_row_at(int32_t id, int64_t row);
static int32_t array_reshape_at(int32_t id, int32_t ndim, int64_t rows, int64_t columns);
static int32_t array_transpose_at(int32_t id);
static int32_t array_binop_at(int32_t left, int32_t right, int32_t op);
static int32_t array_unary_at(int32_t id, int32_t op);
static double array_sum_at(int32_t id);
static double array_mean_at(int32_t id);
static double array_extreme_at(int32_t id, bool want_max);
static bool array_is_truthy_at(int32_t id);
static bool array_any_at(int32_t id);
static bool array_all_at(int32_t id);
static void array_shape_text_at(int32_t id, char *out, size_t cap);
static size_t array_format_at(int32_t id, char *out, size_t cap);
static size_t array_item_size(int32_t dtype);
static bool dtype_float(int32_t dtype);
static double array_id_of(int32_t id);
/* The packed id of a row. Public because the collector sweeps by row index and
 * `pyib_array_release` takes an id, exactly as the set table's pairing does. */
double pyib_array_id_of(int32_t id);
static int32_t array_index(double packed);

/* ------------------------------------------------------------- the columns */

/* `data`, `bases` and `gens` are not static: the collector reads them directly,
 * the way it reads `pyib_set_keys` -- it walks rows rather than holding ids, so
 * going through an accessor per row would buy nothing. A NULL `data` is a dead
 * row, which is the same "is this row live" test the set table uses. */
void **pyib_array_data = NULL;
int32_t *pyib_array_bases = NULL;
uint32_t *pyib_array_gens = NULL;

#define array_data pyib_array_data
#define array_bases pyib_array_bases

static int32_t *array_dtypes = NULL;
static int32_t *array_ndims = NULL;
static int64_t (*array_shapes)[PYIB_ARRAY_MAX_NDIM] = NULL;
static int64_t (*array_strides)[PYIB_ARRAY_MAX_NDIM] = NULL;
static int64_t *array_offsets = NULL;
static bool *array_owns = NULL;
/* A NumPy scalar shares the typed 0-D descriptor, but has scalar repr. */
static bool *array_scalars = NULL;
/* Doubles as the free-list link while a row is dead, the way the set table uses
 * `used` -- it is the field nothing may read of a released row. */
static int32_t *array_links = NULL;

int32_t pyib_next_array_id = 0;
static int32_t array_table_capacity = 0;
static int32_t array_free_head = -1;

/* How this file reports an unrecoverable state. Its own rather than one of
 * `pyib_rt.h`'s `pyib_trap_*`, for two reasons: those name a specific fault
 * where this carries whatever text the caller has, and reaching them would mean
 * including `pyib_rt.h`, which is exactly what keeps this file checkable on its
 * own against numpy. */
static void array_fail(const char *message) {
    fprintf(stderr, "pyib: %s\n", message);
    exit(1);
}

/* The same failure, reachable from array_bridge.c so both halves of the array
 * code report the same way. Not one of `pyib_rt.h`'s `pyib_trap_*`: those name
 * a specific fault (a stale id, a stack bound, a `math` domain) and this one
 * carries whatever text the caller has. */
void pyib_array_trap(const char *message) { array_fail(message); }

static size_t array_item_size(int32_t dtype) {
    switch (dtype) {
    case PYIB_DTYPE_F64:
    case PYIB_DTYPE_I64:
        return 8;
    case PYIB_DTYPE_F16:
        return 2;
    case PYIB_DTYPE_F32:
        return 4;
    case PYIB_DTYPE_BOOL:
    case PYIB_DTYPE_I8:
        return 1;
    default:
        array_fail("unknown array dtype");
        return 0;
    }
}

static int32_t array_fresh_row(void) {
    int32_t id = pyib_next_array_id;
    if (id >= array_table_capacity) {
        int32_t capacity = array_table_capacity == 0 ? 8 : array_table_capacity * 2;
        array_data = realloc(array_data, (size_t)capacity * sizeof(void *));
        array_dtypes = realloc(array_dtypes, (size_t)capacity * sizeof(int32_t));
        array_ndims = realloc(array_ndims, (size_t)capacity * sizeof(int32_t));
        array_shapes = realloc(array_shapes, (size_t)capacity * sizeof(*array_shapes));
        array_strides = realloc(array_strides, (size_t)capacity * sizeof(*array_strides));
        array_offsets = realloc(array_offsets, (size_t)capacity * sizeof(int64_t));
        array_bases = realloc(array_bases, (size_t)capacity * sizeof(int32_t));
        pyib_array_gens = realloc(pyib_array_gens, (size_t)capacity * sizeof(uint32_t));
        array_owns = realloc(array_owns, (size_t)capacity * sizeof(bool));
        array_scalars = realloc(array_scalars, (size_t)capacity * sizeof(bool));
        array_links = realloc(array_links, (size_t)capacity * sizeof(int32_t));
        array_table_capacity = capacity;
    }
    pyib_array_gens[id] = 0;
    pyib_next_array_id = id + 1;
    return id;
}

/* Large buffers must reach the next compiler-placed safepoint well before
 * 4096 multi-megabyte arrays accumulate. One additional allocation unit per
 * 4 KiB gives the collector's minimum budget about 16 MiB of array storage.
 * Charge recycled rows too; retaining a view never charges its shared buffer.
 * Collection itself cannot run here: intermediate operands are not roots yet.
 */
static int32_t array_take_row(void) {
    pyib_gc_add_allocation_debt(1);
    int32_t id = array_free_head;
    if (id >= 0) {
        array_free_head = array_links[id];
        return id;
    }
    return array_fresh_row();
}

/* Row-major strides, in *elements* rather than bytes: every element is indexed
 * through `array_item_size`, so keeping strides in elements is what lets a
 * transpose be a swap of two numbers. */
static void validate_shape_capacity(int32_t dtype, int32_t ndim, const int64_t *shape) {
    int64_t capacity = 1;
    for (int32_t axis = 0; axis < ndim; axis++) {
        int64_t extent = shape[axis] ? shape[axis] : 1;
        if (capacity > INT64_MAX / extent) array_fail("array: shape is too large");
        capacity *= extent;
    }
    if ((uint64_t)capacity > (uint64_t)INT64_MAX / array_item_size(dtype)) array_fail("array: shape is too large");
}
static void array_fill_contiguous_strides(int32_t id) {
    int32_t ndim = array_ndims[id];
    validate_shape_capacity(array_dtypes[id], ndim, array_shapes[id]);
    bool empty = false;
    for (int32_t axis = 0; axis < ndim; axis++) empty |= array_shapes[id][axis] == 0;
    if (empty) {
        memset(array_strides[id], 0, PYIB_ARRAY_MAX_NDIM * sizeof(int64_t));
        return;
    }
    int64_t stride = 1;
    for (int32_t axis = ndim - 1; axis >= 0; axis--) {
        array_strides[id][axis] = stride;
        if (array_shapes[id][axis] && stride > INT64_MAX / array_shapes[id][axis])
            array_fail("array: shape is too large");
        stride *= array_shapes[id][axis];
    }
}

static int64_t array_size_at(int32_t id) {
    int64_t size = 1;
    for (int32_t axis = 0; axis < array_ndims[id]; axis++) {
        size *= array_shapes[id][axis];
    }
    return size;
}

static int32_t array_ndim_at(int32_t id) { return array_ndims[id]; }
static int32_t array_dtype_at(int32_t id) { return array_dtypes[id]; }
static int64_t array_shape_at_at(int32_t id, int32_t axis) {
    if (axis < 0 || axis >= array_ndims[id]) array_fail("array: axis is out of bounds (unsized object for a 0-D array)");
    return array_shapes[id][axis];
}

/* The array this one is a view of, or -1. `collect.c` marks through this. */
int32_t array_base_of_at(int32_t id) { return array_bases[id]; }

static int32_t array_new_shape_at(int32_t dtype, int32_t ndim, const int64_t *shape) {
    if (ndim < 0 || ndim > PYIB_ARRAY_MAX_NDIM) array_fail("array: rank exceeds NumPy's 64-dimensional limit");
    int64_t saved[PYIB_ARRAY_MAX_NDIM] = {0};
    int64_t size = 1;
    for (int32_t axis = 0; axis < ndim; axis++) {
        saved[axis] = shape[axis];
        if (saved[axis] < 0) array_fail("array: negative dimensions are not allowed");
        if (saved[axis] && size > INT64_MAX / saved[axis]) array_fail("array: shape is too large");
        size *= saved[axis];
    }
    if ((uint64_t)size > SIZE_MAX / array_item_size(dtype)) array_fail("array: shape is too large");
    int32_t id = array_take_row();
    array_dtypes[id] = dtype;
    array_ndims[id] = ndim;
    array_scalars[id] = false;
    memcpy(array_shapes[id], saved, sizeof saved);
    array_offsets[id] = 0;
    array_bases[id] = -1;
    array_owns[id] = true;
    array_fill_contiguous_strides(id);
    size_t bytes = (size_t)size * array_item_size(dtype);
    array_data[id] = array_alloc(bytes ? bytes : 1);
    if (!array_data[id]) array_fail("array: out of memory");
    /* The descriptor has already charged one unit. Only the payload is new. */
    pyib_gc_add_allocation_debt(bytes / 4096);
    return id;
}

static int32_t array_new_at(int32_t dtype, int32_t ndim, int64_t rows, int64_t columns) {
    if (ndim > 2) array_fail("array: use the shape constructor for more than two axes");
    int64_t shape[PYIB_ARRAY_MAX_NDIM] = {rows, columns};
    return array_new_shape_at(dtype, ndim, shape);
}

/* A row sharing `base`'s buffer. The caller sets shape, strides and offset. */
static int32_t array_new_view(int32_t base, int32_t ndim) {
    int32_t id = array_take_row();
    array_dtypes[id] = array_dtypes[base];
    array_ndims[id] = ndim;
    array_scalars[id] = ndim == 0 && array_scalars[base];
    memset(array_shapes[id], 0, sizeof array_shapes[id]);
    memset(array_strides[id], 0, sizeof array_strides[id]);
    array_offsets[id] = 0;
    array_owns[id] = false;
    array_data[id] = array_data[base];
    /* A view of a view names the *owner*, so marking never walks a chain and a
     * released intermediate cannot orphan the buffer. */
    array_bases[id] = array_bases[base] >= 0 ? array_bases[base] : base;
    return id;
}

/* The row an id names, with its generation checked.
 *
 * Takes a packed `{index, generation}` double like every other table's release
 * does, because that is what the collector and a region hold. The rest of this
 * file still passes row indices around: an array has no *payload* yet -- the
 * tag work is what gives it one -- and converting the whole surface before
 * there is a value to carry it would be churn. This is the boundary the
 * collector needs, and it is the one that exists. */
static int32_t array_index(double packed) {
    uint32_t index = pyib_id_index_of(packed);
    if (index >= (uint32_t)pyib_next_array_id
        || pyib_array_gens[index] != pyib_id_gen_of(packed)) {
        array_fail("array: stale id");
    }
    return (int32_t)index;
}

static double array_id_of(int32_t id) {
    return pyib_id_pack((uint32_t)id, pyib_array_gens[id]);
}

double pyib_array_id_of(int32_t id) { return array_id_of(id); }

/* Free the row's buffer if it owns one, and hand the row back.
 *
 * A view owns nothing, so releasing one frees no memory -- what it releases is
 * the descriptor. That is why the collector must mark a view's base as well as
 * the view: nothing in *this* function would keep the base's buffer alive. */
void pyib_array_release(double packed) {
    int32_t id = array_index(packed);
    if (array_data[id] == NULL) {
        return;
    }
    if (array_owns[id]) {
        array_free(array_data[id]);
    }
    array_data[id] = NULL;
    /* Bumped before the index becomes reusable, so an id still holding the old
     * generation fails its check rather than reading the next occupant. */
    pyib_array_gens[id] = (pyib_array_gens[id] + 1) & (uint32_t)PYIB_ID_GEN_MASK;
    array_links[id] = array_free_head;
    array_free_head = id;
}

void pyib_array_free_all(void) {
    for (int32_t id = 0; id < pyib_next_array_id; id++) {
        if (array_data[id] != NULL && array_owns[id]) {
            array_free(array_data[id]);
        }
        if (id < array_table_capacity) {
            array_data[id] = NULL;
        }
    }
    free(array_data);
    free(array_dtypes);
    free(array_ndims);
    free(array_shapes);
    free(array_strides);
    free(array_offsets);
    free(array_bases);
    free(pyib_array_gens);
    free(array_owns);
    free(array_scalars);
    free(array_links);
    array_data = NULL;
    array_dtypes = NULL;
    array_ndims = NULL;
    array_shapes = NULL;
    array_strides = NULL;
    array_offsets = NULL;
    array_bases = NULL;
    pyib_array_gens = NULL;
    array_owns = NULL;
    array_scalars = NULL;
    array_links = NULL;
    pyib_next_array_id = 0;
    array_table_capacity = 0;
    array_free_head = -1;
}

/* ------------------------------------------------------- element access */

/* Where element `index` of the flattened array sits in the buffer.
 *
 * Flat order is row-major over the *shape*, which for a view is not the buffer
 * order -- a transpose has strides `{1, columns}` and walking it in flat order
 * walks the buffer in columns. That is what makes `print(a.T)` right without a
 * copy.
 */
static int64_t array_element_offset(int32_t id, int64_t index) {
    int64_t offset = array_offsets[id];
    for (int32_t axis = array_ndims[id] - 1; axis >= 0; axis--) {
        int64_t extent = array_shapes[id][axis];
        if (!extent) array_fail("array: cannot access an empty array");
        offset += (index % extent) * array_strides[id][axis];
        index /= extent;
    }
    return offset;
}

static double array_get_at(int32_t id, int64_t index) {
    int64_t at = array_element_offset(id, index);
    switch (array_dtypes[id]) {
    case PYIB_DTYPE_F64:
        return ((const double *)array_data[id])[at];
    case PYIB_DTYPE_F16:
        return (double)((const _Float16 *)array_data[id])[at];
    case PYIB_DTYPE_F32:
        return (double)((const float *)array_data[id])[at];
    case PYIB_DTYPE_I8:
        return ((const int8_t *)array_data[id])[at];
    case PYIB_DTYPE_I64:
        return (double)((const int64_t *)array_data[id])[at];
    default:
        return ((const uint8_t *)array_data[id])[at] ? 1.0 : 0.0;
    }
}

static int64_t array_get_i64_at(int32_t id, int64_t index) {
    int64_t at = array_element_offset(id, index);
    switch (array_dtypes[id]) {
    case PYIB_DTYPE_F64:
    case PYIB_DTYPE_F16:
    case PYIB_DTYPE_F32: {
        double value = array_dtypes[id] == PYIB_DTYPE_F64 ? ((const double *)array_data[id])[at]
                     : array_dtypes[id] == PYIB_DTYPE_F32 ? (double)((const float *)array_data[id])[at]
                     : (double)((const _Float16 *)array_data[id])[at];
        if (!isfinite(value) || value < -9223372036854775808.0 || value >= 9223372036854775808.0)
            array_fail("array: number outside int64 dtype range");
        return (int64_t)value;
    }
    case PYIB_DTYPE_I8:
        return ((const int8_t *)array_data[id])[at];
    case PYIB_DTYPE_I64:
        return ((const int64_t *)array_data[id])[at];
    default:
        return ((const uint8_t *)array_data[id])[at] ? 1 : 0;
    }
}

static void array_set_at(int32_t id, int64_t index, double value) {
    int64_t at = array_element_offset(id, index);
    switch (array_dtypes[id]) {
    case PYIB_DTYPE_F64:
        ((double *)array_data[id])[at] = value;
        break;
    case PYIB_DTYPE_F16:
        ((_Float16 *)array_data[id])[at] = (_Float16)value;
        break;
    case PYIB_DTYPE_F32:
        ((float *)array_data[id])[at] = (float)value;
        break;
    case PYIB_DTYPE_I8:
        if (!isfinite(value) || value < -9223372036854775808.0 || value >= 9223372036854775808.0)
            array_fail("array: number outside integer dtype range");
        ((int8_t *)array_data[id])[at] = (int8_t)(int64_t)value;
        break;
    case PYIB_DTYPE_I64:
        if (!isfinite(value) || value < -9223372036854775808.0 || value >= 9223372036854775808.0)
            array_fail("array: number outside int64 dtype range");
        ((int64_t *)array_data[id])[at] = (int64_t)value;
        break;
    default:
        ((uint8_t *)array_data[id])[at] = value != 0.0 ? 1 : 0;
        break;
    }
}

static void array_set_i64_at(int32_t id, int64_t index, int64_t value) {
    int64_t at = array_element_offset(id, index);
    switch (array_dtypes[id]) {
    case PYIB_DTYPE_F64:
        ((double *)array_data[id])[at] = (double)value;
        break;
    case PYIB_DTYPE_F16:
        ((_Float16 *)array_data[id])[at] = (_Float16)value;
        break;
    case PYIB_DTYPE_F32:
        ((float *)array_data[id])[at] = (float)value;
        break;
    case PYIB_DTYPE_I8:
        ((int8_t *)array_data[id])[at] = (int8_t)value;
        break;
    case PYIB_DTYPE_I64:
        ((int64_t *)array_data[id])[at] = value;
        break;
    default:
        ((uint8_t *)array_data[id])[at] = value != 0 ? 1 : 0;
        break;
    }
}

/* --------------------------------------------------------- constructors */

static int32_t array_zeros_at(int64_t count) {
    int32_t id = array_new_at(PYIB_DTYPE_F64, 1, count, 0);
    memset(array_data[id], 0, (size_t)count * sizeof(double));
    return id;
}

static int32_t array_ones_at(int64_t count) {
    int32_t id = array_new_at(PYIB_DTYPE_F64, 1, count, 0);
    double *data = array_data[id];
    for (int64_t i = 0; i < count; i++) {
        data[i] = 1.0;
    }
    return id;
}

/* `np.arange`. Integral when every argument is, which is why the caller passes
 * the dtype rather than this deriving it from the doubles.
 *
 * Filled the way NumPy fills it: the first two elements are `start` and
 * `start + step`, and the rest are `start + i * delta` with `delta` re-derived
 * as their difference -- not `step` itself, which differs once `start + step`
 * rounds (`np.arange(0.1, 2.0, 0.3)[2]` is 0.7000000000000001). Two roundings
 * per element, as for `linspace` below. */
#if defined(__GNUC__) && !defined(__clang__)
__attribute__((optimize("fp-contract=off")))
#endif
static int32_t array_arange_at(double start, double stop, double step, int32_t dtype) {
#if defined(__clang__)
#pragma clang fp contract(off)
#endif
    if (step == 0.0) {
        array_fail("arange: step cannot be zero");
    }
    double span = (stop - start) / step;
    int64_t count = span <= 0 ? 0 : (int64_t)ceil(span);
    int32_t id = array_new_at(dtype, 1, count, 0);
    double second = start + step;
    double delta = second - start;
    for (int64_t i = 0; i < count; i++) {
        array_set_at(id, i, i == 0 ? start : i == 1 ? second : start + (double)i * delta);
    }
    return id;
}

/* `np.linspace`, including the part that matters: the last element is assigned
 * `stop` rather than computed, so `linspace(0, 1, 5)[4]` is exactly 1.0 and not
 * whatever four additions of 0.25 produce. numpy does the same and a
 * differential test sees the difference.
 *
 * `start + i * step` is two roundings, as NumPy's multiply then add are. Left
 * contractible, clang emits `llvm.fmuladd`, and once the runtime bitcode is
 * merged into a program whose arguments are constants, LLVM folds the whole
 * array with one rounding: `np.linspace(-1.0, 1.0, 10)[5]` came out
 * 0.11111111111111105 in executables, against NumPy's 0.11111111111111116. */
#if defined(__GNUC__) && !defined(__clang__)
__attribute__((optimize("fp-contract=off")))
#endif
static int32_t array_linspace_at(double start, double stop, int64_t count) {
#if defined(__clang__)
#pragma clang fp contract(off)
#endif
    int32_t id = array_new_at(PYIB_DTYPE_F64, 1, count, 0);
    double *data = array_data[id];
    if (count == 0) {
        return id;
    }
    if (count == 1) {
        data[0] = start;
        return id;
    }
    double step = (stop - start) / (double)(count - 1);
    for (int64_t i = 0; i < count; i++) {
        data[i] = start + (double)i * step;
    }
    data[count - 1] = stop;
    return id;
}

/* ----------------------------------------------------------------- views */

static int32_t array_slice_at(int32_t id, int64_t start, int64_t stop, int64_t step) {
    if (array_ndims[id] == 0) array_fail("array: cannot slice a 0-D value");
    int64_t length = array_shapes[id][0];
    if (step == 0) {
        array_fail("slice step cannot be zero");
    }
    if (start < 0) {
        start += length;
    }
    if (stop < 0) {
        stop += length;
    }
    if (start < 0) {
        start = 0;
    }
    if (start > length) {
        start = length;
    }
    if (stop < 0) {
        stop = 0;
    }
    if (stop > length) {
        stop = length;
    }
    int64_t count = step > 0 ? (stop > start ? (stop - start + step - 1) / step : 0)
                             : (start > stop ? (start - stop - step - 1) / -step : 0);

    int32_t view = array_new_view(id, array_ndims[id]);
    memcpy(array_shapes[view], array_shapes[id], sizeof array_shapes[id]);
    memcpy(array_strides[view], array_strides[id], sizeof array_strides[id]);
    array_shapes[view][0] = count;
    array_strides[view][0] = array_strides[id][0] * step;
    array_offsets[view] = array_offsets[id] + start * array_strides[id][0];
    return view;
}

/* One row of a 2-D array: `grid[1]` is a 1-D view, so writing through it
 * writes into `grid`. */
static int32_t array_row_at(int32_t id, int64_t row) {
    int32_t ndim = array_ndims[id];
    if (ndim < 2) array_fail("array: row indexing needs at least two dimensions");
    int32_t view = array_new_view(id, ndim - 1);
    for (int32_t axis = 1; axis < ndim; axis++) {
        array_shapes[view][axis - 1] = array_shapes[id][axis];
        array_strides[view][axis - 1] = array_strides[id][axis];
    }
    array_offsets[view] = array_offsets[id] + row * array_strides[id][0];
    return view;
}

/* Whether the elements sit adjacent in the buffer in flat order, which is what
 * makes a reshape expressible as a stride rebuild rather than a copy. */
static bool array_is_contiguous(int32_t id) {
    if (!array_size_at(id)) return true;
    int64_t expected = 1;
    for (int32_t axis = array_ndims[id] - 1; axis >= 0; axis--) {
        if (array_shapes[id][axis] != 1 && array_strides[id][axis] != expected) {
            return false;
        }
        expected *= array_shapes[id][axis];
    }
    return true;
}

/* A reshape shares storage when adjacent old axes can be coalesced into the
 * requested blocks. A single strided axis can split into several axes; a
 * transposed block with incompatible strides instead needs a gathered copy. */
static bool reshape_strides(int32_t id, int32_t rank, const int64_t *shape, int64_t *strides) {
    validate_shape_capacity(array_dtypes[id], rank, shape);
    if (rank == array_ndims[id] && !memcmp(shape, array_shapes[id], (size_t)rank * sizeof(int64_t))) {
        memcpy(strides, array_strides[id], (size_t)rank * sizeof(int64_t));
        return true;
    }
    if (!array_size_at(id)) {
        int64_t stride = 1;
        for (int32_t axis = rank - 1; axis >= 0; axis--) {
            strides[axis] = stride;
            stride *= shape[axis] ? shape[axis] : 1;
        }
        return true;
    }
    int64_t old_shape[PYIB_ARRAY_MAX_NDIM], old_stride[PYIB_ARRAY_MAX_NDIM];
    int32_t old_rank = 0;
    for (int32_t axis = 0; axis < array_ndims[id]; axis++) if (array_shapes[id][axis] != 1) {
        old_shape[old_rank] = array_shapes[id][axis];
        old_stride[old_rank++] = array_strides[id][axis];
    }
    int32_t oi = 0, ni = 0;
    while (oi < old_rank && ni < rank) {
        int32_t oj = oi + 1, nj = ni + 1;
        int64_t op = old_shape[oi], np = shape[ni];
        while (op != np) {
            if (op < np) { if (oj == old_rank) return false; op *= old_shape[oj++]; }
            else { if (nj == rank) return false; np *= shape[nj++]; }
        }
        for (int32_t axis = oi; axis < oj - 1; axis++)
            if (old_stride[axis] != old_shape[axis + 1] * old_stride[axis + 1]) return false;
        strides[nj - 1] = old_stride[oj - 1];
        for (int32_t axis = nj - 1; axis > ni; axis--) strides[axis - 1] = strides[axis] * shape[axis];
        oi = oj; ni = nj;
    }
    int64_t last = ni ? strides[ni - 1] : 1;
    for (int32_t axis = ni; axis < rank; axis++) strides[axis] = last;
    return oi == old_rank;
}
static int32_t array_reshape_shape_at(int32_t id, int32_t ndim, const int64_t *requested) {
    if (ndim < 0 || ndim > PYIB_ARRAY_MAX_NDIM) array_fail("array: invalid reshape rank");
    int64_t shape[PYIB_ARRAY_MAX_NDIM] = {0};
    int64_t product = 1;
    int32_t inferred = -1;
    for (int32_t axis = 0; axis < ndim; axis++) {
        shape[axis] = requested[axis];
        if (shape[axis] == -1) {
            if (inferred >= 0) array_fail("array: can only infer one reshape dimension");
            inferred = axis;
        } else {
            if (shape[axis] < 0 || (shape[axis] && product > INT64_MAX / shape[axis])) array_fail("array: invalid reshape dimension");
            product *= shape[axis];
        }
    }
    int64_t size = array_size_at(id);
    if (inferred >= 0) {
        if (!product || size % product) array_fail("array: cannot infer reshape dimension");
        shape[inferred] = size / product;
    } else if (product != size) array_fail("array: cannot reshape, sizes differ");
    int64_t strides[PYIB_ARRAY_MAX_NDIM] = {0};
    if (!reshape_strides(id, ndim, shape, strides)) {
        int32_t copy = array_copy_at(id);
        int32_t reshaped = array_reshape_shape_at(copy, ndim, shape);
        array_owns[reshaped] = true;
        array_owns[copy] = false;
        array_bases[reshaped] = -1;
        pyib_array_release(array_id_of(copy));
        return reshaped;
    }
    int32_t view = array_new_view(id, ndim);
    memcpy(array_shapes[view], shape, sizeof shape);
    array_offsets[view] = array_offsets[id];
    memcpy(array_strides[view], strides, sizeof strides);
    return view;
}
static int32_t array_reshape_at(int32_t id, int32_t ndim, int64_t rows, int64_t columns) {
    int64_t shape[PYIB_ARRAY_MAX_NDIM] = {rows, columns};
    if (ndim > 2) array_fail("array: use a shape tuple for more than two dimensions");
    return array_reshape_shape_at(id, ndim, shape);
}
static int32_t array_transpose_at(int32_t id) {
    int32_t ndim = array_ndims[id];
    int32_t view = array_new_view(id, ndim);
    array_offsets[view] = array_offsets[id];
    for (int32_t axis = 0; axis < ndim; axis++) {
        array_shapes[view][axis] = array_shapes[id][ndim - 1 - axis];
        array_strides[view][axis] = array_strides[id][ndim - 1 - axis];
    }
    return view;
}

/* A contiguous array with the same shape, dtype and values. */
static int32_t array_copy_at(int32_t id) {
    int32_t out = array_new_shape_at(array_dtypes[id], array_ndims[id], array_shapes[id]);
    array_scalars[out] = array_scalars[id];
    int64_t size = array_size_at(id);
    for (int64_t i = 0; i < size; i++) {
        if (dtype_float(array_dtypes[id])) {
            array_set_at(out, i, array_get_at(id, i));
        } else {
            array_set_i64_at(out, i, array_get_i64_at(id, i));
        }
    }
    return out;
}

/* ------------------------------------------------------ elementwise ops */

/* NumPy's strong promotion among the five stored dtypes. Python weak scalars
 * are adapted in array_bridge.c before they reach this shared operation. */
static bool dtype_float(int32_t dtype) {
    return dtype == PYIB_DTYPE_F64 || dtype == PYIB_DTYPE_F16 || dtype == PYIB_DTYPE_F32;
}

/* float16 and float32 both compute in single precision; float16 then rounds
 * again into its two-byte buffer. */
static bool dtype_single(int32_t dtype) {
    return dtype == PYIB_DTYPE_F16 || dtype == PYIB_DTYPE_F32;
}

static int32_t promote(int32_t left, int32_t right) {
    if (left == PYIB_DTYPE_F64 || right == PYIB_DTYPE_F64) return PYIB_DTYPE_F64;
    if ((dtype_single(left) && right == PYIB_DTYPE_I64) ||
        (dtype_single(right) && left == PYIB_DTYPE_I64)) return PYIB_DTYPE_F64;
    if (left == PYIB_DTYPE_F32 || right == PYIB_DTYPE_F32) return PYIB_DTYPE_F32;
    if (left == PYIB_DTYPE_F16 || right == PYIB_DTYPE_F16) return PYIB_DTYPE_F16;
    if (left == PYIB_DTYPE_I64 || right == PYIB_DTYPE_I64) return PYIB_DTYPE_I64;
    if (left == PYIB_DTYPE_I8 || right == PYIB_DTYPE_I8) return PYIB_DTYPE_I8;
    return PYIB_DTYPE_BOOL;
}

static bool op_is_comparison(int32_t op) { return op >= PYIB_OP_EQ && op <= PYIB_OP_GE; }

/* `np.maximum`/`np.minimum` on floats: NumPy's scalar rule, `(a >= b ||
 * isnan(a)) ? a : b`, so a NaN in either operand propagates. Two zeros of
 * either sign give the second: that is what NumPy's SIMD loops (`maxpd`-style)
 * answer on x86, where its scalar rule would give the first; the sign of a
 * zero result is the one place NumPy itself depends on the loop taken. No floating-point ordering compare
 * appears: LLVM assumes FP exceptions are unobservable and folded a masked
 * `>=` back onto the NaN lanes, where a vector compare signals FE_INVALID --
 * and NumPy warns about nothing here. The order is taken from the bits
 * instead (sign-magnitude mapped onto two's complement), with the two zeros
 * made equal by a quiet `==`. */
static inline int64_t order_bits_f64(double v) {
    int64_t i;
    memcpy(&i, &v, sizeof i);
    return i < 0 ? INT64_MIN - i : i;
}
static inline int32_t order_bits_f32(float v) {
    int32_t i;
    memcpy(&i, &v, sizeof i);
    return i < 0 ? INT32_MIN - i : i;
}
#define PYIB_MINMAX(TYPE, NAME, BITS, CMP) \
static inline TYPE NAME(TYPE a, TYPE b) { \
    if (isnan(a)) return a; \
    if (isnan(b)) return b; \
    if (a == 0 && b == 0) return b; \
    return BITS(a) CMP BITS(b) ? a : b; \
}
PYIB_MINMAX(double, fmax_numpy, order_bits_f64, >=)
PYIB_MINMAX(double, fmin_numpy, order_bits_f64, <=)
PYIB_MINMAX(float, fmaxf_numpy, order_bits_f32, >=)
PYIB_MINMAX(float, fminf_numpy, order_bits_f32, <=)
#undef PYIB_MINMAX

/* Bool arithmetic that stays bool: `+` and `maximum` are or, `*` and
 * `minimum` are and. */
static bool bool_binop(int32_t op, bool x, bool y) {
    if (op == PYIB_OP_XOR) return x != y;
    return op == PYIB_OP_ADD || op == PYIB_OP_MAXIMUM || op == PYIB_OP_OR ? (x || y) : (x && y);
}

static bool op_is_bitwise(int32_t op) { return op >= PYIB_OP_AND && op <= PYIB_OP_XOR; }

/* Python's floor division, which is numpy's: toward negative infinity, not
 * toward zero as C's `/` truncates. */
static int64_t floor_div_i64(int64_t a, int64_t b) {
    if (b == 0) {
        array_fail("integer division or modulo by zero");
    }
    if (a == INT64_MIN && b == -1) array_fail("numpy: integer division overflow warning is not supported");
    int64_t quotient = a / b;
    if ((a % b != 0) && ((a < 0) != (b < 0))) {
        quotient--;
    }
    return quotient;
}

/* Floating floor division follows the remainder, rather than flooring an
 * already-rounded quotient (1.0 // 0.1 is 9.0 in NumPy). */
#define DEFINE_REAL_FLOOR_DIV(NAME, TYPE, MOD, FLOOR, COPYSIGN) \
static TYPE NAME(TYPE a, TYPE b) { \
    if (b == 0) return a / b; \
    TYPE remainder = MOD(a, b); \
    TYPE divided = (a - remainder) / b; \
    if (remainder != 0 && ((b < 0) != (remainder < 0))) divided -= 1; \
    if (divided == 0) return COPYSIGN((TYPE)0, a / b); \
    TYPE result = FLOOR(divided); \
    if (divided - result > (TYPE)0.5) result += 1; \
    return result; \
}
DEFINE_REAL_FLOOR_DIV(floor_div_f64, double, fmod, floor, copysign)
DEFINE_REAL_FLOOR_DIV(floor_div_f16, float, fmodf, floorf, copysignf)
#undef DEFINE_REAL_FLOOR_DIV

/* NumPy's remainder (`npy_divmod`'s modulus), which is Python's: fmod, moved
 * onto the divisor's side when the signs differ, and a zero result carrying
 * the divisor's sign. A zero divisor gives fmod's NaN. */
#define DEFINE_REAL_MOD(NAME, TYPE, MOD, COPYSIGN) \
static TYPE NAME(TYPE a, TYPE b) { \
    TYPE remainder = MOD(a, b); \
    if (b == 0) return remainder; \
    if (remainder != 0) { \
        if ((b < 0) != (remainder < 0)) remainder += b; \
    } else { \
        remainder = COPYSIGN((TYPE)0, b); \
    } \
    return remainder; \
}
DEFINE_REAL_MOD(mod_f64, double, fmod, copysign)
DEFINE_REAL_MOD(mod_f16, float, fmodf, copysignf)
#undef DEFINE_REAL_MOD

static int64_t mod_i64(int64_t a, int64_t b) {
    if (b == 0) array_fail("integer division or modulo by zero");
    if (b == -1) return 0;
    int64_t remainder = a % b;
    if (remainder != 0 && ((remainder < 0) != (b < 0))) remainder += b;
    return remainder;
}

static double apply_f64(int32_t op, double a, double b) {
    switch (op) {
    case PYIB_OP_ADD:
        return a + b;
    case PYIB_OP_SUB:
        return a - b;
    case PYIB_OP_MUL:
        return a * b;
    case PYIB_OP_TRUEDIV:
        return a / b;
    case PYIB_OP_FLOORDIV:
        return floor_div_f64(a, b);
    case PYIB_OP_MOD:
        return mod_f64(a, b);
    case PYIB_OP_POW:
        return pow(a, b);
    case PYIB_OP_MAXIMUM:
        return fmax_numpy(a, b);
    case PYIB_OP_MINIMUM:
        return fmin_numpy(a, b);
    default:
        array_fail("array: unknown elementwise operator");
        return 0.0;
    }
}

static float apply_f16(int32_t op, float a, float b) {
    switch (op) {
    case PYIB_OP_ADD:
        return a + b;
    case PYIB_OP_SUB:
        return a - b;
    case PYIB_OP_MUL:
        return a * b;
    case PYIB_OP_TRUEDIV:
        return a / b;
    case PYIB_OP_FLOORDIV:
        return floor_div_f16(a, b);
    case PYIB_OP_MOD:
        return mod_f16(a, b);
    case PYIB_OP_POW:
        return powf(a, b);
    case PYIB_OP_MAXIMUM:
        return fmaxf_numpy(a, b);
    case PYIB_OP_MINIMUM:
        return fminf_numpy(a, b);
    default:
        array_fail("array: unknown elementwise operator");
        return 0.0;
    }
}

static int64_t apply_i64(int32_t op, int64_t a, int64_t b) {
    switch (op) {
    case PYIB_OP_ADD:
        return (int64_t)((uint64_t)a + (uint64_t)b); /* wraps, as numpy's int64 does */
    case PYIB_OP_SUB:
        return (int64_t)((uint64_t)a - (uint64_t)b);
    case PYIB_OP_MUL:
        return (int64_t)((uint64_t)a * (uint64_t)b);
    case PYIB_OP_FLOORDIV:
        return floor_div_i64(a, b);
    case PYIB_OP_MOD:
        return mod_i64(a, b);
    case PYIB_OP_AND:
        return a & b;
    case PYIB_OP_OR:
        return a | b;
    case PYIB_OP_XOR:
        return a ^ b;
    case PYIB_OP_POW: {
        if (b < 0) {
            /* numpy raises here rather than returning a float, because the
             * result dtype is fixed before the values are seen. */
            array_fail("Integers to negative integer powers are not allowed.");
        }
        uint64_t result = 1, base = (uint64_t)a, exponent = (uint64_t)b;
        while (exponent) {
            if (exponent & 1) result *= base;
            exponent >>= 1;
            if (exponent) base *= base;
        }
        return (int64_t)result;
    }
    case PYIB_OP_MAXIMUM:
        return a >= b ? a : b;
    case PYIB_OP_MINIMUM:
        return a <= b ? a : b;
    default:
        array_fail("array: unknown elementwise operator");
        return 0;
    }
}

static bool compare_i64(int32_t op, int64_t a, int64_t b) {
    switch (op) {
    case PYIB_OP_EQ: return a == b;
    case PYIB_OP_NE: return a != b;
    case PYIB_OP_LT: return a < b;
    case PYIB_OP_LE: return a <= b;
    case PYIB_OP_GT: return a > b;
    default: return a >= b;
    }
}

static bool apply_compare(int32_t op, double a, double b) {
    switch (op) {
    case PYIB_OP_EQ:
        return a == b;
    case PYIB_OP_NE:
        return a != b;
    case PYIB_OP_LT:
        return a < b;
    case PYIB_OP_LE:
        return a <= b;
    case PYIB_OP_GT:
        return a > b;
    default:
        return a >= b;
    }
}

/* The result shape of `left op right`, or a failure naming both shapes the way
 * numpy names them. v0 broadcasts a size-1 array (and a scalar, which reaches
 * here as one) against any shape, and nothing else. */
/* Trailing-axis broadcasting, including rank zero and empty axes. */
static void broadcast_merge(int32_t id, int32_t *ndim, int64_t shape[PYIB_ARRAY_MAX_NDIM]) {
    int32_t rank = array_ndims[id];
    int32_t next = rank > *ndim ? rank : *ndim;
    int64_t merged[PYIB_ARRAY_MAX_NDIM] = {1, 1};
    for (int32_t axis = 0; axis < next; axis++) {
        int32_t old_axis = axis - (next - *ndim);
        int32_t new_axis = axis - (next - rank);
        int64_t a = old_axis < 0 ? 1 : shape[old_axis];
        int64_t b = new_axis < 0 ? 1 : array_shapes[id][new_axis];
        if (a != b && a != 1 && b != 1) array_fail("array: operands could not be broadcast together");
        merged[axis] = a == 1 ? b : a;
    }
    *ndim = next;
    memcpy(shape, merged, (size_t)next * sizeof(int64_t));
}

static int64_t broadcast_index(int32_t id, int32_t ndim, const int64_t shape[PYIB_ARRAY_MAX_NDIM], int64_t flat) {
    if (array_ndims[id] == 0) return 0;
    int64_t coords[PYIB_ARRAY_MAX_NDIM] = {0, 0};
    for (int32_t axis = ndim - 1; axis >= 0; axis--) {
        coords[axis] = shape[axis] == 0 ? 0 : flat % shape[axis];
        if (shape[axis] != 0) flat /= shape[axis];
    }
    int64_t result = 0;
    for (int32_t axis = 0; axis < array_ndims[id]; axis++) {
        int64_t extent = array_shapes[id][axis];
        result = result * extent + (extent == 1 ? 0 : coords[axis + ndim - array_ndims[id]]);
    }
    return result;
}

/* ------------------------------------------------- the elementwise loop */

/* Does flat order walk this array's buffer one element at a time?
 *
 * Flat order is row-major over the *shape*, so a contiguous array and a
 * `.reshape` of one both answer yes, while a transpose (strides `{1, columns}`)
 * and a strided slice answer no. A yes means the buffer can be indexed by the
 * flat index directly, which is what lets the loop below drop
 * `array_element_offset` -- and with it the integer division a 2-D index costs.
 * The offset is still the array's own; only the step is assumed. */
static bool array_is_dense(int32_t id) { return array_is_contiguous(id); }

/* Copy `count` elements of `id` into `buffer` in flat order, converting each
 * with `CONVERT`, which names the source element `v`.
 *
 * Only usable inside the two `operand_*` functions below, whose locals it names:
 * `id`, `count` and `buffer`. What it is for is the operand the fast path
 * cannot use where it lies -- a transpose, a strided slice, an int64 array
 * meeting a float64 one -- which used to be gathered through `array_get_at`,
 * one call carrying a dtype switch and, for a 2-D array, an integer division
 * and a modulo *per element* to turn the flat index back into a row and a
 * column.
 *
 * None of that is per element. The dtype picks the expansion, so it is settled
 * before the loop; and the division is not arithmetic to make cheaper but
 * bookkeeping to delete, because walking rows and columns as two nested loops
 * is what the flat index was being decoded back into. The strides then reduce
 * to a pointer step per row and a stride per column.
 *
 * Both the 1-D step and the 2-D column step are versioned on being 1, which is
 * not redundant with `array_is_dense`: a transpose's *rows* are strided while
 * its columns are contiguous, and a `reshape` of a slice can be the other way
 * round. The unit-stride arm is the one that vectorises, and this is what puts
 * each half of a mixed case into it.
 *
 * Rows times columns is exactly `count` -- the caller only takes this path when
 * `count` is the array's own size -- so `k + column` stays inside the buffer. */
#define ARRAY_GATHER(SRC_TYPE, CONVERT)                                            \
    do {                                                                           \
        const SRC_TYPE *source =                                                   \
            (const SRC_TYPE *)array_data[id] + array_offsets[id];                  \
        if (array_ndims[id] == 1) {                                                \
            int64_t step = array_strides[id][0];                                   \
            if (step == 1) {                                                       \
                for (int64_t i = 0; i < count; i++) {                               \
                    SRC_TYPE v = source[i];                                        \
                    buffer[i] = (CONVERT);                                         \
                }                                                                  \
            } else {                                                               \
                for (int64_t i = 0; i < count; i++) {                               \
                    SRC_TYPE v = source[i * step];                                 \
                    buffer[i] = (CONVERT);                                         \
                }                                                                  \
            }                                                                      \
        } else {                                                                   \
            int64_t rows = array_shapes[id][0];                                    \
            int64_t columns = array_shapes[id][1];                                 \
            int64_t row_step = array_strides[id][0];                               \
            int64_t column_step = array_strides[id][1];                            \
            int64_t k = 0;                                                         \
            for (int64_t row = 0; row < rows; row++) {                             \
                const SRC_TYPE *line = source + row * row_step;                    \
                if (column_step == 1) {                                            \
                    for (int64_t column = 0; column < columns; column++) {         \
                        SRC_TYPE v = line[column];                                 \
                        buffer[k + column] = (CONVERT);                            \
                    }                                                              \
                } else {                                                           \
                    for (int64_t column = 0; column < columns; column++) {         \
                        SRC_TYPE v = line[column * column_step];                   \
                        buffer[k + column] = (CONVERT);                            \
                    }                                                              \
                }                                                                  \
                k += columns;                                                      \
            }                                                                      \
        }                                                                          \
    } while (0)

/* One operand of the loop below, as a unit-stride buffer of the type the
 * operator computes in.
 *
 * The point is what it leaves *out* of the loop: every dtype test and every
 * stride multiply is settled here, once, before a single element is touched.
 * An operand already dense and already the right dtype is used where it lies,
 * so the common `a + b` copies nothing. Anything else is gathered in one pass,
 * and `*owned` comes back non-NULL for the caller to free.
 *
 * `count` is the operand's own element count: `size` for an ordinary operand
 * and 1 for one that broadcasts. It is the array's own size in every shape
 * except one -- a size-1 operand against an empty one, where broadcasting gives
 * a result of size 1 and an operand with nothing in it -- and there the general
 * accessor is kept, so that case reads exactly what it read before rather than
 * running off the end of a gather written to trust the shape. */
static const double *operand_f64(int32_t id, int64_t count, void **owned) {
    if (array_dtypes[id] == PYIB_DTYPE_F64 && array_is_dense(id)) {
        return (const double *)array_data[id] + array_offsets[id];
    }
    double *buffer = array_alloc((size_t)(count > 0 ? count : 1) * sizeof(double));
    if (buffer == NULL) {
        array_fail("array: out of memory");
    }
    /* Every stored dtype has a typed gather: a float32 operand widened through
     * `array_get_at`, one dtype switch per element, made a float32 comparison
     * against a scalar some 20x slower than the same one in float64. */
    if (count == array_size_at(id) && array_ndims[id] > 0 && array_ndims[id] <= 2) {
        switch (array_dtypes[id]) {
        case PYIB_DTYPE_F64:
            ARRAY_GATHER(double, v);
            break;
        case PYIB_DTYPE_I64:
            ARRAY_GATHER(int64_t, (double)v);
            break;
        case PYIB_DTYPE_F32:
            ARRAY_GATHER(float, (double)v);
            break;
        case PYIB_DTYPE_F16:
            ARRAY_GATHER(_Float16, (double)v);
            break;
        case PYIB_DTYPE_I8:
            ARRAY_GATHER(int8_t, (double)v);
            break;
        default:
            ARRAY_GATHER(uint8_t, v ? 1.0 : 0.0);
            break;
        }
    } else {
        for (int64_t i = 0; i < count; i++) {
            buffer[i] = array_get_at(id, i);
        }
    }
    *owned = buffer;
    return buffer;
}

/* `operand_f64` for an integer operator. Promotion has already ruled out a
 * float64 operand (`promote` would have made the result float64), so that arm
 * exists only to keep the truncating cast `array_get_i64_at` would have done. */
static const int64_t *operand_i64(int32_t id, int64_t count, void **owned) {
    if (array_dtypes[id] == PYIB_DTYPE_I64 && array_is_dense(id)) {
        return (const int64_t *)array_data[id] + array_offsets[id];
    }
    int64_t *buffer = array_alloc((size_t)(count > 0 ? count : 1) * sizeof(int64_t));
    if (buffer == NULL) {
        array_fail("array: out of memory");
    }
    if (count == array_size_at(id) && array_dtypes[id] <= PYIB_DTYPE_BOOL && array_ndims[id] > 0 && array_ndims[id] <= 2) {
        switch (array_dtypes[id]) {
        case PYIB_DTYPE_I64:
            ARRAY_GATHER(int64_t, v);
            break;
        case PYIB_DTYPE_F64:
            ARRAY_GATHER(double, (int64_t)v);
            break;
        default:
            ARRAY_GATHER(uint8_t, v ? 1 : 0);
            break;
        }
    } else {
        for (int64_t i = 0; i < count; i++) {
            buffer[i] = array_get_i64_at(id, i);
        }
    }
    *owned = buffer;
    return buffer;
}

/* The loop itself, once per operator rather than once per element.
 *
 * Only usable inside the three kernels below, whose parameters it names: `out`,
 * `a`, `b`, `n`, and the two broadcast flags. Broadcasting is a *shape* of loop
 * rather than a test inside one -- a size-1 operand is lifted into a local
 * before the loop starts, which is what stops the vectoriser from having to
 * prove the same load is invariant.
 *
 * `EXPR` names the two elements `x` and `y` and is written as a call to the
 * `apply_*` function above with a literal operator, so those keep their single
 * definition of what an operator *means*: the switch inside them folds away
 * once the operator is a constant, which it is at every use here. */
#define ARRAY_MAP(TYPE, EXPR)                                                      \
    do {                                                                           \
        if (a_scalar && b_scalar) {                                                \
            TYPE x = a[0], y = b[0];                                               \
            for (int64_t i = 0; i < n; i++) out[i] = EXPR;                         \
        } else if (!a_scalar && !b_scalar) {                                       \
            for (int64_t i = 0; i < n; i++) {                                      \
                TYPE x = a[i];                                                     \
                TYPE y = b[i];                                                     \
                out[i] = EXPR;                                                     \
            }                                                                      \
        } else if (b_scalar) {                                                     \
            TYPE y = b[0];                                                         \
            for (int64_t i = 0; i < n; i++) {                                      \
                TYPE x = a[i];                                                     \
                out[i] = EXPR;                                                     \
            }                                                                      \
        } else {                                                                   \
            TYPE x = a[0];                                                         \
            for (int64_t i = 0; i < n; i++) {                                      \
                TYPE y = b[i];                                                     \
                out[i] = EXPR;                                                     \
            }                                                                      \
        }                                                                          \
    } while (0)

/* `out` is `restrict` and the operands are not: the result buffer is always
 * freshly allocated by `array_new_at`, so it aliases neither operand, while the
 * operands may well be the same array (`a + a`). That one qualifier is what
 * tells the vectoriser the stores cannot feed the loads. */
static void binop_f64(double *restrict out, const double *a, const double *b, int64_t n,
                      bool a_scalar, bool b_scalar, int32_t op) {
    switch (op) {
    case PYIB_OP_ADD:
        ARRAY_MAP(double, apply_f64(PYIB_OP_ADD, x, y));
        break;
    case PYIB_OP_SUB:
        ARRAY_MAP(double, apply_f64(PYIB_OP_SUB, x, y));
        break;
    case PYIB_OP_MUL:
        ARRAY_MAP(double, apply_f64(PYIB_OP_MUL, x, y));
        break;
    case PYIB_OP_TRUEDIV:
        ARRAY_MAP(double, apply_f64(PYIB_OP_TRUEDIV, x, y));
        break;
    case PYIB_OP_FLOORDIV:
        ARRAY_MAP(double, apply_f64(PYIB_OP_FLOORDIV, x, y));
        break;
    case PYIB_OP_MOD:
        ARRAY_MAP(double, apply_f64(PYIB_OP_MOD, x, y));
        break;
    case PYIB_OP_POW:
        ARRAY_MAP(double, apply_f64(PYIB_OP_POW, x, y));
        break;
    case PYIB_OP_MAXIMUM:
        ARRAY_MAP(double, apply_f64(PYIB_OP_MAXIMUM, x, y));
        break;
    case PYIB_OP_MINIMUM:
        ARRAY_MAP(double, apply_f64(PYIB_OP_MINIMUM, x, y));
        break;
    default:
        array_fail("array: unknown elementwise operator");
        break;
    }
}

/* A one-dimensional view needs only its signed stride. Reading it directly
 * avoids two full-size gather buffers for e.g. a[::2] + b[::2]. A zero stride
 * broadcasts a scalar; out remains disjoint even when the inputs overlap. */
static void binop_strided_f64(double *restrict out, const double *a, const double *b,
                              int64_t n, int64_t astep, int64_t bstep, int32_t op) {
#define STRIDED_MAP(OP) \
    for (int64_t i = 0; i < n; i++) \
        out[i] = apply_f64(OP, a[i * astep], b[i * bstep]);
    switch (op) {
    case PYIB_OP_ADD: STRIDED_MAP(PYIB_OP_ADD); break;
    case PYIB_OP_SUB: STRIDED_MAP(PYIB_OP_SUB); break;
    case PYIB_OP_MUL: STRIDED_MAP(PYIB_OP_MUL); break;
    case PYIB_OP_TRUEDIV: STRIDED_MAP(PYIB_OP_TRUEDIV); break;
    case PYIB_OP_FLOORDIV: STRIDED_MAP(PYIB_OP_FLOORDIV); break;
    case PYIB_OP_MOD: STRIDED_MAP(PYIB_OP_MOD); break;
    case PYIB_OP_POW: STRIDED_MAP(PYIB_OP_POW); break;
    case PYIB_OP_MAXIMUM: STRIDED_MAP(PYIB_OP_MAXIMUM); break;
    case PYIB_OP_MINIMUM: STRIDED_MAP(PYIB_OP_MINIMUM); break;
    default: array_fail("array: unknown elementwise operator");
    }
#undef STRIDED_MAP
}

static void binary_vector_f64(double *out, int32_t a, int32_t b, int64_t size, int32_t op) {
    if (!size) return;
    binop_strided_f64(out,
        (const double *)array_data[a] + array_offsets[a],
        (const double *)array_data[b] + array_offsets[b], size,
        array_size_at(a) == 1 ? 0 : array_strides[a][0],
        array_size_at(b) == 1 ? 0 : array_strides[b][0], op);
}

/* True division and the comparisons never arrive here -- both fix the result
 * dtype at the call site, to float64 and bool. */
static void binop_i64(int64_t *restrict out, const int64_t *a, const int64_t *b, int64_t n,
                      bool a_scalar, bool b_scalar, int32_t op) {
    switch (op) {
    case PYIB_OP_ADD:
        ARRAY_MAP(int64_t, apply_i64(PYIB_OP_ADD, x, y));
        break;
    case PYIB_OP_SUB:
        ARRAY_MAP(int64_t, apply_i64(PYIB_OP_SUB, x, y));
        break;
    case PYIB_OP_MUL:
        ARRAY_MAP(int64_t, apply_i64(PYIB_OP_MUL, x, y));
        break;
    case PYIB_OP_FLOORDIV:
        ARRAY_MAP(int64_t, apply_i64(PYIB_OP_FLOORDIV, x, y));
        break;
    case PYIB_OP_MOD:
        ARRAY_MAP(int64_t, apply_i64(PYIB_OP_MOD, x, y));
        break;
    case PYIB_OP_AND:
        ARRAY_MAP(int64_t, apply_i64(PYIB_OP_AND, x, y));
        break;
    case PYIB_OP_OR:
        ARRAY_MAP(int64_t, apply_i64(PYIB_OP_OR, x, y));
        break;
    case PYIB_OP_XOR:
        ARRAY_MAP(int64_t, apply_i64(PYIB_OP_XOR, x, y));
        break;
    case PYIB_OP_POW:
        ARRAY_MAP(int64_t, apply_i64(PYIB_OP_POW, x, y));
        break;
    case PYIB_OP_MAXIMUM:
        ARRAY_MAP(int64_t, apply_i64(PYIB_OP_MAXIMUM, x, y));
        break;
    case PYIB_OP_MINIMUM:
        ARRAY_MAP(int64_t, apply_i64(PYIB_OP_MINIMUM, x, y));
        break;
    default:
        array_fail("array: unknown elementwise operator");
        break;
    }
}

/* A comparison reads both operands as float64 whatever their dtypes -- the same
 * widening `apply_compare` has always been handed -- and writes the one byte per
 * element a bool array stores. */
static void binop_bool(uint8_t *restrict out, const double *a, const double *b, int64_t n,
                       bool a_scalar, bool b_scalar, int32_t op) {
    switch (op) {
    case PYIB_OP_EQ:
        ARRAY_MAP(double, apply_compare(PYIB_OP_EQ, x, y) ? 1 : 0);
        break;
    case PYIB_OP_NE:
        ARRAY_MAP(double, apply_compare(PYIB_OP_NE, x, y) ? 1 : 0);
        break;
    case PYIB_OP_LT:
        ARRAY_MAP(double, apply_compare(PYIB_OP_LT, x, y) ? 1 : 0);
        break;
    case PYIB_OP_LE:
        ARRAY_MAP(double, apply_compare(PYIB_OP_LE, x, y) ? 1 : 0);
        break;
    case PYIB_OP_GT:
        ARRAY_MAP(double, apply_compare(PYIB_OP_GT, x, y) ? 1 : 0);
        break;
    case PYIB_OP_GE:
        ARRAY_MAP(double, apply_compare(PYIB_OP_GE, x, y) ? 1 : 0);
        break;
    default:
        array_fail("array: unknown elementwise operator");
        break;
    }
}

/* Dense operands only need broadcast bookkeeping once per inner row. Equal
 * shapes and scalar operands collapse to one call over the entire buffer.
 * The destination must be disjoint from both inputs (binop_f64 uses restrict). */
static void binary_dense_f64(double *out, int32_t a, int32_t b, int32_t rank,
                             const int64_t *shape, int64_t size, int32_t op) {
    if (!size) return;
    const double *x = (const double *)array_data[a] + array_offsets[a];
    const double *y = (const double *)array_data[b] + array_offsets[b];
    int64_t as = array_size_at(a), bs = array_size_at(b);
    if ((as == size || as == 1) && (bs == size || bs == 1)) {
        binop_f64(out, x, y, size, as == 1, bs == 1, op);
        return;
    }
    int64_t inner = rank ? shape[rank - 1] : 1;
    bool ax = !array_ndims[a] || array_shapes[a][array_ndims[a] - 1] == 1;
    bool bx = !array_ndims[b] || array_shapes[b][array_ndims[b] - 1] == 1;
    int64_t astep[PYIB_ARRAY_MAX_NDIM] = {0}, bstep[PYIB_ARRAY_MAX_NDIM] = {0};
    int64_t coordinates[PYIB_ARRAY_MAX_NDIM] = {0}, ai = 0, bi = 0;
    for (int32_t axis = 0; axis < rank - 1; axis++) {
        int32_t aa = axis - (rank - array_ndims[a]), ba = axis - (rank - array_ndims[b]);
        if (aa >= 0 && array_shapes[a][aa] != 1) astep[axis] = array_strides[a][aa];
        if (ba >= 0 && array_shapes[b][ba] != 1) bstep[axis] = array_strides[b][ba];
    }
    for (int64_t start = 0; start < size; start += inner) {
        binop_f64(out + start, x + ai, y + bi, inner, ax, bx, op);
        /* Advance outer coordinates once per row, with no integer division. */
        for (int32_t axis = rank - 2; axis >= 0; axis--) {
            ai += astep[axis]; bi += bstep[axis];
            if (++coordinates[axis] < shape[axis]) break;
            ai -= coordinates[axis] * astep[axis];
            bi -= coordinates[axis] * bstep[axis];
            coordinates[axis] = 0;
        }
    }
}

/* The float32 twins of `binop_f64` and `binary_dense_f64`: the same loops
 * over `float` buffers, each operation rounded to single precision as
 * NumPy's float32 loops are (`apply_f16` is single-precision arithmetic). */
static void binop_f32(float *restrict out, const float *a, const float *b, int64_t n,
                      bool a_scalar, bool b_scalar, int32_t op) {
    switch (op) {
    case PYIB_OP_ADD: ARRAY_MAP(float, apply_f16(PYIB_OP_ADD, x, y)); break;
    case PYIB_OP_SUB: ARRAY_MAP(float, apply_f16(PYIB_OP_SUB, x, y)); break;
    case PYIB_OP_MUL: ARRAY_MAP(float, apply_f16(PYIB_OP_MUL, x, y)); break;
    case PYIB_OP_TRUEDIV: ARRAY_MAP(float, apply_f16(PYIB_OP_TRUEDIV, x, y)); break;
    case PYIB_OP_FLOORDIV: ARRAY_MAP(float, apply_f16(PYIB_OP_FLOORDIV, x, y)); break;
    case PYIB_OP_MOD: ARRAY_MAP(float, apply_f16(PYIB_OP_MOD, x, y)); break;
    case PYIB_OP_POW: ARRAY_MAP(float, apply_f16(PYIB_OP_POW, x, y)); break;
    case PYIB_OP_MAXIMUM: ARRAY_MAP(float, apply_f16(PYIB_OP_MAXIMUM, x, y)); break;
    case PYIB_OP_MINIMUM: ARRAY_MAP(float, apply_f16(PYIB_OP_MINIMUM, x, y)); break;
    default: array_fail("array: unknown elementwise operator"); break;
    }
}

static void binary_dense_f32(float *out, int32_t a, int32_t b, int32_t rank,
                             const int64_t *shape, int64_t size, int32_t op) {
    if (!size) return;
    const float *x = (const float *)array_data[a] + array_offsets[a];
    const float *y = (const float *)array_data[b] + array_offsets[b];
    int64_t as = array_size_at(a), bs = array_size_at(b);
    if ((as == size || as == 1) && (bs == size || bs == 1)) {
        binop_f32(out, x, y, size, as == 1, bs == 1, op);
        return;
    }
    int64_t inner = rank ? shape[rank - 1] : 1;
    bool ax = !array_ndims[a] || array_shapes[a][array_ndims[a] - 1] == 1;
    bool bx = !array_ndims[b] || array_shapes[b][array_ndims[b] - 1] == 1;
    int64_t astep[PYIB_ARRAY_MAX_NDIM] = {0}, bstep[PYIB_ARRAY_MAX_NDIM] = {0};
    int64_t coordinates[PYIB_ARRAY_MAX_NDIM] = {0}, ai = 0, bi = 0;
    for (int32_t axis = 0; axis < rank - 1; axis++) {
        int32_t aa = axis - (rank - array_ndims[a]), ba = axis - (rank - array_ndims[b]);
        if (aa >= 0 && array_shapes[a][aa] != 1) astep[axis] = array_strides[a][aa];
        if (ba >= 0 && array_shapes[b][ba] != 1) bstep[axis] = array_strides[b][ba];
    }
    for (int64_t start = 0; start < size; start += inner) {
        binop_f32(out + start, x + ai, y + bi, inner, ax, bx, op);
        for (int32_t axis = rank - 2; axis >= 0; axis--) {
            ai += astep[axis]; bi += bstep[axis];
            if (++coordinates[axis] < shape[axis]) break;
            ai -= coordinates[axis] * astep[axis];
            bi -= coordinates[axis] * bstep[axis];
            coordinates[axis] = 0;
        }
    }
}

/* `left op right`.
 *
 * What this used to be was a loop over the flat index with three tests in it --
 * the result dtype, then inside `array_get_at` and `array_set_at` the *operand*
 * dtypes, and inside `array_element_offset` a division per element for a 2-D
 * array -- around one `apply_*` call whose own switch ran per element too. None
 * of that varies across the loop, and all of it stopped the loop from being
 * vectorised: an indexed call through two switches is not a shape any
 * autovectoriser can take.
 *
 * So every one of those decisions is made here instead, before the loop: the
 * result dtype picks the kernel, each operand is turned into a unit-stride
 * buffer of the computed type, and the operator is a literal inside the kernel.
 * What is left is `out[i] = x + y` over three contiguous buffers, which clang
 * vectorises on its own. The `apply_*` functions are still the only statement
 * of what an operator means; they are now inlined with a constant operator
 * rather than called with a variable one. */
static int32_t binary_dtype(int32_t left, int32_t right, int32_t op) {
    if (op < PYIB_OP_ADD || op > PYIB_OP_XOR) array_fail("array: unknown binary operator");
    int32_t dtype;
    if (op_is_comparison(op)) {
        dtype = PYIB_DTYPE_BOOL;
    } else if (op == PYIB_OP_TRUEDIV) {
        dtype = promote(left, right);
        if (!dtype_float(dtype)) dtype = PYIB_DTYPE_F64;
    } else {
        dtype = promote(left, right);
    }

    if (op_is_bitwise(op) && dtype_float(dtype)) {
        array_fail(op == PYIB_OP_AND ? "numpy: ufunc 'bitwise_and' not supported for the input types"
                   : op == PYIB_OP_OR ? "numpy: ufunc 'bitwise_or' not supported for the input types"
                   : "numpy: ufunc 'bitwise_xor' not supported for the input types");
    }
    if (dtype == PYIB_DTYPE_BOOL && !op_is_comparison(op)) {
        if (op == PYIB_OP_SUB) array_fail("array: boolean subtraction is not supported");
        if (op == PYIB_OP_FLOORDIV || op == PYIB_OP_POW || op == PYIB_OP_MOD) dtype = PYIB_DTYPE_I8;
    }

    return dtype;
}

static int32_t array_binop_at(int32_t left, int32_t right, int32_t op) {
    int32_t ndim = 0;
    int64_t shape[PYIB_ARRAY_MAX_NDIM] = {1};
    broadcast_merge(left, &ndim, shape);
    broadcast_merge(right, &ndim, shape);

    int32_t dtype = binary_dtype(array_dtypes[left], array_dtypes[right], op);

    /* Nothing may hold a column pointer across this: a fresh row grows the
     * table, and `array_data` among the rest is realloc'd out from under it. */
    int32_t out = array_new_shape_at(dtype, ndim, shape);
    array_scalars[out] = ndim == 0;
    int64_t size = array_size_at(out);
    if (dtype == PYIB_DTYPE_F64 && array_dtypes[left] == PYIB_DTYPE_F64 &&
        array_dtypes[right] == PYIB_DTYPE_F64 && array_is_dense(left) && array_is_dense(right)) {
        binary_dense_f64(array_data[out], left, right, ndim, shape, size, op);
        return out;
    }
    if (dtype == PYIB_DTYPE_F64 && array_dtypes[left] == PYIB_DTYPE_F64 &&
        array_dtypes[right] == PYIB_DTYPE_F64 && ndim == 1) {
        binary_vector_f64(array_data[out], left, right, size, op);
        return out;
    }
    if (dtype == PYIB_DTYPE_F32 && array_dtypes[left] == PYIB_DTYPE_F32 &&
        array_dtypes[right] == PYIB_DTYPE_F32 && array_is_dense(left) && array_is_dense(right)) {
        binary_dense_f32(array_data[out], left, right, ndim, shape, size, op);
        return out;
    }
    /* Exactly the old `left_size == 1 ? 0 : i`, decided once. */
    bool a_scalar = array_size_at(left) == 1;
    bool b_scalar = array_size_at(right) == 1;

    bool simple = (a_scalar || (array_ndims[left] == ndim && !memcmp(array_shapes[left], shape, (size_t)ndim * sizeof(int64_t)))) &&
                  (b_scalar || (array_ndims[right] == ndim && !memcmp(array_shapes[right], shape, (size_t)ndim * sizeof(int64_t))));
    if (op_is_comparison(op) && !dtype_float(array_dtypes[left]) && !dtype_float(array_dtypes[right])) {
        for (int64_t i = 0; i < size; i++) array_set_at(out, i, compare_i64(op,
            array_get_i64_at(left, broadcast_index(left, ndim, shape, i)),
            array_get_i64_at(right, broadcast_index(right, ndim, shape, i))));
        return out;
    }
    if (!simple || dtype_single(dtype) || dtype == PYIB_DTYPE_I8 ||
        (dtype == PYIB_DTYPE_BOOL && !op_is_comparison(op))) {
        for (int64_t i = 0; i < size; i++) {
            int64_t a = broadcast_index(left, ndim, shape, i);
            int64_t b = broadcast_index(right, ndim, shape, i);
            if (dtype == PYIB_DTYPE_I8 || dtype == PYIB_DTYPE_I64) {
                array_set_i64_at(out, i, apply_i64(op, array_get_i64_at(left, a), array_get_i64_at(right, b)));
            } else if (dtype == PYIB_DTYPE_BOOL) {
                double x = array_get_at(left, a), y = array_get_at(right, b);
                array_set_at(out, i, op_is_comparison(op) ? apply_compare(op, x, y) :
                             bool_binop(op, x != 0, y != 0));
            } else {
                double x = array_get_at(left, a), y = array_get_at(right, b);
                array_set_at(out, i, dtype_single(dtype) ? apply_f16(op, (float)x, (float)y) : apply_f64(op, x, y));
            }
        }
        return out;
    }
    void *a_owned = NULL;
    void *b_owned = NULL;
    /* `array_new_at` gives a contiguous buffer at offset 0, so the result needs
     * none of the preparation the operands do. */
    if (dtype == PYIB_DTYPE_I64) {
        const int64_t *a = operand_i64(left, a_scalar ? 1 : size, &a_owned);
        const int64_t *b = operand_i64(right, b_scalar ? 1 : size, &b_owned);
        binop_i64((int64_t *)array_data[out], a, b, size, a_scalar, b_scalar, op);
    } else {
        const double *a = operand_f64(left, a_scalar ? 1 : size, &a_owned);
        const double *b = operand_f64(right, b_scalar ? 1 : size, &b_owned);
        if (dtype == PYIB_DTYPE_BOOL) {
            binop_bool((uint8_t *)array_data[out], a, b, size, a_scalar, b_scalar, op);
        } else {
            binop_f64((double *)array_data[out], a, b, size, a_scalar, b_scalar, op);
        }
    }
    /* NULL unless the operand had to be converted, and free takes that. */
    array_free(a_owned);
    array_free(b_owned);
    return out;
}

/* One scalar kernel per catalog row; shape/strides/allocation and dtype
 * dispatch belong to this shared implementation, never to a public name. */
enum UnaryPolicy { UNARY_SAME, UNARY_NUMERIC, UNARY_REAL, UNARY_PREDICATE, UNARY_SQUARE };
static const enum UnaryPolicy unary_policies[PYIB_UNARY_COUNT] = {
#define NUMPY_UNARY_OP(symbol, code, name, policy, real, integral) [code] = UNARY_##policy,
#define NUMPY_UNARY_ALIAS(name, symbol)
#include "numpy_unary.def"
#undef NUMPY_UNARY_OP
#undef NUMPY_UNARY_ALIAS
};

static double unary_real(double value, int32_t op) {
    switch (op) {
#define NUMPY_UNARY_OP(symbol, code, name, policy, real, integral) case code: return (real);
#define NUMPY_UNARY_ALIAS(name, symbol)
#include "numpy_unary.def"
#undef NUMPY_UNARY_OP
#undef NUMPY_UNARY_ALIAS
    default: array_fail("array: unknown unary operator"); return 0.0;
    }
}

static int64_t unary_integral(int64_t value, int32_t op) {
    switch (op) {
#define NUMPY_UNARY_OP(symbol, code, name, policy, real, integral) case code: return (integral);
#define NUMPY_UNARY_ALIAS(name, symbol)
#include "numpy_unary.def"
#undef NUMPY_UNARY_OP
#undef NUMPY_UNARY_ALIAS
    default: array_fail("array: unknown unary operator"); return 0;
    }
}

/* Half-precision loops evaluate in float32, then round once into the buffer. */
static float unary_half(float value, int32_t op) {
#define fabs fabsf
#define sqrt sqrtf
#define exp expf
#define sin sinf
#define cos cosf
#define tan tanf
#define log logf
#define log10 log10f
#define floor floorf
#define ceil ceilf
    switch (op) {
#define NUMPY_UNARY_OP(symbol, code, name, policy, real, integral) case code: return (real);
#define NUMPY_UNARY_ALIAS(name, symbol)
#include "numpy_unary.def"
#undef NUMPY_UNARY_OP
#undef NUMPY_UNARY_ALIAS
    default: array_fail("array: unknown unary operator"); return 0;
    }
#undef fabs
#undef sqrt
#undef exp
#undef sin
#undef cos
#undef tan
#undef log
#undef log10
#undef floor
#undef ceil
}

static int32_t unary_dtype(int32_t input, int32_t op) {
    if (op < 0 || op >= PYIB_UNARY_COUNT) array_fail("array: unknown unary operator");
    enum UnaryPolicy policy = unary_policies[op];
    if (policy == UNARY_PREDICATE) return PYIB_DTYPE_BOOL;
    if (input == PYIB_DTYPE_BOOL) {
        if (policy == UNARY_NUMERIC) array_fail("array: this unary ufunc is not supported on a bool array");
        if (policy == UNARY_REAL) return PYIB_DTYPE_F16;
        if (policy == UNARY_SQUARE) return PYIB_DTYPE_I8;
    }
    if (policy == UNARY_REAL && input == PYIB_DTYPE_I8) return PYIB_DTYPE_F16;
    if (policy == UNARY_REAL && !dtype_float(input)) return PYIB_DTYPE_F64;
    return input;
}

static bool same_kind_cast(int32_t from, int32_t to) {
    if (dtype_float(from)) return dtype_float(to);
    if (from == PYIB_DTYPE_BOOL) return true;
    return to != PYIB_DTYPE_BOOL;
}

/* Expand the shared catalog with the opcode outside the loop so contiguous
 * real-valued ufuncs can vectorize without per-element dtype/shape dispatch. */
/* The catalog's code for exp, read from the same table every unary kernel
 * expands, so a renumbering cannot leave the fast path on the wrong op. */
enum {
#define NUMPY_UNARY_OP(symbol, code, name, policy, real, integral) UNARY_##symbol##_CODE = code,
#define NUMPY_UNARY_ALIAS(name, symbol)
#include "numpy_unary.def"
#undef NUMPY_UNARY_OP
#undef NUMPY_UNARY_ALIAS
};

static void unary_strided_f64(double *restrict out, const double *source, int64_t size,
                              int64_t step, int32_t op) {
    switch (op) {
#define NUMPY_UNARY_OP(symbol, code, name, policy, real, integral) \
    case code: \
        for (int64_t i = 0; i < size; i++) { double value = source[i * step]; out[i] = (real); } \
        return;
#define NUMPY_UNARY_ALIAS(name, symbol)
#include "numpy_unary.def"
#undef NUMPY_UNARY_OP
#undef NUMPY_UNARY_ALIAS
    default: array_fail("array: unknown unary operator");
    }
}

/* Set once, before the program runs, by code the compiler emits when the
 * program was compiled with PYIB_FAST_MATH=1. Off, every ufunc stays
 * bit-identical to libm and so to NumPy on the same platform. */
static bool numpy_fast_math;
void pyib_numpy_set_fast_math(bool enabled) { numpy_fast_math = enabled; }

/* Dense float64 exp through the platform's vector exp, when fast math is on.
 *
 * Only inputs for which libm's exp raises none of the flags pyib refuses --
 * invalid, divide-by-zero, overflow -- take this path: every value at most
 * 709 and none NaN (the comparison is false for NaN and +inf; -inf is fine
 * and gives 0). Then no warning can be lost, and whatever flags the vector
 * library raises internally are cleared, so the caller's refusal check sees
 * exactly what the libm loop would have left. Returns false, having written
 * nothing, when the path does not apply. */
static bool fast_exp_f64(double *out, const double *in, int64_t size) {
    if (!numpy_fast_math || size < 1) return false;
    /* `in[i] <= 709.0` written as a float comparison is an ordered compare,
     * which may raise FE_INVALID on a NaN: the vectorized loop the JIT's
     * runtime build makes of it does (cmplepd), and the caller then refused a
     * NaN that NumPy passes through. The same test on the bit pattern raises
     * nothing: not NaN (magnitude bits at most +inf's), and either negative
     * or no larger than 709.0's bits -- for non-negative doubles the integer
     * order is the float order. */
    const uint64_t limit = 0x4086280000000000ull; /* the bits of 709.0 */
    bool quiet = true;
    for (int64_t i = 0; i < size; i++) {
        uint64_t bits;
        memcpy(&bits, &in[i], sizeof bits);
        uint64_t magnitude = bits & 0x7fffffffffffffffull;
        quiet &= magnitude <= 0x7ff0000000000000ull && ((bits >> 63) != 0 || bits <= limit);
    }
    if (!quiet) return false;
    if (!pyib_numpy_vector_exp(out, in, size)) return false;
    feclearexcept(FE_ALL_EXCEPT);
    return true;
}

/* `unary_strided_f64` over float32 buffers, with the float libm functions
 * `unary_half` uses -- which is what NumPy's float32 loops call (exp, log,
 * tan, sqrt, log10 match it bit for bit; sin/cos are within one ulp). */
static void unary_strided_f32(float *restrict out, const float *source, int64_t size,
                              int64_t step, int32_t op) {
#define fabs fabsf
#define sqrt sqrtf
#define exp expf
#define sin sinf
#define cos cosf
#define tan tanf
#define log logf
#define log10 log10f
#define floor floorf
#define ceil ceilf
    switch (op) {
#define NUMPY_UNARY_OP(symbol, code, name, policy, real, integral) \
    case code: \
        for (int64_t i = 0; i < size; i++) { float value = source[i * step]; out[i] = (real); } \
        return;
#define NUMPY_UNARY_ALIAS(name, symbol)
#include "numpy_unary.def"
#undef NUMPY_UNARY_OP
#undef NUMPY_UNARY_ALIAS
    default: array_fail("array: unknown unary operator");
    }
#undef fabs
#undef sqrt
#undef exp
#undef sin
#undef cos
#undef tan
#undef log
#undef log10
#undef floor
#undef ceil
}

/* Dense float32 exp, bit-identical to glibc's expf and vectorizable.
 *
 * glibc (2.27 on) computes expf in double: x*32/ln2 splits into an integer k
 * and a remainder r, 2^(k/32) comes from a 32-entry table, and a cubic in r
 * does the rest. The same steps with the same constants give the same float,
 * and a loop with no call in it vectorizes -- several times faster than one
 * expf call per element. x86-64 glibc carries two builds of that routine, one
 * whose compiler fused the multiply-adds (chosen on CPUs with FMA and AVX2)
 * and one with plain operations; they round differently on a few inputs, so
 * both are written out here, and the one this process's expf agrees with is
 * picked on first use. Both were compared with glibc 2.39's two builds over
 * all 2^32 floats, with no difference.
 *
 * The table holds 2^(i/32) as double bits, minus i << 47 -- the exponent
 * bits `ki << 47` adds back. Lanes the table does not cover are steered:
 * |x| >= 88 or NaN to the libm call afterwards (overflow, infinities, NaN
 * and the subnormal band glibc treats apart), and x below glibc's underflow
 * bound to the +0 glibc returns there. Inside |x| < 88 the arithmetic raises
 * no flag but inexact and underflow, which ufunc callers do not refuse. */
static const uint64_t expf_table[32] = {
    0x3ff0000000000000, 0x3fefd9b0d3158574, 0x3fefb5586cf9890f, 0x3fef9301d0125b51,
    0x3fef72b83c7d517b, 0x3fef54873168b9aa, 0x3fef387a6e756238, 0x3fef1e9df51fdee1,
    0x3fef06fe0a31b715, 0x3feef1a7373aa9cb, 0x3feedea64c123422, 0x3feece086061892d,
    0x3feebfdad5362a27, 0x3feeb42b569d4f82, 0x3feeab07dd485429, 0x3feea47eb03a5585,
    0x3feea09e667f3bcd, 0x3fee9f75e8ec5f74, 0x3feea11473eb0187, 0x3feea589994cce13,
    0x3feeace5422aa0db, 0x3feeb737b0cdc5e5, 0x3feec49182a3f090, 0x3feed503b23e255d,
    0x3feee89f995ad3ad, 0x3feeff76f2fb5e47, 0x3fef199bdd85529c, 0x3fef3720dcef9069,
    0x3fef5818dcfba487, 0x3fef7c97337b9b5f, 0x3fefa4afa2a490da, 0x3fefd0765b6e4540,
};
#define EXPF_SHIFT 0x1.8p+52
#define EXPF_INVLN2N 0x1.71547652b82fep+5
#define EXPF_C0 0x1.c6af84b912394p-20
#define EXPF_C1 0x1.ebfce50fac4f3p-13
#define EXPF_C2 0x1.62e42ff0c52d6p-6
#define EXPF_ZERO_BELOW -0x1.9fe368p6f

static inline uint64_t expf_bits(double value) { uint64_t u; memcpy(&u, &value, sizeof u); return u; }
static inline double expf_double(uint64_t u) { double value; memcpy(&value, &u, sizeof value); return value; }

#define EXPF_LOOP(FUSED)                                                          \
    int64_t outside = 0;                                                          \
    for (int64_t i = 0; i < n; i++) {                                             \
        float x = in[i];                                                          \
        bool inside = fabsf(x) < 88.0f;                                           \
        outside += !inside & !(x < EXPF_ZERO_BELOW);                              \
        double xd = inside ? (double)x : 0.0;                                     \
        double kd, r, y;                                                          \
        uint64_t ki;                                                              \
        if (FUSED) {                                                              \
            kd = __builtin_fma(EXPF_INVLN2N, xd, EXPF_SHIFT);                     \
            ki = expf_bits(kd);                                                   \
            kd -= EXPF_SHIFT;                                                     \
            r = __builtin_fma(EXPF_INVLN2N, xd, -kd);                             \
        } else {                                                                  \
            double z = EXPF_INVLN2N * xd;                                         \
            kd = z + EXPF_SHIFT;                                                  \
            ki = expf_bits(kd);                                                   \
            kd -= EXPF_SHIFT;                                                     \
            r = z - kd;                                                           \
        }                                                                         \
        double s = expf_double(expf_table[ki & 31] + (ki << 47));                 \
        if (FUSED) {                                                              \
            double z = __builtin_fma(EXPF_C0, r, EXPF_C1);                        \
            y = __builtin_fma(z, r * r, __builtin_fma(r, EXPF_C2, 1.0));          \
        } else {                                                                  \
            double z = EXPF_C0 * r + EXPF_C1;                                     \
            y = z * (r * r) + (EXPF_C2 * r + 1.0);                                \
        }                                                                         \
        out[i] = x < EXPF_ZERO_BELOW ? 0.0f : (float)(y * s);                     \
    }                                                                             \
    for (int64_t i = 0; outside > 0 && i < n; i++)                                \
        if (!(fabsf(in[i]) < 88.0f) && !(in[i] < EXPF_ZERO_BELOW)) out[i] = expf(in[i]);

static void expf_dense_fused(float *restrict out, const float *restrict in, int64_t n) {
    EXPF_LOOP(1)
}

static void expf_dense_plain(float *restrict out, const float *restrict in, int64_t n) {
#ifdef __clang__
#pragma clang fp contract(off)
#endif
    EXPF_LOOP(0)
}
#undef EXPF_LOOP

/* The two inputs on which glibc's fused and plain builds disagree, then a
 * spread over the table's range, which no other libm is likely to match. */
static bool expf_variant_matches(void (*kernel)(float *restrict, const float *restrict, int64_t)) {
    enum { SAMPLES = 258 };
    float in[SAMPLES], out[SAMPLES];
    in[0] = 0x1.04845ep+5f;
    in[1] = -0x1.f8cbb2p+5f;
    uint32_t state = 12345;
    for (int i = 2; i < SAMPLES; i++) {
        state = state * 1664525u + 1013904223u;
        in[i] = ((float)(state >> 8) / 16777216.0f - 0.5f) * 210.0f;
    }
    kernel(out, in, SAMPLES);
    for (int i = 0; i < SAMPLES; i++) {
        float expected = expf(in[i]);
        if (memcmp(&expected, &out[i], sizeof expected) != 0) return false;
    }
    return true;
}

/* Returns false, having written nothing, when neither variant reproduces this
 * process's expf -- a libm other than glibc's -- so the caller's libm loop runs. */
static bool expf_dense(float *out, const float *in, int64_t n) {
    static int variant; /* 0 unknown, 1 fused, 2 plain, -1 neither */
    if (variant == 0) {
        fenv_t environment;
        feholdexcept(&environment);
        variant = expf_variant_matches(expf_dense_fused) ? 1
            : expf_variant_matches(expf_dense_plain) ? 2 : -1;
        fesetenv(&environment);
    }
    if (variant == 1) expf_dense_fused(out, in, n);
    else if (variant == 2) expf_dense_plain(out, in, n);
    return variant > 0;
}

/* A contiguous float32 or float64 copy of a dense array, for an operand whose
 * dtype differs from a ufunc's result dtype. NumPy converts such an operand to
 * the result dtype before the operation, so computing on the copy is the same
 * arithmetic: `bool * float32` is float32(bool) * float32. Conversions to
 * float32 go through double where `array_get_at` did, so an int64 rounds as it
 * always has here. */
static int32_t dense_cast_at(int32_t id, int32_t dtype) {
    int32_t result = array_new_shape_at(dtype, array_ndims[id], array_shapes[id]);
    int64_t n = array_size_at(id);
    const char *base = (const char *)array_data[id] + (size_t)array_offsets[id] * array_item_size(array_dtypes[id]);
#define DENSE_CAST(DST, SRC, CONVERT)                                              \
    do {                                                                           \
        DST *out = (DST *)array_data[result];                                      \
        const SRC *in = (const SRC *)base;                                         \
        for (int64_t i = 0; i < n; i++) { SRC v = in[i]; out[i] = (CONVERT); }      \
    } while (0)
    if (dtype == PYIB_DTYPE_F64) {
        switch (array_dtypes[id]) {
        case PYIB_DTYPE_F32: DENSE_CAST(double, float, (double)v); break;
        case PYIB_DTYPE_F16: DENSE_CAST(double, _Float16, (double)v); break;
        case PYIB_DTYPE_I64: DENSE_CAST(double, int64_t, (double)v); break;
        case PYIB_DTYPE_I8: DENSE_CAST(double, int8_t, (double)v); break;
        case PYIB_DTYPE_BOOL: DENSE_CAST(double, uint8_t, v ? 1.0 : 0.0); break;
        default: DENSE_CAST(double, double, v); break;
        }
    } else {
        switch (array_dtypes[id]) {
        case PYIB_DTYPE_F64: DENSE_CAST(float, double, (float)v); break;
        case PYIB_DTYPE_F16: DENSE_CAST(float, _Float16, (float)v); break;
        case PYIB_DTYPE_I64: DENSE_CAST(float, int64_t, (float)(double)v); break;
        case PYIB_DTYPE_I8: DENSE_CAST(float, int8_t, (float)v); break;
        case PYIB_DTYPE_BOOL: DENSE_CAST(float, uint8_t, v ? 1.0f : 0.0f); break;
        default: DENSE_CAST(float, float, v); break;
        }
    }
#undef DENSE_CAST
    array_scalars[result] = array_scalars[id];
    return result;
}

static int32_t ufunc_into_at(int32_t id, int32_t right, int32_t op, int32_t destination, int32_t mask) {
    int32_t dtype = right < 0 ? unary_dtype(array_dtypes[id], op) : binary_dtype(array_dtypes[id], array_dtypes[right], op);
    int32_t ndim = 0;
    int64_t shape[PYIB_ARRAY_MAX_NDIM] = {1, 1};
    broadcast_merge(id, &ndim, shape);
    if (right >= 0) broadcast_merge(right, &ndim, shape);
    if (mask >= 0) {
        if (array_dtypes[mask] != PYIB_DTYPE_BOOL) array_fail("numpy: where array must have bool dtype (safe casting)");
        broadcast_merge(mask, &ndim, shape);
    }
    if (destination >= 0) {
        if (array_scalars[destination]) array_fail("numpy: out must be an ndarray, not a NumPy scalar");
        if (!same_kind_cast(dtype, array_dtypes[destination])) array_fail("numpy: out dtype cannot receive this ufunc result with same_kind casting");
        broadcast_merge(destination, &ndim, shape);
        if (array_ndims[destination] != ndim) array_fail("numpy: out shape does not match the broadcast shape");
        for (int32_t axis = 0; axis < ndim; axis++) {
            if (array_shapes[destination][axis] != shape[axis]) array_fail("numpy: out shape does not match the broadcast shape");
        }
    }
    validate_shape_capacity(dtype, ndim, shape);
    int64_t size = 1;
    for (int32_t axis = 0; axis < ndim; axis++) size *= shape[axis];
    /* The Python bridge represents default where=True as a bool scalar. Its
     * shape has already participated in broadcasting, so it is safe to lift
     * the one mask value out of the loop as well. */
    bool unmasked = mask < 0 || (array_size_at(mask) == 1 && array_get_at(mask, 0) != 0);
    /* Arithmetic whose result is float32 or float64 on dense operands of
     * another dtype -- `np.multiply(z >= 0, two)`, a bool mask times floats --
     * took the element-at-a-time loop below, two dtype switches and a
     * broadcast index per element: 100x NumPy's time. Convert those operands
     * to the result dtype and take the dense kernels instead. */
    if (right >= 0 && unmasked && destination < 0 && !op_is_comparison(op) &&
        (dtype == PYIB_DTYPE_F32 || dtype == PYIB_DTYPE_F64) &&
        (array_dtypes[id] != dtype || array_dtypes[right] != dtype) &&
        array_is_dense(id) && array_is_dense(right)) {
        int32_t a = array_dtypes[id] == dtype ? id : dense_cast_at(id, dtype);
        int32_t b = array_dtypes[right] == dtype ? right : dense_cast_at(right, dtype);
        int32_t result = ufunc_into_at(a, b, op, -1, -1);
        if (a != id) pyib_array_release(array_id_of(a));
        if (b != right) pyib_array_release(array_id_of(b));
        return result;
    }
    /* Comparisons between float operands, each the full broadcast shape or a
     * single value: widened to float64 (exact) and compared by the same kernel
     * `array_binop_at` uses. Like that path, and like NumPy, a NaN compares
     * false without a warning. */
    if (right >= 0 && unmasked && destination < 0 && op_is_comparison(op) &&
        dtype_float(array_dtypes[id]) && dtype_float(array_dtypes[right])) {
        int64_t left_size = array_size_at(id), right_size = array_size_at(right);
        if ((left_size == size || left_size == 1) && (right_size == size || right_size == 1)) {
            int32_t result = array_new_shape_at(PYIB_DTYPE_BOOL, ndim, shape);
            void *a_owned = NULL, *b_owned = NULL;
            const double *a = operand_f64(id, left_size == size ? size : 1, &a_owned);
            const double *b = operand_f64(right, right_size == size ? size : 1, &b_owned);
            binop_bool((uint8_t *)array_data[result], a, b, size, left_size != size, right_size != size, op);
            array_free(a_owned);
            array_free(b_owned);
            array_scalars[result] = ndim == 0;
            return result;
        }
    }
    bool dense = unmasked && dtype == PYIB_DTYPE_F64 &&
        array_dtypes[id] == PYIB_DTYPE_F64 && (array_is_dense(id) || ndim == 1) &&
        (right >= 0 ? array_dtypes[right] == PYIB_DTYPE_F64 && (array_is_dense(right) || ndim == 1)
                    : array_size_at(id) == size) &&
        (destination < 0 || (array_dtypes[destination] == PYIB_DTYPE_F64 && array_is_dense(destination)));
    if (dense) {
        /* Views of one buffer conservatively retain snapshot semantics. Only
         * independently owned storage may bypass the temporary allocation. */
        bool direct = destination >= 0 && array_data[destination] != array_data[id] &&
            (right < 0 || array_data[destination] != array_data[right]);
        int32_t result = direct ? destination : array_new_shape_at(dtype, ndim, shape);
        double *target = (double *)array_data[result] + array_offsets[result];
        fenv_t environment;
        if (feholdexcept(&environment) != 0) array_fail("array: cannot inspect floating-point status");
        if (right >= 0) {
            if (array_is_dense(id) && array_is_dense(right))
                binary_dense_f64(target, id, right, ndim, shape, size, op);
            else binary_vector_f64(target, id, right, size, op);
        } else if (!(op == UNARY_EXP_CODE && array_is_dense(id) &&
                     fast_exp_f64(target, (const double *)array_data[id] + array_offsets[id], size)))
            unary_strided_f64(target, (const double *)array_data[id] + array_offsets[id],
                              size, array_is_dense(id) ? 1 : array_strides[id][0], op);
        int raised = fetestexcept(FE_INVALID | FE_DIVBYZERO | FE_OVERFLOW);
        (void)fesetenv(&environment);
        if (raised) array_fail("array: floating-point warnings from a NumPy ufunc are not supported");
        if (destination < 0) { array_scalars[result] = ndim == 0; return result; }
        if (!direct) {
            memcpy((double *)array_data[destination] + array_offsets[destination], target, (size_t)size * sizeof(double));
            pyib_array_release(array_id_of(result));
        }
        return destination;
    }
    /* The same dense route for float32 without `out`: both operands float32
     * and dense (or a unary op on a dense float32 array). */
    bool dense32 = unmasked && destination < 0 && dtype == PYIB_DTYPE_F32 &&
        array_dtypes[id] == PYIB_DTYPE_F32 && array_is_dense(id) &&
        (right >= 0 ? array_dtypes[right] == PYIB_DTYPE_F32 && array_is_dense(right)
                    : array_size_at(id) == size);
    if (dense32) {
        int32_t result = array_new_shape_at(dtype, ndim, shape);
        float *target = (float *)array_data[result];
        fenv_t environment;
        if (feholdexcept(&environment) != 0) array_fail("array: cannot inspect floating-point status");
        if (right >= 0) binary_dense_f32(target, id, right, ndim, shape, size, op);
        else if (!(op == UNARY_EXP_CODE &&
                   expf_dense(target, (const float *)array_data[id] + array_offsets[id], size)))
            unary_strided_f32(target, (const float *)array_data[id] + array_offsets[id], size, 1, op);
        int raised = fetestexcept(FE_INVALID | FE_DIVBYZERO | FE_OVERFLOW);
        (void)fesetenv(&environment);
        if (raised) array_fail("array: floating-point warnings from a NumPy ufunc are not supported");
        array_scalars[result] = ndim == 0;
        return result;
    }
    /* Compute a temporary before touching out: overlapping input/output/mask
     * views cannot change a later read. Masked-off kernels never execute. */
    int32_t result = array_new_shape_at(dtype, ndim, shape);
    size = array_size_at(result);
    memset(array_data[result], 0, (size_t)size * array_item_size(dtype));
    uint8_t *selected = array_alloc((size_t)(size ? size : 1));
    if (selected == NULL) array_fail("array: out of memory");
    fenv_t environment;
    if (feholdexcept(&environment) != 0) array_fail("array: cannot inspect floating-point status");
    for (int64_t i = 0; i < size; i++) {
        selected[i] = mask < 0 || array_get_at(mask, broadcast_index(mask, ndim, shape, i)) != 0;
        if (!selected[i]) continue;
        int64_t source = broadcast_index(id, ndim, shape, i);
        if (right >= 0) {
            int64_t second = broadcast_index(right, ndim, shape, i);
            if (op_is_comparison(op)) {
                bool compared = !dtype_float(array_dtypes[id]) && !dtype_float(array_dtypes[right])
                    ? compare_i64(op, array_get_i64_at(id, source), array_get_i64_at(right, second))
                    : apply_compare(op, array_get_at(id, source), array_get_at(right, second));
                array_set_at(result, i, compared);
            } else if (dtype == PYIB_DTYPE_BOOL) {
                bool x = array_get_at(id, source) != 0, y = array_get_at(right, second) != 0;
                array_set_at(result, i, bool_binop(op, x, y));
            } else if (!dtype_float(dtype)) {
                array_set_i64_at(result, i, apply_i64(op, array_get_i64_at(id, source), array_get_i64_at(right, second)));
            } else {
                double x = array_get_at(id, source), y = array_get_at(right, second);
                array_set_at(result, i, dtype_single(dtype) ? apply_f16(op, (float)x, (float)y) : apply_f64(op, x, y));
            }
        } else if (!dtype_float(dtype) && !dtype_float(array_dtypes[id])) {
            array_set_i64_at(result, i, unary_integral(array_get_i64_at(id, source), op));
        } else if (array_dtypes[id] == PYIB_DTYPE_F16 || dtype_single(dtype)) {
            array_set_at(result, i, unary_half((float)array_get_at(id, source), op));
        } else {
            array_set_at(result, i, unary_real(array_get_at(id, source), op));
        }
    }
    int raised = fetestexcept(FE_INVALID | FE_DIVBYZERO | FE_OVERFLOW);
    (void)fesetenv(&environment);
    if (raised) array_fail("array: floating-point warnings from a NumPy ufunc are not supported");
    if (destination < 0) {
        array_scalars[result] = ndim == 0;
        array_free(selected);
        return result;
    }
    if (feholdexcept(&environment) != 0) array_fail("array: cannot inspect floating-point status");
    for (int64_t i = 0; i < size; i++) {
        if (!selected[i]) continue;
        if (dtype_float(dtype)) array_set_at(destination, i, array_get_at(result, i));
        else array_set_i64_at(destination, i, array_get_i64_at(result, i));
    }
    raised = fetestexcept(FE_INVALID | FE_DIVBYZERO | FE_OVERFLOW);
    (void)fesetenv(&environment);
    if (raised) array_fail("array: floating-point warnings from a NumPy ufunc are not supported");
    pyib_array_release(array_id_of(result));
    array_free(selected);
    return destination;
}

static int32_t array_unary_at(int32_t id, int32_t op) {
    return ufunc_into_at(id, -1, op, -1, -1);
}

/* ------------------------------------------------------------ reductions */

/* numpy's `pairwise_sum`, transcribed from `loops.c.src`.
 *
 * Not an optimisation -- a correctness requirement. `np.array([0.1] * 10).sum()`
 * is exactly 1.0 where a left-to-right loop gives 0.9999999999999999, because
 * the pairwise order cancels error that a running total accumulates. A
 * differential test sees that on ordinary data, so the blocking is reproduced:
 * a plain loop under 8 elements, eight independent accumulators up to
 * PW_BLOCKSIZE, and above that a split into halves rounded to a multiple of 8.
 */
#define PYIB_PW_BLOCKSIZE 128

#define DEFINE_PAIRWISE_SUM(NAME, TYPE) \
static TYPE NAME(int32_t id, int64_t start, int64_t count) { \
    if (count < 8) { \
        TYPE total = 0.0; \
        for (int64_t i = 0; i < count; i++) { \
            total += (TYPE)array_get_at(id, start + i); \
        } \
        return total; \
    } \
    if (count <= PYIB_PW_BLOCKSIZE) { \
        TYPE r[8]; \
        for (int64_t lane = 0; lane < 8; lane++) { \
            r[lane] = (TYPE)array_get_at(id, start + lane); \
        } \
        int64_t i = 8; \
        for (; i < count - (count % 8); i += 8) { \
            for (int64_t lane = 0; lane < 8; lane++) { \
                r[lane] += (TYPE)array_get_at(id, start + i + lane); \
            } \
        } \
        TYPE total = ((r[0] + r[1]) + (r[2] + r[3])) + ((r[4] + r[5]) + (r[6] + r[7])); \
        for (; i < count; i++) { \
            total += (TYPE)array_get_at(id, start + i); \
        } \
        return total; \
    } \
    int64_t half = count / 2; \
    half -= half % 8; \
    return NAME(id, start, half) + NAME(id, start + half, count - half); \
}

DEFINE_PAIRWISE_SUM(pairwise_sum, double)
DEFINE_PAIRWISE_SUM(pairwise_sum_half, float)
#undef DEFINE_PAIRWISE_SUM

static double array_sum_at(int32_t id) {
    int64_t size = array_size_at(id);
    if (!dtype_float(array_dtypes[id])) {
        /* An integer sum is exact in any order, so it needs no blocking -- and
         * numpy's integer reduction is a plain loop for the same reason. */
        int64_t total = 0;
        for (int64_t i = 0; i < size; i++) {
            total = (int64_t)((uint64_t)total + (uint64_t)array_get_i64_at(id, i));
        }
        return (double)total;
    }
    if (array_dtypes[id] == PYIB_DTYPE_F16) return (double)(_Float16)pairwise_sum_half(id, 0, size);
    if (array_dtypes[id] == PYIB_DTYPE_F32) return (double)pairwise_sum_half(id, 0, size);
    return pairwise_sum(id, 0, size);
}

static double array_mean_at(int32_t id) {
    int64_t size = array_size_at(id);
    if (size == 0) {
        return NAN;
    }
    if (array_dtypes[id] == PYIB_DTYPE_F16) {
        float total = pairwise_sum_half(id, 0, size);
        return (double)(_Float16)(total / (float)size);
    }
    if (array_dtypes[id] == PYIB_DTYPE_F32) {
        float total = pairwise_sum_half(id, 0, size);
        return (double)(total / (float)size);
    }
    return array_sum_at(id) / (double)size;
}

static double array_extreme_at(int32_t id, bool want_max) {
    int64_t size = array_size_at(id);
    if (size == 0) {
        array_fail("zero-size array to reduction operation");
    }
    double best = array_get_at(id, 0);
    for (int64_t i = 1; i < size; i++) {
        double value = array_get_at(id, i);
        /* numpy propagates NaN through min/max rather than skipping it. */
        if (isnan(value) || isnan(best)) {
            return NAN;
        }
        if (want_max ? value > best : value < best) {
            best = value;
        }
    }
    return best;
}

/* Whether a size-1 array is truthy. Any other size is the `ValueError` numpy
 * raises, which the caller emits so the message can carry a source location. */
static bool array_is_truthy_at(int32_t id) {
    return array_get_at(id, 0) != 0.0;
}

/* `a.any()` and `a.all()` -- the two numpy's own truth-value error tells the
 * author to reach for, which is why they are here rather than left for a later
 * task: an error that recommends a method the compiler refuses is a worse
 * answer than the one it replaced.
 *
 * numpy's rules for the empty array are not symmetric, and they are not
 * arbitrary: `any` is a disjunction, so an empty one is False, and `all` is a
 * conjunction, so an empty one is True. */
static bool array_any_at(int32_t id) {
    int64_t size = array_size_at(id);
    for (int64_t i = 0; i < size; i++) {
        if (array_get_at(id, i) != 0.0) {
            return true;
        }
    }
    return false;
}

static bool array_all_at(int32_t id) {
    int64_t size = array_size_at(id);
    for (int64_t i = 0; i < size; i++) {
        if (array_get_at(id, i) == 0.0) {
            return false;
        }
    }
    return true;
}

/* `(3,)` / `(2, 3)`, for the broadcast message and for `.shape`. */
static void array_shape_text_at(int32_t id, char *out, size_t cap) {
    size_t used = 0;
    int n = snprintf(out, cap, "(");
    used += n > 0 ? (size_t)n : 0;
    for (int32_t axis = 0; axis < array_ndims[id]; axis++) {
        n = snprintf(out && used < cap ? out + used : NULL, used < cap ? cap - used : 0,
                     "%s%lld", axis ? ", " : "", (long long)array_shapes[id][axis]);
        used += n > 0 ? (size_t)n : 0;
    }
    snprintf(out && used < cap ? out + used : NULL, used < cap ? cap - used : 0, array_ndims[id] == 1 ? ",)" : ")");
}

/* --------------------------------------------------------------- printing */

/* Gather the elements into a contiguous buffer, then format.
 *
 * The gather is not avoidable: a view's elements are not adjacent -- `a[::2]`
 * strides by two and `.T` walks the buffer in columns -- and the formatter
 * takes one pass over the values to choose the shared notation and width, so it
 * would have to understand strides to work in place. Copying `n` doubles to
 * print them is the cheaper mistake.
 */
static size_t array_format_at(int32_t id, char *out, size_t cap) {
    int64_t size = array_size_at(id);
    int32_t dtype = array_dtypes[id];
    int64_t rows = array_shapes[id][0];
    int64_t columns = array_ndims[id] == 1 ? 0 : array_shapes[id][1];

    if (array_ndims[id] == 0) return (size_t)pyib_array_scalar_text(array_id_of(id), false, out, (int32_t)cap);
    if (!size) return (size_t)snprintf(out, cap, "[]");
    int32_t format_dtype = dtype == PYIB_DTYPE_I8 ? PYIB_DTYPE_I64 : dtype;
    void *values = array_alloc((size_t)(size == 0 ? 1 : size)
                               * (dtype == PYIB_DTYPE_BOOL ? 1 : 8));
    void *scratch = array_alloc(pyib_array_format_scratch((size_t)size) + 1);
    if (values == NULL || scratch == NULL) {
        array_fail("array: out of memory while printing");
    }
    for (int64_t i = 0; i < size; i++) {
        switch (dtype) {
        case PYIB_DTYPE_F64:
        case PYIB_DTYPE_F16:
        case PYIB_DTYPE_F32:
            ((double *)values)[i] = array_get_at(id, i);
            break;
        case PYIB_DTYPE_I64:
        case PYIB_DTYPE_I8:
            ((int64_t *)values)[i] = array_get_i64_at(id, i);
            break;
        default:
            ((uint8_t *)values)[i] = array_get_i64_at(id, i) != 0 ? 1 : 0;
            break;
        }
    }
    size_t needed = array_ndims[id] > 2 ? pyib_array_format_ndim(format_dtype, values, array_ndims[id], array_shapes[id], out, cap) :
                    pyib_array_format_shaped(format_dtype, values, rows, columns, scratch, out, cap);
    array_free(values);
    array_free(scratch);
    return needed;
}

/* ------------------------------------------------------- the value boundary */

/* Everything above works in row indices and `int64_t` extents, because that is
 * what the algorithms want. Everything below is what the *emitter* calls, and
 * it speaks the runtime's ABI: an id is a packed `{index, generation}` double
 * and so is every count, because that is what generated code has in hand at the
 * call site -- see the note at the top of pyib_rt.h. The conversion is one
 * `array_index` per id, which is also where a stale id is caught.
 */

static double array_value(int32_t id) { return array_id_of(id); }

double pyib_array_new(int32_t dtype, int32_t ndim, double rows, double columns) {
    return array_value(array_new_at(dtype, ndim, (int64_t)rows, (int64_t)columns));
}

double pyib_array_zeros(double count) {
    return array_value(array_zeros_at((int64_t)count));
}

double pyib_array_ones(double count) { return array_value(array_ones_at((int64_t)count)); }

double pyib_array_arange(double start, double stop, double step, int32_t dtype) {
    return array_value(array_arange_at(start, stop, step, dtype));
}

double pyib_array_linspace(double start, double stop, double count) {
    return array_value(array_linspace_at(start, stop, (int64_t)count));
}

double pyib_array_copy(double id) { return array_value(array_copy_at(array_index(id))); }

double pyib_array_slice(double id, double start, double stop, double step) {
    return array_value(
        array_slice_at(array_index(id), (int64_t)start, (int64_t)stop, (int64_t)step));
}

double pyib_array_row(double id, double row) {
    return array_value(array_row_at(array_index(id), (int64_t)row));
}

double pyib_array_reshape(double id, int32_t ndim, double rows, double columns) {
    return array_value(
        array_reshape_at(array_index(id), ndim, (int64_t)rows, (int64_t)columns));
}

double pyib_array_transpose(double id) {
    return array_value(array_transpose_at(array_index(id)));
}

double pyib_array_binop(double left, double right, int32_t op) {
    return array_value(array_binop_at(array_index(left), array_index(right), op));
}

/* The compiler proves the multiply's result is unobserved and no side effects
 * intervene. Runtime dtype/layout checks retain the eager path when precision
 * changes between operations (notably float16 with weak Python scalars). */
#if defined(__GNUC__) && !defined(__clang__)
__attribute__((optimize("fp-contract=off")))
#endif
double pyib_array_scale_add(double source, double scale, double addend) {
#if defined(__clang__)
#pragma clang fp contract(off)
#endif
    int32_t a = array_index(source), b = array_index(addend);
    int32_t rank = array_ndims[a];
    if (array_dtypes[a] == PYIB_DTYPE_F64 && array_dtypes[b] == PYIB_DTYPE_F64 &&
        array_ndims[b] == rank && !memcmp(array_shapes[a], array_shapes[b], (size_t)rank * sizeof(int64_t)) &&
        ((array_is_dense(a) && array_is_dense(b)) || rank == 1)) {
        int32_t result = array_new_shape_at(PYIB_DTYPE_F64, rank, array_shapes[a]);
        const double *x = (const double *)array_data[a] + array_offsets[a];
        const double *y = (const double *)array_data[b] + array_offsets[b];
        double *restrict out = array_data[result];
        int64_t size = array_size_at(result);
        int64_t astep = array_is_dense(a) ? 1 : array_strides[a][0];
        int64_t bstep = array_is_dense(b) ? 1 : array_strides[b][0];
        /* Separate rounding is part of NumPy's eager multiply/add semantics. */
        for (int64_t i = 0; i < size; i++) {
            double product = x[i * astep] * scale;
            out[i] = product + y[i * bstep];
        }
        array_scalars[result] = rank == 0;
        return array_id_of(result);
    }
    int32_t dtype = dtype_single(array_dtypes[a]) ? array_dtypes[a] : PYIB_DTYPE_F64;
    int32_t scalar = array_new_at(dtype, 0, 1, 0);
    array_set_at(scalar, 0, scale);
    int32_t product = array_binop_at(a, scalar, PYIB_OP_MUL);
    int32_t result = array_binop_at(product, b, PYIB_OP_ADD);
    pyib_array_release(array_id_of(product));
    pyib_array_release(array_id_of(scalar));
    return array_id_of(result);
}

double pyib_array_unary(double id, int32_t op) {
    return array_value(array_unary_at(array_index(id), op));
}

/* The one place an element leaves the array and becomes a pyib value, which is
 * also where pyib's number stops being able to hold it: a pyib number is a
 * double, exact only to 2^53, and an int64 array can hold more than that. numpy
 * hands back an `np.int64` and keeps every bit; extracting one here would round
 * it silently, so it is refused instead. Only the int64 dtype can be affected --
 * a float64 element *is* a double, and a bool is 0 or 1.
 *
 * Deliberately not in `array_get_at`: the reductions walk elements through that
 * one and their arithmetic is the caller's problem, the same way `sum()` over a
 * list is. This is the boundary, and the boundary is where the check belongs. */
double pyib_array_get(double id, double index) {
    int32_t at = array_index(id);
    int64_t offset = (int64_t)index;
    if (array_dtypes[at] == PYIB_DTYPE_I64) {
        int64_t exact = array_get_i64_at(at, offset);
        if (exact > 9007199254740992LL || exact < -9007199254740992LL) {
            array_fail("array: int64 element is too large for a pyib number (above 2^53)");
        }
        return (double)exact;
    }
    return array_get_at(at, offset);
}

void pyib_array_set(double id, double index, double value) {
    array_set_at(array_index(id), (int64_t)index, value);
}

double pyib_array_size(double id) { return (double)array_size_at(array_index(id)); }
int32_t pyib_array_ndim(double id) { return array_ndim_at(array_index(id)); }
int32_t pyib_array_dtype(double id) { return array_dtype_at(array_index(id)); }

double pyib_array_shape_at(double id, int32_t axis) {
    return (double)array_shape_at_at(array_index(id), axis);
}

double pyib_array_sum(double id) { return array_sum_at(array_index(id)); }
double pyib_array_mean(double id) { return array_mean_at(array_index(id)); }

double pyib_array_extreme(double id, bool want_max) {
    return array_extreme_at(array_index(id), want_max);
}

bool pyib_array_is_truthy(double id) { return array_is_truthy_at(array_index(id)); }
bool pyib_array_any(double id) { return array_any_at(array_index(id)); }
bool pyib_array_all(double id) { return array_all_at(array_index(id)); }

/* `.shape` as a string, for the broadcast message and for printing a tuple pyib
 * does not otherwise build. */
void pyib_array_shape_text(double id, char *out, int32_t cap) {
    array_shape_text_at(array_index(id), out, (size_t)cap);
}

/* The array's text, `snprintf`-style: writes at most `cap` bytes including the
 * NUL and returns the length the full text needs, so a caller sizes with one
 * call and fills with a second.
 *
 * Handed to `print.c` rather than printing here, because printing is not only
 * `print`: the same text has to reach `str(a)`, an f-string, and an array
 * nested in a list, and all of those go through the renderer there. */
int32_t pyib_array_text(double id, char *out, int32_t cap) {
    return (int32_t)array_format_at(array_index(id), out, (size_t)(cap < 0 ? 0 : cap));
}

int32_t pyib_array_repr_text(double packed, char *out, int32_t cap) {
    int32_t id = array_index(packed);
    int64_t size = array_size_at(id);
    int32_t dtype = array_dtypes[id];
    int32_t format_dtype = dtype == PYIB_DTYPE_I8 ? PYIB_DTYPE_I64 : dtype;
    void *values = array_alloc((size_t)(size == 0 ? 1 : size) * (dtype == PYIB_DTYPE_BOOL ? 1 : 8));
    if (values == NULL) array_fail("array: out of memory while printing");
    for (int64_t i = 0; i < size; i++) {
        if (dtype_float(dtype)) ((double *)values)[i] = array_get_at(id, i);
        else if (dtype == PYIB_DTYPE_BOOL) ((uint8_t *)values)[i] = array_get_i64_at(id, i) != 0;
        else ((int64_t *)values)[i] = array_get_i64_at(id, i);
    }
    const char *name = dtype == PYIB_DTYPE_F64 ? "float64" : dtype == PYIB_DTYPE_F32 ? "float32"
                     : dtype == PYIB_DTYPE_F16 ? "float16" : dtype == PYIB_DTYPE_I64 ? "int64"
                     : dtype == PYIB_DTYPE_I8 ? "int8" : "bool";
    bool implied = dtype == PYIB_DTYPE_F64 || dtype == PYIB_DTYPE_I64 || dtype == PYIB_DTYPE_BOOL;
    size_t needed = pyib_array_format_repr(format_dtype, values, array_ndims[id], array_shapes[id],
                                           name, implied, out, (size_t)(cap < 0 ? 0 : cap));
    array_free(values);
    return (int32_t)needed;
}

/* Shared cast/0-D boundaries also serve constructors and ndarray methods. */
double pyib_array_cast(double packed, int32_t dtype) {
    int32_t id = array_index(packed);
    int32_t result = array_new_shape_at(dtype, array_ndims[id], array_shapes[id]);
    /* `np.array(x)` of a contiguous array of the same dtype is a byte copy:
     * every element is already in flat order and needs no conversion. Bool is
     * excluded because the element path normalizes any nonzero byte -- one a
     * C extension wrote, say -- to 1, and a byte copy would not. */
    if (dtype == array_dtypes[id] && dtype != PYIB_DTYPE_BOOL && array_is_contiguous(id)) {
        size_t item = array_item_size(dtype);
        int64_t count = array_size_at(id);
        if (count) memcpy(array_data[result], (const char *)array_data[id] + (size_t)array_offsets[id] * item,
                          (size_t)count * item);
        return array_id_of(result);
    }
    /* Dense float64 <-> float32: one conversion per element, no index math. */
    if (array_is_contiguous(id) && ((dtype == PYIB_DTYPE_F32 && array_dtypes[id] == PYIB_DTYPE_F64) ||
                                    (dtype == PYIB_DTYPE_F64 && array_dtypes[id] == PYIB_DTYPE_F32))) {
        int64_t count = array_size_at(id);
        if (dtype == PYIB_DTYPE_F32) {
            const double *source = (const double *)array_data[id] + array_offsets[id];
            float *target = array_data[result];
            for (int64_t i = 0; i < count; i++) target[i] = (float)source[i];
        } else {
            const float *source = (const float *)array_data[id] + array_offsets[id];
            double *target = array_data[result];
            for (int64_t i = 0; i < count; i++) target[i] = (double)source[i];
        }
        return array_id_of(result);
    }
    for (int64_t i = 0; i < array_size_at(id); i++) {
        if (dtype_float(array_dtypes[id])) array_set_at(result, i, array_get_at(id, i));
        else array_set_i64_at(result, i, array_get_i64_at(id, i));
    }
    return array_id_of(result);
}

/* ------------------------------------------------------------- np.load */

/* The value after `'key':` in a .npy header dict, or NULL. The header is a
 * Python dict literal NumPy writes itself, so keys are quoted with either
 * quote and separated from their value by optional spaces and one colon. */
static const char *npy_header_value(const char *header, const char *key) {
    char quoted[2][32];
    snprintf(quoted[0], sizeof quoted[0], "'%s'", key);
    snprintf(quoted[1], sizeof quoted[1], "\"%s\"", key);
    for (int i = 0; i < 2; i++) {
        const char *at = strstr(header, quoted[i]);
        if (!at) continue;
        at += strlen(quoted[i]);
        while (*at == ' ') at++;
        if (*at != ':') return NULL;
        at++;
        while (*at == ' ') at++;
        return at;
    }
    return NULL;
}

static bool npy_little_endian_host(void) {
    const uint16_t probe = 1;
    return *(const uint8_t *)&probe == 1;
}

/* The pyib dtype a .npy `descr` names. Well-formed descriptors pyib has no
 * storage for are refused by name -- NumPy would load them -- while text that
 * is not a descriptor at all is a format error (-1). */
static int32_t npy_dtype(const char *descr) {
    char text[16];
    char quote = *descr;
    if (quote == '[') array_fail("pyib: np.load of a structured dtype is not supported");
    if (quote != '\'' && quote != '"') return -1;
    size_t length = 0;
    for (const char *at = descr + 1; *at != quote; at++) {
        if (!*at || length + 1 >= sizeof text) return -1;
        text[length++] = *at;
    }
    text[length] = 0;
    if (length < 3) return -1;
    char order = text[0];
    const char *kind = text + 1;
    if (order != '<' && order != '>' && order != '|' && order != '=') return -1;
    int32_t dtype = !strcmp(kind, "f8") ? PYIB_DTYPE_F64
        : !strcmp(kind, "f2") ? PYIB_DTYPE_F16
        : !strcmp(kind, "f4") ? PYIB_DTYPE_F32
        : !strcmp(kind, "i8") ? PYIB_DTYPE_I64
        : !strcmp(kind, "i1") ? PYIB_DTYPE_I8
        : !strcmp(kind, "b1") ? PYIB_DTYPE_BOOL : -2;
    if (dtype == -2) {
        char message[96];
        snprintf(message, sizeof message, "pyib: np.load of dtype '%s' is not supported", text);
        array_fail(message);
    }
    bool little = order == '<' || (order == '=' && npy_little_endian_host());
    if (array_item_size(dtype) > 1 && order != '|' && little != npy_little_endian_host())
        array_fail("pyib: np.load of byte-swapped (non-native endian) data is not supported");
    return dtype;
}

/* `np.load(path)` of one .npy file, format versions 1.0 through 3.0. The path
 * is a C string so this file stays free of the string table; the bridge's
 * `pyib_numpy_load` resolves a str or Path payload to it.
 *
 * `*status` is 0 on success, 1 when the file cannot be opened or read (the
 * caller raises OSError) and 2 when it is not a well-formed .npy file (the
 * caller raises ValueError, which is also what NumPy raises for a pickle when
 * allow_pickle is off). Valid files pyib cannot represent -- .npz archives,
 * structured, object and unsupported dtypes, byte-swapped data -- trap with a
 * message naming the feature rather than loading something else.
 *
 * The data is read straight into the array's buffer: no per-element parsing.
 * A Fortran-ordered file is read as its C-ordered transpose and returned as
 * the transposed view, which has exactly the shape and strides NumPy gives. */
/* The buffer behind a freshly created array (offset zero, C order), for a
 * loader outside this file that fills it directly. */
void *pyib_array_buffer(double packed) { return array_data[array_index(packed)]; }

double pyib_array_load_npy(const char *path, int32_t *status) {
    *status = 0;
    FILE *file = fopen(path, "rb");
    if (!file) { *status = 1; return 0; }
    unsigned char prefix[12];
    size_t got = fread(prefix, 1, sizeof prefix, file);
    if (got >= 4 && !memcmp(prefix, "PK\x03\x04", 4)) {
        fclose(file);
        array_fail("pyib: np.load of an .npz archive is not supported");
    }
    if (got < 10 || memcmp(prefix, "\x93NUMPY", 6)) {
        int failed = ferror(file);
        fclose(file);
        *status = failed ? 1 : 2;
        return 0;
    }
    uint8_t major = prefix[6];
    size_t header_length, header_start;
    if (major == 1) {
        header_length = (size_t)prefix[8] | ((size_t)prefix[9] << 8);
        header_start = 10;
    } else if (major == 2 || major == 3) {
        if (got < 12) { fclose(file); *status = 2; return 0; }
        header_length = (size_t)prefix[8] | ((size_t)prefix[9] << 8) |
                        ((size_t)prefix[10] << 16) | ((size_t)prefix[11] << 24);
        header_start = 12;
    } else {
        fclose(file);
        *status = 2;
        return 0;
    }
    /* NumPy itself refuses headers past this size without allow_pickle-like
     * opt-in, so a larger one is not a file it wrote. */
    if (header_length == 0 || header_length > 1u << 20) { fclose(file); *status = 2; return 0; }
    char *header = array_alloc(header_length + 1);
    if (!header) { fclose(file); array_fail("array: out of memory"); }
    size_t already = got - header_start;
    if (already > header_length) already = header_length;
    memcpy(header, prefix + header_start, already);
    if (fseek(file, (long)(header_start + already), SEEK_SET) != 0 ||
        fread(header + already, 1, header_length - already, file) != header_length - already) {
        int failed = ferror(file);
        array_free(header);
        fclose(file);
        *status = failed ? 1 : 2;
        return 0;
    }
    header[header_length] = 0;

    const char *descr = npy_header_value(header, "descr");
    const char *order = npy_header_value(header, "fortran_order");
    const char *shape_text = npy_header_value(header, "shape");
    int32_t dtype = descr ? npy_dtype(descr) : -1;
    bool fortran = order && !strncmp(order, "True", 4);
    bool valid = dtype >= 0 && order && (fortran || !strncmp(order, "False", 5)) &&
                 shape_text && *shape_text == '(';
    int64_t shape[PYIB_ARRAY_MAX_NDIM] = {0};
    int32_t ndim = 0;
    if (valid) {
        const char *at = shape_text + 1;
        for (;;) {
            while (*at == ' ') at++;
            if (*at == ')') break;
            if (*at < '0' || *at > '9' || ndim == PYIB_ARRAY_MAX_NDIM) { valid = false; break; }
            char *end;
            long long dim = strtoll(at, &end, 10);
            shape[ndim++] = dim;
            at = end;
            while (*at == ' ') at++;
            if (*at == ',') at++;
            else if (*at != ')') { valid = false; break; }
        }
    }
    array_free(header);
    if (!valid) { fclose(file); *status = 2; return 0; }

    int64_t stored[PYIB_ARRAY_MAX_NDIM] = {0};
    for (int32_t axis = 0; axis < ndim; axis++) stored[axis] = fortran ? shape[ndim - 1 - axis] : shape[axis];
    int32_t result = array_new_shape_at(dtype, ndim, stored);
    size_t item = array_item_size(dtype);
    size_t bytes = (size_t)array_size_at(result) * item;
    if (bytes && fread(array_data[result], 1, bytes, file) != bytes) {
        int failed = ferror(file);
        fclose(file);
        pyib_array_release(array_id_of(result));
        *status = failed ? 1 : 2;
        return 0;
    }
    fclose(file);
    /* pyib's bool storage is 0/1; any nonzero byte is True, as NumPy reads it. */
    if (dtype == PYIB_DTYPE_BOOL) {
        uint8_t *flags = array_data[result];
        for (size_t i = 0; i < bytes; i++) flags[i] = flags[i] != 0;
    }
    if (fortran && ndim > 1) return array_id_of(array_transpose_at(result));
    return array_id_of(result);
}

double pyib_array_unary_into(double id, int32_t op, double out, double where) {
    return array_id_of(ufunc_into_at(array_index(id), -1, op, out < 0 ? -1 : array_index(out),
                                    where < 0 ? -1 : array_index(where)));
}

bool pyib_array_is_scalar(double id) { return array_scalars[array_index(id)]; }

double pyib_array_scalar_value(double id) {
    if (array_ndims[array_index(id)] != 0) array_fail("numpy: only 0-D arrays can convert to a Python scalar");
    return pyib_array_get(id, 0);
}

/* NumPy scalar str uses shortest round-trip digits, unlike array precision=8.
 * Half and float32 values round-trip to their own type, not to their double
 * widening. `narrow` is 0 for float64, 1 for half, 2 for float32. */
static void scalar_float_text(double value, int narrow, char text[128]) {
    if (isnan(value)) { strcpy(text, "nan"); return; }
    if (isinf(value)) { strcpy(text, value < 0 ? "-inf" : "inf"); return; }
    if (value == 0) { strcpy(text, signbit(value) ? "-0.0" : "0.0"); return; }
    double magnitude = fabs(value);
    if (!narrow) {
        char digits[18];
        int32_t decpt;
        int32_t count = pyib_shortest_float_digits(value, digits, &decpt);
        digits[count] = 0;
        char *cursor = text;
        if (signbit(value)) *cursor++ = '-';
        if (decpt <= -4 || decpt > 16) {
            *cursor++ = digits[0];
            if (count > 1) { *cursor++ = '.'; memcpy(cursor, digits + 1, (size_t)count - 1); cursor += count - 1; }
            snprintf(cursor, (size_t)(128 - (cursor - text)), "e%+03d", decpt - 1);
        } else if (decpt <= 0) {
            *cursor++ = '0'; *cursor++ = '.';
            for (int32_t i = 0; i < -decpt; i++) *cursor++ = '0';
            memcpy(cursor, digits, (size_t)count); cursor[count] = 0;
        } else {
            for (int32_t i = 0; i < decpt; i++) *cursor++ = i < count ? digits[i] : '0';
            *cursor++ = '.';
            if (decpt >= count) *cursor++ = '0';
            else { memcpy(cursor, digits + decpt, (size_t)(count - decpt)); cursor += count - decpt; }
            *cursor = 0;
        }
        return;
    }
    char candidate[64];
    int digits;
    /* Search 1..5 significant digits for a half (as before) and 1..9 for a
     * float32, which always round-trips by nine. */
    int most = narrow == 1 ? 6 : 10;
    for (digits = 1; digits < most; digits++) {
        pyib_array_format_narrow(candidate, sizeof candidate, magnitude, digits - 1, true, narrow);
        if (narrow == 1 ? (_Float16)strtod(candidate, NULL) == (_Float16)magnitude
                        : strtof(candidate, NULL) == (float)magnitude) break;
    }
    pyib_array_format_narrow(candidate, sizeof candidate, magnitude, digits - 1, true, narrow);
    int exponent = atoi(strchr(candidate, 'e') + 1);
    /* Positional between 1e-4 and 10**finfo.precision: 1e3 / 1e6. */
    if (exponent < -4 || exponent >= (narrow == 1 ? 3 : 6)) {
        *strchr(candidate, 'e') = 0;
        snprintf(text, 128, "%s%se%+03d", signbit(value) ? "-" : "", candidate, exponent);
    } else {
        int precision = digits - 1 - exponent;
        /* Preserve a short decimal chosen inside an asymmetric interval. */
        double chosen = strtod(candidate, NULL);
        if (signbit(value)) chosen = -chosen;
        snprintf(text, 128, "%.*f", precision > 0 ? precision : 0, chosen);
        if (!strchr(text, '.')) strcat(text, ".0");
    }

}

int32_t pyib_array_scalar_text(double packed, bool repr, char *out, int32_t cap) {
    int32_t id = array_index(packed);
    int32_t dtype = array_dtypes[id];
    char scalar[128];
    if (dtype_float(dtype)) scalar_float_text(array_get_at(id, 0),
        dtype == PYIB_DTYPE_F16 ? 1 : dtype == PYIB_DTYPE_F32 ? 2 : 0, scalar);
    else if (dtype == PYIB_DTYPE_BOOL) strcpy(scalar, array_get_at(id, 0) ? "True" : "False");
    else snprintf(scalar, sizeof scalar, "%lld", (long long)array_get_i64_at(id, 0));
    if (!repr) return snprintf(out, (size_t)cap, "%s", scalar);
    const char *name = dtype == PYIB_DTYPE_F64 ? "float64" : dtype == PYIB_DTYPE_F16 ? "float16" :
                       dtype == PYIB_DTYPE_F32 ? "float32" :
                       dtype == PYIB_DTYPE_I64 ? "int64" : dtype == PYIB_DTYPE_I8 ? "int8" : "bool";
    if (array_scalars[id]) {
        if (dtype == PYIB_DTYPE_BOOL) return snprintf(out, (size_t)cap, "np.%s_", scalar);
        return snprintf(out, (size_t)cap, "np.%s(%s)", name, scalar);
    }
    /* 0-D ndarray repr uses the ordinary array precision and trailing dot. */
    char cell[128];
    unsigned char scratch[256];
    double real = array_get_at(id, 0);
    int64_t integral = dtype_float(dtype) ? 0 : array_get_i64_at(id, 0);
    uint8_t boolean = real != 0;
    const void *value = dtype_float(dtype) ? (const void *)&real : dtype == PYIB_DTYPE_BOOL ?
                        (const void *)&boolean : (const void *)&integral;
    int32_t fmt = dtype == PYIB_DTYPE_I8 ? PYIB_DTYPE_I64 : dtype;
    pyib_array_format_shaped(fmt, value, 1, 0, scratch, cell, sizeof cell);
    size_t length = strlen(cell);
    if (length >= 2) cell[length - 1] = 0;
    return snprintf(out, (size_t)cap, "array(%s%s%s)", cell + 1,
                    dtype_single(dtype) || dtype == PYIB_DTYPE_I8 ? ", dtype=" : "",
                    dtype_single(dtype) || dtype == PYIB_DTYPE_I8 ? name : "");
}

double pyib_array_scalar_copy(double packed) {
    int32_t id = array_index(packed);
    if (array_ndims[id] != 0) array_fail("numpy: empty-tuple indexing here requires a 0-D value");
    int32_t result = array_copy_at(id);
    array_scalars[result] = true;
    return array_id_of(result);
}

double pyib_array_item_value(double id) {
    if (array_size_at(array_index(id)) != 1) array_fail("numpy: item() requires an array of size one");
    return pyib_array_get(id, 0);
}

double pyib_array_new_shape(int32_t dtype, int32_t ndim, const int64_t *shape) {
    return array_id_of(array_new_shape_at(dtype, ndim, shape));
}
double pyib_array_reshape_shape(double id, int32_t ndim, const int64_t *shape) {
    return array_id_of(array_reshape_shape_at(array_index(id), ndim, shape));
}
double pyib_array_index_tuple(double packed, int32_t count, const int64_t *indices) {
    int32_t id = array_index(packed);
    int32_t rank = array_ndims[id];
    if (count > rank) array_fail("array: too many indices");
    int32_t view = array_new_view(id, rank - count);
    int64_t offset = array_offsets[id];
    for (int32_t axis = 0; axis < count; axis++) {
        int64_t index = indices[axis];
        if (index < 0) index += array_shapes[id][axis];
        if (index < 0 || index >= array_shapes[id][axis]) array_fail("array: index out of bounds");
        offset += index * array_strides[id][axis];
    }
    array_offsets[view] = offset;
    for (int32_t axis = count; axis < rank; axis++) {
        array_shapes[view][axis - count] = array_shapes[id][axis];
        array_strides[view][axis - count] = array_strides[id][axis];
    }
    return array_id_of(view);
}

/* `a[i, j:k, ::s]`: NumPy basic indexing with integers and slices, as a view.
 *
 * `count` axes are indexed from the front; the rest are kept whole. An integer
 * (`slice[axis]` false, the index in `start[axis]`) selects one position and
 * drops the axis. A slice keeps it, with `omitted[axis]` bits 1/2/4 marking an
 * absent start/stop/step, clamped the way Python clamps a slice of a
 * sequence. A negative step is refused, as the one-axis slice refuses it. */
double pyib_array_basic_index(double packed, int32_t count, const uint8_t *kind, const int64_t *start,
                              const int64_t *stop, const int64_t *step, const uint8_t *omitted) {
    int32_t id = array_index(packed);
    int32_t rank = array_ndims[id];
    int32_t consumed = 0;
    for (int32_t part = 0; part < count; part++) consumed += kind[part] != PYIB_INDEX_NEWAXIS;
    if (consumed > rank) array_fail("array: too many indices");
    int64_t offset = array_offsets[id];
    int64_t shape[PYIB_ARRAY_MAX_NDIM], strides[PYIB_ARRAY_MAX_NDIM];
    int32_t kept = 0, axis = 0;
    for (int32_t part = 0; part < count; part++) {
        if (kind[part] == PYIB_INDEX_NEWAXIS) {
            if (kept >= PYIB_ARRAY_MAX_NDIM) array_fail("numpy: rank exceeds 64 dimensions");
            shape[kept] = 1;
            strides[kept] = 0;
            kept++;
            continue;
        }
        int64_t length = array_shapes[id][axis], stride = array_strides[id][axis];
        axis++;
        if (kind[part] == PYIB_INDEX_INTEGER) {
            int64_t index = start[part];
            if (index < 0) index += length;
            if (index < 0 || index >= length) array_fail("array: index out of bounds");
            offset += index * stride;
            continue;
        }
        int64_t by = omitted[part] & 4 ? 1 : step[part];
        if (by == 0) array_fail("slice step cannot be zero");
        if (by < 0) array_fail("array: a negative slice step is not supported");
        int64_t lo = omitted[part] & 1 ? 0 : start[part];
        int64_t hi = omitted[part] & 2 ? length : stop[part];
        if (lo < 0) { lo += length; if (lo < 0) lo = 0; } else if (lo > length) lo = length;
        if (hi < 0) { hi += length; if (hi < 0) hi = 0; } else if (hi > length) hi = length;
        if (kept >= PYIB_ARRAY_MAX_NDIM) array_fail("numpy: rank exceeds 64 dimensions");
        shape[kept] = hi > lo ? (hi - lo + by - 1) / by : 0;
        strides[kept] = stride * by;
        offset += lo * stride;
        kept++;
    }
    for (; axis < rank; axis++) {
        if (kept >= PYIB_ARRAY_MAX_NDIM) array_fail("numpy: rank exceeds 64 dimensions");
        shape[kept] = array_shapes[id][axis];
        strides[kept] = array_strides[id][axis];
        kept++;
    }
    int32_t view = array_new_view(id, kept);
    memcpy(array_shapes[view], shape, (size_t)kept * sizeof shape[0]);
    memcpy(array_strides[view], strides, (size_t)kept * sizeof strides[0]);
    array_offsets[view] = offset;
    return array_id_of(view);
}

double pyib_array_scalar_element(double packed, double index) {
    int32_t id = array_index(packed);
    int32_t result = array_new_at(array_dtypes[id], 0, 1, 0);
    if (dtype_float(array_dtypes[id])) array_set_at(result, 0, array_get_at(id, (int64_t)index));
    else array_set_i64_at(result, 0, array_get_i64_at(id, (int64_t)index));
    array_scalars[result] = true;
    return array_id_of(result);
}

/* `float(a[i])` without building the NumPy scalar `a[i]` would be. The index
 * is already wrapped and bounds-checked. The unfused path converts a 2-D
 * array's row through `pyib_array_scalar_value`, which refuses it, so this
 * refuses it with the same message; the element itself goes through
 * `pyib_array_get`, which is what the scalar's conversion would have used. */
double pyib_array_element_number(double packed, double index) {
    if (array_ndims[array_index(packed)] != 1)
        array_fail("numpy: only 0-D arrays can convert to a Python scalar");
    return pyib_array_get(packed, index);
}

double pyib_array_binary_into(double left, double right, int32_t op, double out, double mask) {
    return array_id_of(ufunc_into_at(array_index(left), array_index(right), op,
        out < 0 ? -1 : array_index(out), mask < 0 ? -1 : array_index(mask)));
}

/* An axis plan maps each output cell to a group of logical input indices.
 * Dtype-specific accumulation uses this same mapping for module and methods. */
typedef struct {
    int32_t id, rank, reduced_count, dtype;
    bool reduced[PYIB_ARRAY_MAX_NDIM];
    int32_t axes[PYIB_ARRAY_MAX_NDIM];
    int64_t flat_strides[PYIB_ARRAY_MAX_NDIM], group_size;
} ReductionPlan;
static int64_t reduction_index(const ReductionPlan *p, int64_t base, int64_t ordinal) {
    for (int32_t i = p->reduced_count - 1; i >= 0; i--) {
        int32_t axis = p->axes[i];
        int64_t extent = array_shapes[p->id][axis];
        base += (ordinal % extent) * p->flat_strides[axis];
        ordinal /= extent;
    }
    return base;
}
static double reduction_value(const ReductionPlan *p, int64_t index) {
    double value = array_get_at(p->id, index);
    return p->dtype == PYIB_DTYPE_F16 ? (double)(_Float16)value
         : p->dtype == PYIB_DTYPE_F32 ? (double)(float)value : value;
}
static double reduction_read(const ReductionPlan *p, int64_t base, int64_t ordinal) {
    return reduction_value(p, reduction_index(p, base, ordinal));
}
static double reduction_dense_read(const double *p, int64_t base, int64_t ordinal) {
    return p[base + ordinal];
}
static float reduction_dense_read_f32(const float *p, int64_t base, int64_t ordinal) {
    return p[base + ordinal];
}
#define REDUCE_PAIRWISE(NAME, TYPE, CONTEXT, READ) \
static TYPE NAME(const CONTEXT *p, int64_t base, int64_t start, int64_t count) { \
    if (count < 8) { \
        TYPE total = 0; \
        for (int64_t i = 0; i < count; i++) total += (TYPE)READ(p, base, start + i); \
        return total; \
    } \
    if (count <= PYIB_PW_BLOCKSIZE) { \
        TYPE lanes[8]; \
        for (int i = 0; i < 8; i++) lanes[i] = (TYPE)READ(p, base, start + i); \
        int64_t i = 8; \
        for (; i < count - count % 8; i += 8) \
            for (int lane = 0; lane < 8; lane++) lanes[lane] += (TYPE)READ(p, base, start + i + lane); \
        TYPE total = ((lanes[0] + lanes[1]) + (lanes[2] + lanes[3])) + ((lanes[4] + lanes[5]) + (lanes[6] + lanes[7])); \
        for (; i < count; i++) total += (TYPE)READ(p, base, start + i); \
        return total; \
    } \
    int64_t half = (count / 2) & ~INT64_C(7); \
    return NAME(p, base, start, half) + NAME(p, base, start + half, count - half); \
}
REDUCE_PAIRWISE(reduce_sum_f64, double, ReductionPlan, reduction_read)
REDUCE_PAIRWISE(reduce_sum_f16, float, ReductionPlan, reduction_read)
REDUCE_PAIRWISE(reduce_dense_f64, double, double, reduction_dense_read)
REDUCE_PAIRWISE(reduce_dense_f32, float, float, reduction_dense_read_f32)
#undef REDUCE_PAIRWISE

double pyib_array_reduce(double packed, int32_t op, int32_t axis_count, const int64_t *axes,
                         bool keepdims, int32_t dtype, double destination) {
    if (op < 0 || op > 6) array_fail("numpy: unknown reduction operation");
    bool mean = op == 1 || op == 6;
    ReductionPlan p = {.id = array_index(packed), .dtype = dtype, .group_size = 1};
    p.rank = array_ndims[p.id];
    if (axis_count < 0) {
        for (int32_t axis = 0; axis < p.rank; axis++) p.reduced[axis] = true;
    } else {
        for (int32_t i = 0; i < axis_count; i++) {
            int64_t axis = axes[i];
            if (axis < 0) axis += p.rank;
            if (axis < 0 || axis >= p.rank) array_fail("numpy: axis is out of bounds");
            if (p.reduced[axis]) array_fail("numpy: duplicate reduction axis");
            p.reduced[axis] = true;
        }
    }
    int64_t stride = 1;
    for (int32_t axis = p.rank - 1; axis >= 0; axis--) {
        p.flat_strides[axis] = stride;
        stride *= array_shapes[p.id][axis];
    }
    int64_t output_shape[PYIB_ARRAY_MAX_NDIM] = {0};
    int32_t output_rank = 0;
    for (int32_t axis = 0; axis < p.rank; axis++) {
        if (p.reduced[axis]) {
            p.axes[p.reduced_count++] = axis;
            p.group_size *= array_shapes[p.id][axis];
            if (keepdims) output_shape[output_rank++] = 1;
        } else output_shape[output_rank++] = array_shapes[p.id][axis];
    }
    /* Reduced axes follow memory order, including transposed views. */
    {
        for (int32_t i = 0; i < p.reduced_count; i++) for (int32_t j = i + 1; j < p.reduced_count; j++) {
            if (llabs(array_strides[p.id][p.axes[i]]) < llabs(array_strides[p.id][p.axes[j]])) {
                int32_t swap = p.axes[i]; p.axes[i] = p.axes[j]; p.axes[j] = swap;
            }
        }
    }
    int32_t out = destination < 0 ? -1 : array_index(destination);
    if (out >= 0 && (array_scalars[out] || array_ndims[out] != output_rank ||
        memcmp(array_shapes[out], output_shape, (size_t)output_rank * sizeof(int64_t))))
        array_fail("numpy: reduction out shape must match the result");
    int32_t result = array_new_shape_at(out < 0 ? dtype : array_dtypes[out], output_rank, output_shape);
    int64_t output_size = array_size_at(result);
    if (!p.group_size && output_size && (op == 2 || op == 3)) array_fail("zero-size array to reduction operation");
    if (!p.group_size && output_size && mean) array_fail("numpy: floating-point warnings from an empty mean are not supported");
    /* NumPy reduces contiguous inner chunks, accumulating their results in
     * the output dtype between outer iterations. Half sum therefore rounds
     * each chunk, while the default half mean keeps a float32 accumulator. */
    int64_t inner = 1;
    bool pairwise = false;
    for (int32_t i = p.reduced_count - 1; i >= 0; i--) {
        int32_t axis = p.axes[i];
        if (array_shapes[p.id][axis] == 1) continue;
        if (array_strides[p.id][axis] != inner) break;
        pairwise = true;
        inner *= array_shapes[p.id][axis];
    }
    for (int64_t cell = 0; cell < output_size; cell++) {
        int64_t ordinal = cell, base = 0;
        for (int32_t axis = p.rank - 1; axis >= 0; axis--) if (!p.reduced[axis]) {
            int64_t extent = array_shapes[p.id][axis];
            base += (ordinal % extent) * p.flat_strides[axis];
            ordinal /= extent;
        }
        if (op == 4 || op == 5) {
            bool total = op == 5;
            for (int64_t i = 0; i < p.group_size; i++) {
                bool value = array_get_at(p.id, reduction_index(&p, base, i)) != 0;
                total = op == 5 ? total && value : total || value;
            }
            array_set_at(result, cell, total);
        } else if ((op == 0 || mean) && dtype_float(dtype)) {
            double total = 0;
            /* A reduction that casts its input (`np.sum(x, dtype=np.float32)`
             * on float64) runs through NumPy's 8192-element iterator buffers:
             * each buffer is summed pairwise and added to the running total.
             * Without a cast the whole contiguous run is one pairwise sum. */
            int64_t piece = array_dtypes[p.id] != dtype && inner > 8192 ? 8192 : inner;
            int64_t run_length = inner;
            for (int64_t run = 0; run < p.group_size; run += run_length)
            for (int64_t start = run; start < run + run_length; start += piece) {
                /* This piece's length; the body below reads it as `inner`. */
                int64_t inner = run + run_length - start < piece ? run + run_length - start : piece;
                double part;
                if (pairwise && dtype == PYIB_DTYPE_F64 && array_dtypes[p.id] == PYIB_DTYPE_F64) {
                    int64_t offset = array_element_offset(p.id, reduction_index(&p, base, start));
                    part = reduce_dense_f64((const double *)array_data[p.id] + offset, 0, 0, inner);
                } else if (pairwise && dtype == PYIB_DTYPE_F32 && array_dtypes[p.id] == PYIB_DTYPE_F32) {
                    int64_t offset = array_element_offset(p.id, reduction_index(&p, base, start));
                    part = reduce_dense_f32((const float *)array_data[p.id] + offset, 0, 0, inner);
                } else if (pairwise) part = dtype_single(dtype)
                    ? reduce_sum_f16(&p, base, start, inner) : reduce_sum_f64(&p, base, start, inner);
                else part = reduction_value(&p, reduction_index(&p, base, start));
                if (dtype == PYIB_DTYPE_F16) {
                    float next = (float)total + (float)part;
                    total = op == 0 || op == 6 ? (double)(_Float16)next : (double)next;
                } else if (dtype == PYIB_DTYPE_F32) {
                    total = (double)((float)total + (float)part);
                } else total += part;
            }
            if (mean) {
                int32_t divided_dtype = array_dtypes[result];
                if (out >= 0) {
                    array_set_at(result, cell, total);
                    total = array_get_at(result, cell);
                }
                total = dtype_single(divided_dtype) ? (float)((float)total / (float)p.group_size) : total / (double)p.group_size;
            }
            array_set_at(result, cell, total);
        } else if (op == 0 || mean) {
            int64_t total = 0;
            for (int64_t i = 0; i < p.group_size; i++) {
                int64_t value = dtype == PYIB_DTYPE_BOOL
                    ? array_get_at(p.id, reduction_index(&p, base, i)) != 0
                    : array_get_i64_at(p.id, reduction_index(&p, base, i));
                if (dtype == PYIB_DTYPE_BOOL) total = total || value;
                else total = (int64_t)((uint64_t)total + (uint64_t)value);
            }
            if (mean) {
                array_set_i64_at(result, cell, total);
                array_set_at(result, cell, array_get_at(result, cell) / (double)p.group_size);
            } else array_set_i64_at(result, cell, total);
        } else if (!dtype_float(dtype)) {
            int64_t best = array_get_i64_at(p.id, reduction_index(&p, base, 0));
            for (int64_t i = 1; i < p.group_size; i++) {
                int64_t value = array_get_i64_at(p.id, reduction_index(&p, base, i));
                if (op == 3 ? value >= best : value <= best) best = value;
            }
            array_set_i64_at(result, cell, best);
        } else if (pairwise && dtype == PYIB_DTYPE_F32 && array_dtypes[p.id] == PYIB_DTYPE_F32) {
            /* The float32 twin of the scan below: same order, same rule. */
            const float *data = (const float *)array_data[p.id];
            float best = 0;
            for (int64_t start = 0; start < p.group_size; start += inner) {
                const float *chunk = data + array_element_offset(p.id, reduction_index(&p, base, start));
                int64_t i = 0;
                if (start == 0) best = chunk[i++];
                for (; i < inner; i++) {
                    float value = chunk[i];
                    if (isnan(value) || (op == 3 ? value >= best : value <= best)) best = value;
                }
            }
            array_set_at(result, cell, best);
        } else if (pairwise && dtype == PYIB_DTYPE_F64 && array_dtypes[p.id] == PYIB_DTYPE_F64) {
            /* The same visit order as the general loop below -- contiguous
             * chunks of `inner` elements, as the pairwise sum reads them --
             * and the same comparison, so ties, signed zeros and the first
             * NaN resolve identically. Only the per-element index arithmetic
             * is gone. */
            const double *data = (const double *)array_data[p.id];
            double best = 0;
            for (int64_t start = 0; start < p.group_size; start += inner) {
                const double *chunk = data + array_element_offset(p.id, reduction_index(&p, base, start));
                int64_t i = 0;
                if (start == 0) best = chunk[i++];
                for (; i < inner; i++) {
                    double value = chunk[i];
                    if (isnan(value) || (op == 3 ? value >= best : value <= best)) best = value;
                }
            }
            array_set_at(result, cell, best);
        } else {
            double best = array_get_at(p.id, reduction_index(&p, base, 0));
            for (int64_t i = 1; i < p.group_size; i++) {
                double value = array_get_at(p.id, reduction_index(&p, base, i));
                if (isnan(value) || (op == 3 ? value >= best : value <= best)) best = value;
            }
            array_set_at(result, cell, best);
        }
    }
    if (out < 0) { array_scalars[result] = output_rank == 0; return array_id_of(result); }
    for (int64_t i = 0; i < output_size; i++) {
        if (dtype_float(array_dtypes[result])) array_set_at(out, i, array_get_at(result, i));
        else array_set_i64_at(out, i, array_get_i64_at(result, i));
    }
    pyib_array_release(array_id_of(result));
    return destination;
}

void pyib_array_set_scalar(double packed, double index, double scalar) {
    int32_t id = array_index(packed), source = array_index(scalar);
    if (array_scalars[id]) array_fail("numpy: NumPy scalars do not support item assignment");
    if (array_ndims[source] != 0) array_fail("numpy: assignment requires a scalar");
    if (dtype_float(array_dtypes[source])) array_set_at(id, (int64_t)index, array_get_at(source, 0));
    else array_set_i64_at(id, (int64_t)index, array_get_i64_at(source, 0));
}

double pyib_array_stride_at(double packed, int32_t axis) {
    int32_t id = array_index(packed);
    if (axis < 0 || axis >= array_ndims[id]) array_fail("array: axis out of bounds");
    return (double)(array_strides[id][axis] * (int64_t)array_item_size(array_dtypes[id]));
}
double pyib_array_itemsize(double packed) { return (double)array_item_size(array_dtypes[array_index(packed)]); }

int32_t pyib_array_promote_dtype(int32_t left, int32_t right) { return promote(left, right); }

/* Joining owns shape validation, casting, layout and copying. Stack inserts a
 * size-one axis into each operand's logical shape; the same copy plan then
 * serves both families without manufacturing temporary view descriptors. */
static bool array_cast_allowed(int32_t from, int32_t to, int32_t casting) {
    if (casting == 4) return true; /* unsafe */
    if (from == to) return true;
    if (casting <= 1) return false; /* no/equiv: all stored dtypes are native */
    if (casting == 3) return same_kind_cast(from, to);
    if (from == PYIB_DTYPE_BOOL) return true;
    if (from == PYIB_DTYPE_I8) return to == PYIB_DTYPE_I64 || dtype_float(to);
    if (from == PYIB_DTYPE_F16) return to == PYIB_DTYPE_F32 || to == PYIB_DTYPE_F64;
    return (from == PYIB_DTYPE_I64 || from == PYIB_DTYPE_F32) && to == PYIB_DTYPE_F64;
}

static int64_t join_input_extent(int32_t id, int32_t axis, int32_t inserted) {
    if (axis == inserted) return 1;
    return array_shapes[id][axis - (inserted >= 0 && axis > inserted)];
}
static int64_t join_input_stride(int32_t id, int32_t axis, int32_t inserted) {
    if (axis == inserted) return 0;
    return array_strides[id][axis - (inserted >= 0 && axis > inserted)];
}
static void join_layout(int32_t result, int32_t count, const int32_t *ids, int32_t inserted) {
    if (!array_size_at(result)) return;
    int32_t rank = array_ndims[result], order[PYIB_ARRAY_MAX_NDIM];
    for (int32_t i = 0; i < rank; i++) order[i] = i;
    /* Stable stride ordering across all operands. Unit axes are ambiguous;
     * contradictory layouts keep the C-order preference. */
    for (int32_t i = 1; i < rank; i++) {
        int32_t axis = order[i], position = i;
        for (int32_t j = i - 1; j >= 0; j--) {
            bool ambiguous = true, swap = false;
            for (int32_t k = 0; k < count; k++) {
                if (join_input_extent(ids[k], axis, inserted) == 1 ||
                    join_input_extent(ids[k], order[j], inserted) == 1) continue;
                if (llabs(join_input_stride(ids[k], axis, inserted)) <=
                    llabs(join_input_stride(ids[k], order[j], inserted))) swap = false;
                else if (ambiguous) swap = true;
                ambiguous = false;
            }
            if (!ambiguous) {
                if (!swap) break;
                position = j;
            }
        }
        for (int32_t j = i; j > position; j--) order[j] = order[j - 1];
        order[position] = axis;
    }
    int64_t stride = 1;
    for (int32_t i = rank - 1; i >= 0; i--) {
        array_strides[result][order[i]] = stride;
        stride *= array_shapes[result][order[i]];
    }
}

static void array_copy_cell(int32_t target, int64_t position, int32_t source, int64_t index) {
    int32_t dtype = array_dtypes[source];
    if (dtype == array_dtypes[target]) {
        size_t item = array_item_size(dtype);
        memcpy((unsigned char *)array_data[target] + (size_t)array_element_offset(target, position) * item,
               (const unsigned char *)array_data[source] + (size_t)array_element_offset(source, index) * item, item);
    } else if (dtype_float(dtype)) array_set_at(target, position, array_get_at(source, index));
    else array_set_i64_at(target, position, array_get_i64_at(source, index));
}

double pyib_array_join(int32_t count, const double *inputs, int32_t axis,
                       bool stack, int32_t dtype, double destination, int32_t casting) {
    if (count <= 0) array_fail("numpy: need at least one array to join");
    if (casting < 0 || casting > 4) array_fail("numpy: invalid casting rule");
    int32_t *ids = array_alloc((size_t)count * sizeof(int32_t));
    if (!ids) array_fail("array: out of memory");
    int32_t promoted = PYIB_DTYPE_BOOL;
    for (int32_t k = 0; k < count; k++) {
        ids[k] = array_index(inputs[k]);
        promoted = promote(promoted, array_dtypes[ids[k]]);
    }
    bool flattened = !stack && axis == PYIB_ARRAY_MAX_NDIM;
    int32_t rank = array_ndims[ids[0]] + (stack ? 1 : 0);
    if (flattened) rank = 1;
    if (rank > PYIB_ARRAY_MAX_NDIM) array_fail("numpy: rank exceeds 64 dimensions");
    if (!flattened) {
        if (!rank) array_fail("numpy: zero-dimensional arrays cannot be concatenated");
        if (axis < 0) axis += rank;
        if (axis < 0 || axis >= rank) array_fail("numpy: join axis is out of bounds");
    } else axis = 0;
    int64_t shape[PYIB_ARRAY_MAX_NDIM] = {0};
    if (!flattened) for (int32_t i = 0; i < rank; i++)
        shape[i] = join_input_extent(ids[0], i, stack ? axis : -1);
    shape[axis] = 0;
    for (int32_t k = 0; k < count; k++) {
        if (!flattened) {
            if (array_ndims[ids[k]] + (stack ? 1 : 0) != rank)
                array_fail("numpy: joined arrays must have the same number of dimensions");
            for (int32_t i = 0; i < rank; i++) if (i != axis &&
                join_input_extent(ids[k], i, stack ? axis : -1) != shape[i])
                array_fail("numpy: joined array shapes must match outside the join axis");
        }
        int64_t width = flattened ? array_size_at(ids[k]) : stack ? 1 : array_shapes[ids[k]][axis];
        if (shape[axis] > INT64_MAX - width) array_fail("array: joined shape is too large");
        shape[axis] += width;
    }
    int32_t out = destination < 0 ? -1 : array_index(destination);
    if (out >= 0 && dtype >= 0) array_fail("numpy: dtype and out cannot be provided together");
    if (out >= 0 && (array_scalars[out] || array_ndims[out] != rank ||
        memcmp(array_shapes[out], shape, (size_t)rank * sizeof(int64_t))))
        array_fail("numpy: join out shape must match the result");
    int32_t wanted = out >= 0 ? array_dtypes[out] : dtype < 0 ? promoted : dtype;
    for (int32_t k = 0; k < count; k++) if (!array_cast_allowed(array_dtypes[ids[k]], wanted, casting))
        array_fail("numpy: join input cannot cast under the requested casting rule");
    int32_t result = array_new_shape_at(wanted, rank, shape);
    if (!flattened) join_layout(result, count, ids, stack ? axis : -1);
    int64_t inner = 1, offset = 0;
    for (int32_t i = axis + 1; i < rank; i++) inner *= shape[i];
    /* NumPy writes operands sequentially: later operands may observe an
     * earlier write through out. Gather each operand before its own writes,
     * preserving overlap within that operand and casting directly to out. */
    fenv_t environment;
    if (feholdexcept(&environment) != 0) array_fail("array: cannot inspect floating-point status");
    bool result_dense = array_is_contiguous(result);
    for (int32_t k = 0; k < count; k++) {
        int64_t width = flattened ? array_size_at(ids[k]) : stack ? 1 : array_shapes[ids[k]][axis];
        int64_t block = width * inner, size = array_size_at(ids[k]);
        /* Same dtype, both C-contiguous and no `out`: each operand is
         * size / block runs of `block` adjacent elements landing at the same
         * targets the element loop computes, so they copy as bytes. Bool is
         * left to the element path, which normalizes nonzero bytes. */
        if (out < 0 && result_dense && block > 0 && wanted != PYIB_DTYPE_BOOL &&
            array_dtypes[ids[k]] == wanted && array_is_contiguous(ids[k])) {
            size_t item = array_item_size(wanted);
            char *target = (char *)array_data[result] + (size_t)array_offsets[result] * item;
            const char *source = (const char *)array_data[ids[k]] + (size_t)array_offsets[ids[k]] * item;
            for (int64_t start = 0; start < size; start += block)
                memcpy(target + (size_t)((start / block) * shape[axis] * inner + offset * inner) * item,
                       source + (size_t)start * item, (size_t)block * item);
            offset += width;
            continue;
        }
        for (int64_t i = 0; i < size; i++) {
            int64_t target = (i / block) * shape[axis] * inner + offset * inner + i % block;
            array_copy_cell(result, target, ids[k], i);
        }
        if (out >= 0) for (int64_t i = 0; i < size; i++) {
            int64_t target = (i / block) * shape[axis] * inner + offset * inner + i % block;
            array_copy_cell(out, target, result, target);
        }
        offset += width;
    }
    int raised = fetestexcept(FE_INVALID | FE_DIVBYZERO | FE_OVERFLOW);
    (void)fesetenv(&environment);
    if (raised) array_fail("numpy: floating-point warnings from join casting are not supported");
    array_free(ids);
    if (out < 0) return array_id_of(result);
    pyib_array_release(array_id_of(result));
    return destination;
}

/* Core dimensions are contracted; only the preceding batch dimensions
 * broadcast. Vectors omit their corresponding result axis. Walking logical
 * indices keeps slices and transposes on the same kernel as owned arrays. */
static int64_t matmul_batch_index(int32_t id, int32_t batch_rank,
                                   const int64_t *shape, int64_t index) {
    int32_t input_rank = array_ndims[id] > 1 ? array_ndims[id] - 2 : 0;
    int64_t result = 0, stride = 1;
    for (int32_t axis = batch_rank - 1; axis >= 0; axis--) {
        int64_t coordinate = index % shape[axis];
        index /= shape[axis];
        int32_t input_axis = axis - (batch_rank - input_rank);
        if (input_axis >= 0) {
            int64_t extent = array_shapes[id][input_axis];
            if (extent != 1) result += coordinate * stride;
            stride *= extent;
        }
    }
    return result;
}

static void matmul_layout(int32_t result, int32_t a, int32_t b, int32_t batch_rank) {
    if (!array_size_at(result)) return;
    int32_t order[PYIB_ARRAY_MAX_NDIM], inputs[2] = {a, b};
    for (int32_t i = 0; i < batch_rank; i++) order[i] = batch_rank - 1 - i;
    /* The core matrix stays row-major. Gufunc loop dimensions retain the
     * common batch stride order, with C-order for ambiguous/conflicting axes. */
    for (int32_t i = 1; i < batch_rank; i++) {
        int32_t axis = order[i], position = i;
        for (int32_t j = i - 1; j >= 0; j--) {
            bool ambiguous = true, swap = false;
            for (int32_t k = 0; k < 2; k++) {
                int32_t id = inputs[k], rank = array_ndims[id] > 1 ? array_ndims[id] - 2 : 0;
                int32_t x = axis - (batch_rank - rank), y = order[j] - (batch_rank - rank);
                if (x < 0 || y < 0 || array_shapes[id][x] == 1 || array_shapes[id][y] == 1) continue;
                if (llabs(array_strides[id][y]) <= llabs(array_strides[id][x])) swap = false;
                else if (ambiguous) swap = true;
                ambiguous = false;
            }
            if (!ambiguous) { if (!swap) break; position = j; }
        }
        for (int32_t j = i; j > position; j--) order[j] = order[j - 1];
        order[position] = axis;
    }
    int64_t stride = 1;
    for (int32_t i = array_ndims[result] - 1; i >= batch_rank; i--) {
        array_strides[result][i] = stride; stride *= array_shapes[result][i];
    }
    for (int32_t i = 0; i < batch_rank; i++) {
        array_strides[result][order[i]] = stride; stride *= array_shapes[result][order[i]];
    }
}

/* Sum of a[j] * b[j] over two contiguous vectors.
 *
 * Independent lanes expose SIMD without fast-math or a second scan. All
 * arithmetic runs on this thread, so the caller can still inspect
 * invalid/overflow flags. A contraction shorter than 16 never enters the lanes
 * and keeps the plain increasing-j order of the scalar loop. */
static double dot_f64(const double *a, const double *b, int64_t k) {
    double lanes[16] = {0};
    int64_t j = 0;
    for (; j <= k - 16; j += 16)
        for (int lane = 0; lane < 16; lane++)
#if defined(__aarch64__) || defined(__FMA__)
            lanes[lane] = fma(a[j + lane], b[j + lane], lanes[lane]);
#else
            lanes[lane] += a[j + lane] * b[j + lane];
#endif
    double total = ((lanes[0] + lanes[1]) + (lanes[2] + lanes[3])) +
                   ((lanes[4] + lanes[5]) + (lanes[6] + lanes[7]));
    total += ((lanes[8] + lanes[9]) + (lanes[10] + lanes[11])) +
             ((lanes[12] + lanes[13]) + (lanes[14] + lanes[15]));
    for (; j < k; j++) total += a[j] * b[j];
    return total;
}

/* out = a @ bt^T, where `bt` is the (columns, k) row-major matrix whose
 * transpose is the right operand -- the layout `.T` of a contiguous matrix
 * has. Every cell is then a dot product of two contiguous rows, so `x @ w.T`
 * reads `w` where it lies instead of gathering a transposed copy of it. */
static void matmul_dense_bt_f64(double *restrict out, const double *a, const double *bt,
                                int64_t rows, int64_t columns, int64_t k) {
    for (int64_t row = 0; row < rows; row++)
        for (int64_t column = 0; column < columns; column++)
            out[row * columns + column] = dot_f64(a + row * k, bt + column * k, k);
}

/* Four rows by four columns keep independent accumulators in registers and
 * reuse each input load. Matrix cells accumulate in increasing k order;
 * vector contractions use independent SIMD lanes, all in float64. */
/* Native float32 product: each output accumulates over k in order, in single
 * precision -- the fallback when no BLAS takes the product. */
static void matmul_dense_f32(float *restrict out, const float *a, const float *b,
                             int64_t rows, int64_t columns, int64_t k) {
    for (int64_t row = 0; row < rows; row++) {
        float *line = out + row * columns;
        for (int64_t column = 0; column < columns; column++) line[column] = 0.0f;
        for (int64_t j = 0; j < k; j++) {
            float scale = a[row * k + j];
            const float *source = b + j * columns;
            for (int64_t column = 0; column < columns; column++) line[column] += scale * source[column];
        }
    }
}

/* float32 `a @ bt^T` for a right operand that is `.T` of a contiguous matrix:
 * each cell is a dot product of two contiguous rows, accumulated in single
 * precision in increasing k order, as matmul_dense_f32 accumulates. Reading
 * `bt` in place replaces a gather that, through the generic accessor, cost
 * 260 ms per (768,) @ (768, 50257) product at GPT-2's vocabulary size. */
static void matmul_dense_bt_f32(float *restrict out, const float *a, const float *bt,
                                int64_t rows, int64_t columns, int64_t k) {
    for (int64_t row = 0; row < rows; row++)
        for (int64_t column = 0; column < columns; column++) {
            const float *x = a + row * k, *y = bt + column * k;
            float total = 0.0f;
            for (int64_t j = 0; j < k; j++) total += x[j] * y[j];
            out[row * columns + column] = total;
        }
}

/* A float32 operand as one contiguous buffer: the array itself when it is
 * already dense float32, otherwise a gathered copy the caller frees. */
static const float *operand_f32(int32_t id, int64_t count, void **owned) {
    if (array_dtypes[id] == PYIB_DTYPE_F32 && array_is_dense(id))
        return (const float *)array_data[id] + array_offsets[id];
    float *buffer = array_alloc((size_t)(count > 0 ? count : 1) * sizeof(float));
    if (buffer == NULL) array_fail("array: out of memory");
    /* A typed gather, as `operand_f64` does it. Attention's per-head operands
     * are strided column slices (`qkv[:, lo:hi]`), and gathering those through
     * `array_get_at` cost more than the products they fed. Conversions go
     * through double, which is what `(float)array_get_at` did, so an int64
     * rounds exactly as before. */
    if (count == array_size_at(id) && array_ndims[id] > 0 && array_ndims[id] <= 2) {
        switch (array_dtypes[id]) {
        case PYIB_DTYPE_F32: ARRAY_GATHER(float, v); break;
        case PYIB_DTYPE_F64: ARRAY_GATHER(double, (float)v); break;
        case PYIB_DTYPE_F16: ARRAY_GATHER(_Float16, (float)v); break;
        case PYIB_DTYPE_I64: ARRAY_GATHER(int64_t, (float)(double)v); break;
        case PYIB_DTYPE_I8: ARRAY_GATHER(int8_t, (float)v); break;
        default: ARRAY_GATHER(uint8_t, v ? 1.0f : 0.0f); break;
        }
    } else {
        for (int64_t i = 0; i < count; i++) buffer[i] = (float)array_get_at(id, i);
    }
    *owned = buffer;
    return buffer;
}

static void matmul_dense_f64(double *restrict out, const double *a, const double *b,
                              int64_t rows, int64_t columns, int64_t k) {
    if (columns == 1 && k >= 16) {
        /* Matrix @ vector: each output is a contiguous row dotted with b. */
        for (int64_t row = 0; row < rows; row++) out[row] = dot_f64(a + row * k, b, k);
        return;
    }
    int64_t full_rows = rows - rows % 4, full_columns = columns - columns % 4;
    for (int64_t row = 0; row < full_rows; row += 4) {
        for (int64_t column = 0; column < full_columns; column += 4) {
            double sums[4][4] = {{0}};
            for (int64_t j = 0; j < k; j++) {
                const double *y = b + j * columns + column;
                for (int i = 0; i < 4; i++) {
                    double x = a[(row + i) * k + j];
                    for (int c = 0; c < 4; c++) sums[i][c] += x * y[c];
                }
            }
            for (int i = 0; i < 4; i++)
                memcpy(out + (row + i) * columns + column, sums[i], sizeof sums[i]);
        }
    }
    /* The incomplete edge columns of the full row tiles. */
    for (int64_t row = 0; row < full_rows; row++) {
        for (int64_t column = full_columns; column < columns; column++) {
            double total = 0;
            for (int64_t j = 0; j < k; j++) total += a[row * k + j] * b[j * columns + column];
            out[row * columns + column] = total;
        }
    }
    /* The remaining rows, vector @ matrix among them, walk b by rows rather
     * than down its columns, which for a wide b is one cache line per term.
     * Every cell still accumulates from 0 in increasing j order, so the
     * results are bit-identical to the column-wise loop this replaces. */
    for (int64_t row = full_rows; row < rows; row++) {
        double *cells = out + row * columns;
        for (int64_t column = 0; column < columns; column++) cells[column] = 0;
        for (int64_t j = 0; j < k; j++) {
            double x = a[row * k + j];
            const double *y = b + j * columns;
            for (int64_t column = 0; column < columns; column++) cells[column] += x * y[column];
        }
    }
}

double pyib_array_matmul(double left, double right, double destination, int32_t dtype, int32_t casting) {
    int32_t a = array_index(left), b = array_index(right);
    int32_t ar = array_ndims[a], br = array_ndims[b];
    if (!ar || !br) array_fail("numpy: matmul inputs must have at least one dimension");
    if (casting < 0 || casting > 4) array_fail("numpy: invalid casting rule");
    int64_t k = array_shapes[a][ar - 1];
    if (k != array_shapes[b][br > 1 ? br - 2 : 0])
        array_fail("numpy: matmul contraction dimensions must match");
    int64_t rows = ar > 1 ? array_shapes[a][ar - 2] : 1;
    int64_t columns = br > 1 ? array_shapes[b][br - 1] : 1;
    int32_t ab = ar > 1 ? ar - 2 : 0, bb = br > 1 ? br - 2 : 0;
    int32_t batch_rank = ab > bb ? ab : bb, core_rank = (ar > 1) + (br > 1);
    int32_t out = destination < 0 ? -1 : array_index(destination);
    int64_t shape[PYIB_ARRAY_MAX_NDIM] = {0};
    if (out >= 0) {
        if (array_scalars[out]) array_fail("numpy: matmul out must be an ndarray");
        if (array_ndims[out] < batch_rank + core_rank)
            array_fail("numpy: matmul out shape cannot reduce batch or core dimensions");
        batch_rank = array_ndims[out] - core_rank;
        memcpy(shape, array_shapes[out], sizeof shape);
        if ((ar > 1 && shape[batch_rank] != rows) ||
            (br > 1 && shape[batch_rank + (ar > 1)] != columns))
            array_fail("numpy: matmul out core shape must match the result");
    }
    int32_t rank = batch_rank + core_rank;
    if (rank > PYIB_ARRAY_MAX_NDIM) array_fail("numpy: rank exceeds 64 dimensions");
    for (int32_t axis = 0; axis < batch_rank; axis++) {
        int32_t aa = axis - (batch_rank - ab), ba = axis - (batch_rank - bb);
        int64_t x = aa < 0 ? 1 : array_shapes[a][aa], y = ba < 0 ? 1 : array_shapes[b][ba];
        if (x != y && x != 1 && y != 1) array_fail("numpy: matmul batch dimensions cannot broadcast");
        int64_t extent = x == 1 ? y : x;
        if (out >= 0) {
            if (extent != 1 && extent != shape[axis]) array_fail("numpy: matmul out batch shape cannot broadcast");
        } else shape[axis] = extent;
    }
    if (ar > 1) shape[batch_rank] = rows;
    if (br > 1) shape[batch_rank + (ar > 1)] = columns;
    int32_t wanted = dtype < 0 ? promote(array_dtypes[a], array_dtypes[b]) : dtype;
    if (!array_cast_allowed(array_dtypes[a], wanted, casting) ||
        !array_cast_allowed(array_dtypes[b], wanted, casting))
        array_fail("numpy: matmul input cannot cast under the requested casting rule");
    if (out >= 0 && !array_cast_allowed(wanted, array_dtypes[out], casting))
        array_fail("numpy: matmul output cannot cast under the requested casting rule");
    fenv_t environment;
    if (feholdexcept(&environment) != 0) array_fail("array: cannot inspect floating-point status");
    /* Resolve the computation dtype independently of out. Cast before the
     * multiply, so half rounding and unsafe integer casts affect each input. */
    int32_t original_a = a, original_b = b;
    bool cast_a = array_dtypes[a] != wanted, cast_b = array_dtypes[b] != wanted;
    if (cast_a) a = array_index(pyib_array_cast(left, wanted));
    if (cast_b) b = array_index(pyib_array_cast(right, wanted));
    int32_t result = array_new_shape_at(wanted, rank, shape);
    if (out < 0) matmul_layout(result, original_a, original_b, batch_rank);
    array_scalars[result] = rank == 0 && out < 0;
    int64_t result_size = array_size_at(result);
    if (wanted == PYIB_DTYPE_F32 && result_size && k) {
        void *a_owned = NULL, *b_owned = NULL;
        const float *x = operand_f32(a, array_size_at(a), &a_owned);
        /* `.T` of a contiguous matrix is read in place, as in the float64
         * branch below. */
        bool b_transposed = batch_rank == 0 && br == 2 && array_dtypes[b] == PYIB_DTYPE_F32 &&
                            k > 1 && columns > 1 && array_strides[b][0] == 1 && array_strides[b][1] == k;
        const float *y = b_transposed ? (const float *)array_data[b] + array_offsets[b]
                                      : operand_f32(b, array_size_at(b), &b_owned);
        for (int64_t batch = 0; batch < result_size / rows / columns; batch++) {
            int64_t ai = matmul_batch_index(a, batch_rank, shape, batch) * rows * k;
            int64_t bi = matmul_batch_index(b, batch_rank, shape, batch) * k * columns;
            int64_t target = array_element_offset(result, batch * rows * columns);
            float *output = (float *)array_data[result] + target;
            if (b_transposed) {
                if (!pyib_numpy_blas_matmul_f32(output, x, y, rows, columns, k, true))
                    matmul_dense_bt_f32(output, x, y, rows, columns, k);
            } else if (!pyib_numpy_blas_matmul_f32(output, x + ai, y + bi, rows, columns, k, false))
                matmul_dense_f32(output, x + ai, y + bi, rows, columns, k);
        }
        array_free(a_owned);
        array_free(b_owned);
    } else if (wanted == PYIB_DTYPE_F64 && result_size && k) {
        /* Gather noncontiguous inputs once, rather than decoding strides in
         * every multiply. The fresh result also protects overlapping out. */
        void *a_owned = NULL, *b_owned = NULL;
        const double *x = operand_f64(a, array_size_at(a), &a_owned);
        /* A right operand that is `.T` of a contiguous matrix -- shape
         * (k, columns), strides (1, k) -- is used where it lies, as its
         * row-major (columns, k) transpose. Gathering it instead would copy
         * the whole matrix on every product: 309 MB per call for `h @ wte.T`
         * at GPT-2's vocabulary size. */
        bool b_transposed = batch_rank == 0 && br == 2 && array_dtypes[b] == PYIB_DTYPE_F64 &&
                            k > 1 && columns > 1 && array_strides[b][0] == 1 && array_strides[b][1] == k;
        const double *y = b_transposed ? (const double *)array_data[b] + array_offsets[b]
                                       : operand_f64(b, array_size_at(b), &b_owned);
        for (int64_t batch = 0; batch < result_size / rows / columns; batch++) {
            int64_t ai = matmul_batch_index(a, batch_rank, shape, batch) * rows * k;
            int64_t bi = matmul_batch_index(b, batch_rank, shape, batch) * k * columns;
            int64_t target = array_element_offset(result, batch * rows * columns);
            double *output = (double *)array_data[result] + target;
            if (b_transposed) {
                if (!pyib_numpy_blas_matmul(output, x, y, rows, columns, k, true))
                    matmul_dense_bt_f64(output, x, y, rows, columns, k);
            } else if ((rows == 1 && columns == 1) ||
                !pyib_numpy_blas_matmul(output, x + ai, y + bi, rows, columns, k, false))
                matmul_dense_f64(output, x + ai, y + bi, rows, columns, k);
        }
        array_free(a_owned);
        array_free(b_owned);
    } else for (int64_t cell = 0; cell < result_size; cell++) {
        int64_t column = cell % columns, row = (cell / columns) % rows;
        int64_t batch = cell / columns / rows;
        int64_t ai = (matmul_batch_index(a, batch_rank, shape, batch) * rows + row) * k;
        int64_t bi = matmul_batch_index(b, batch_rank, shape, batch) * k * columns + column;
        if (dtype_float(wanted)) {
            double total = 0;
            float half_total = 0;
            for (int64_t j = 0; j < k; j++) {
                double x = array_get_at(a, ai + j), y = array_get_at(b, bi + j * columns);
                if (dtype_single(wanted)) half_total += (float)x * (float)y;
                else total += x * y;
            }
            array_set_at(result, cell, dtype_single(wanted) ? (double)half_total : total);
        } else {
            uint64_t total = 0;
            for (int64_t j = 0; j < k; j++) {
                uint64_t x = (uint64_t)array_get_i64_at(a, ai + j), y = (uint64_t)array_get_i64_at(b, bi + j * columns);
                if (wanted == PYIB_DTYPE_BOOL) { if (x && y) { total = 1; break; } }
                else total += x * y; /* Defined modular integer arithmetic. */
            }
            int64_t bits;
            memcpy(&bits, &total, sizeof bits);
            array_set_i64_at(result, cell, bits);
        }
    }
    /* Complete the contraction before touching out, including across batches. */
    if (out >= 0) for (int64_t cell = 0; cell < array_size_at(result); cell++)
        array_copy_cell(out, cell, result, cell);
    int raised = fetestexcept(FE_INVALID | FE_DIVBYZERO | FE_OVERFLOW);
    (void)fesetenv(&environment);
    if (raised) array_fail("numpy: floating-point warnings from matmul are not supported");
    if (cast_a) pyib_array_release(array_id_of(a));
    if (cast_b) pyib_array_release(array_id_of(b));
    if (out < 0) return array_id_of(result);
    pyib_array_release(array_id_of(result));
    return destination;
}

void pyib_array_copy_to_buffer(double value, void *destination, size_t bytes) {
    int32_t id = array_index(value);
    size_t item = array_item_size(array_dtypes[id]);
    int64_t count = array_size_at(id);
    if (bytes != (size_t)count * item || (bytes && !destination)) array_fail("array: invalid buffer copy size");
    if (!bytes) return;
    if (array_is_contiguous(id)) {
        memcpy(destination, (char *)array_data[id] + (size_t)array_offsets[id] * item, bytes);
    } else for (int64_t i = 0; i < count; i++) {
        memcpy((char *)destination + (size_t)i * item,
               (char *)array_data[id] + (size_t)array_element_offset(id, i) * item, item);
    }
}

/* ------------------------------------------------- argmax, where, tril */

/* Whether element `candidate` beats `best` for argmax (`want_max`) or argmin:
 * strictly, so the first of equal values keeps the index, and a NaN beats
 * everything -- NumPy returns the first NaN's index, which the caller gets by
 * stopping at it. */
static bool arg_better(int32_t id, bool integral, bool want_max, int64_t candidate, int64_t best) {
    if (integral) {
        int64_t x = array_get_i64_at(id, candidate), y = array_get_i64_at(id, best);
        return want_max ? x > y : x < y;
    }
    double x = array_get_at(id, candidate), y = array_get_at(id, best);
    if (isnan(x)) return !isnan(y);
    return want_max ? x > y : x < y;
}

/* `np.argmax`/`np.argmin`: the index of the first best element, as int64.
 * With no axis (`axis_given` false) the array is read flat in C order and the
 * answer is a scalar, or a shape-of-ones array under `keepdims`. With an axis,
 * one index per lane along it. */
double pyib_array_arg_reduce(double packed, bool want_max, bool axis_given, int64_t axis, bool keepdims) {
    int32_t id = array_index(packed);
    int32_t rank = array_ndims[id];
    bool integral = !dtype_float(array_dtypes[id]);
    const char *empty = want_max ? "attempt to get argmax of an empty sequence"
                                 : "attempt to get argmin of an empty sequence";
    int64_t shape[PYIB_ARRAY_MAX_NDIM] = {0};
    for (int32_t a = 0; a < rank; a++) shape[a] = array_shapes[id][a];
    if (!axis_given) {
        int64_t size = array_size_at(id);
        if (size == 0) array_fail(empty);
        int64_t best = 0;
        for (int64_t i = 1; i < size; i++) {
            if (!integral && isnan(array_get_at(id, best))) break;
            if (arg_better(id, integral, want_max, i, best)) best = i;
        }
        int64_t ones[PYIB_ARRAY_MAX_NDIM];
        for (int32_t a = 0; a < rank; a++) ones[a] = 1;
        int32_t out = array_new_shape_at(PYIB_DTYPE_I64, keepdims ? rank : 0, ones);
        array_set_i64_at(out, 0, best);
        array_scalars[out] = !keepdims || rank == 0;
        return array_id_of(out);
    }
    if (rank == 0) {
        if (axis != 0 && axis != -1) array_fail("numpy: axis is out of bounds for a 0-d array");
        int32_t out = array_new_shape_at(PYIB_DTYPE_I64, 0, shape);
        array_set_i64_at(out, 0, 0);
        array_scalars[out] = true;
        return array_id_of(out);
    }
    if (axis < 0) axis += rank;
    if (axis < 0 || axis >= rank) array_fail("numpy: axis is out of bounds");
    int64_t extent = shape[axis];
    int64_t inner = 1;
    for (int32_t a = (int32_t)axis + 1; a < rank; a++) inner *= shape[a];
    int64_t outer = 1;
    for (int32_t a = 0; a < (int32_t)axis; a++) outer *= shape[a];
    int64_t out_shape[PYIB_ARRAY_MAX_NDIM];
    int32_t out_rank = 0;
    for (int32_t a = 0; a < rank; a++) {
        if (a == axis) { if (keepdims) out_shape[out_rank++] = 1; }
        else out_shape[out_rank++] = shape[a];
    }
    if (extent == 0 && outer * inner > 0) array_fail(empty);
    int32_t out = array_new_shape_at(PYIB_DTYPE_I64, out_rank, out_shape);
    for (int64_t o = 0; o < outer; o++) {
        for (int64_t i = 0; i < inner; i++) {
            int64_t base = o * extent * inner + i;
            int64_t best = 0;
            for (int64_t k = 1; k < extent; k++) {
                if (!integral && isnan(array_get_at(id, base + best * inner))) break;
                if (arg_better(id, integral, want_max, base + k * inner, base + best * inner)) best = k;
            }
            array_set_i64_at(out, o * inner + i, best);
        }
    }
    array_scalars[out] = out_rank == 0;
    return array_id_of(out);
}

/* `np.where(condition, x, y)` once all three are arrays: broadcast together,
 * the result in `dtype` (the caller's promotion of x and y). */
double pyib_array_where(double condition, double x, double y, int32_t dtype) {
    int32_t c = array_index(condition), a = array_index(x), b = array_index(y);
    int32_t ndim = 0;
    int64_t shape[PYIB_ARRAY_MAX_NDIM] = {1};
    broadcast_merge(c, &ndim, shape);
    broadcast_merge(a, &ndim, shape);
    broadcast_merge(b, &ndim, shape);
    validate_shape_capacity(dtype, ndim, shape);
    int32_t out = array_new_shape_at(dtype, ndim, shape);
    int64_t size = array_size_at(out);
    bool integral = !dtype_float(dtype);
    for (int64_t i = 0; i < size; i++) {
        bool pick = array_get_at(c, broadcast_index(c, ndim, shape, i)) != 0;
        int32_t from = pick ? a : b;
        int64_t at = broadcast_index(from, ndim, shape, i);
        if (integral) array_set_i64_at(out, i, array_get_i64_at(from, at));
        else array_set_at(out, i, array_get_at(from, at));
    }
    array_scalars[out] = ndim == 0;
    return array_id_of(out);
}

/* `np.tril(m, k)`: a copy with the elements above diagonal `k` of the last
 * two axes zeroed. A 1-D input is broadcast to (N, N) first, as NumPy's
 * `where(tri(N), m, 0)` does. */
/* `np.tril` / `np.triu`: the lower (on and below diagonal k) or upper (on and
 * above it) triangle of the last two axes, zeros elsewhere; a 1-D input is
 * the row of a square matrix, as NumPy broadcasts it. */
static double array_triangle(double packed, int64_t k, bool upper) {
    int32_t id = array_index(packed);
    int32_t rank = array_ndims[id];
    if (rank == 0) array_fail(upper ? "numpy: triu needs an array of at least one dimension"
                                    : "numpy: tril needs an array of at least one dimension");
    int64_t shape[PYIB_ARRAY_MAX_NDIM];
    int32_t out_rank = rank < 2 ? 2 : rank;
    if (rank == 1) { shape[0] = array_shapes[id][0]; shape[1] = array_shapes[id][0]; }
    else for (int32_t a = 0; a < rank; a++) shape[a] = array_shapes[id][a];
    int32_t dtype = array_dtypes[id];
    validate_shape_capacity(dtype, out_rank, shape);
    int32_t out = array_new_shape_at(dtype, out_rank, shape);
    int64_t rows = shape[out_rank - 2], columns = shape[out_rank - 1];
    int64_t size = array_size_at(out);
    bool integral = !dtype_float(dtype);
    for (int64_t i = 0; i < size; i++) {
        int64_t column = columns ? i % columns : 0;
        int64_t row = columns ? (i / columns) % (rows ? rows : 1) : 0;
        int64_t source = rank == 1 ? column : i;
        bool keep = upper ? column - row >= k : column - row <= k;
        if (integral) array_set_i64_at(out, i, keep ? array_get_i64_at(id, source) : 0);
        else array_set_at(out, i, keep ? array_get_at(id, source) : 0.0);
    }
    return array_id_of(out);
}

double pyib_array_tril(double packed, int64_t k) { return array_triangle(packed, k, false); }
double pyib_array_triu(double packed, int64_t k) { return array_triangle(packed, k, true); }

/* A view with its axes reordered: view axis i is source axis `perm[i]`. The
 * caller has checked `perm` is a permutation of 0..ndim-1. */
double pyib_array_permute(double packed, const int64_t *perm) {
    int32_t id = array_index(packed);
    int32_t ndim = array_ndims[id];
    int32_t view = array_new_view(id, ndim);
    array_offsets[view] = array_offsets[id];
    for (int32_t axis = 0; axis < ndim; axis++) {
        array_shapes[view][axis] = array_shapes[id][perm[axis]];
        array_strides[view][axis] = array_strides[id][perm[axis]];
    }
    return array_id_of(view);
}

/* A view with the given shape and strides over `packed`'s buffer, from the
 * same offset: `np.expand_dims` and `np.squeeze`. The caller keeps every
 * reachable element inside the source's. */
double pyib_array_strided_view(double packed, int32_t ndim, const int64_t *shape, const int64_t *strides) {
    int32_t id = array_index(packed);
    if (ndim < 0 || ndim > PYIB_ARRAY_MAX_NDIM) array_fail("numpy: rank exceeds 64 dimensions");
    int32_t view = array_new_view(id, ndim);
    array_offsets[view] = array_offsets[id];
    for (int32_t axis = 0; axis < ndim; axis++) {
        array_shapes[view][axis] = shape[axis];
        array_strides[view][axis] = strides[axis];
    }
    return array_id_of(view);
}

/* `np.isclose(a, b, rtol, atol, equal_nan)`, NumPy's formula:
 *
 *     (|x - y| <= atol + rtol * |y|) & isfinite(y) | (x == y)
 *     (| isnan(x) & isnan(y) with equal_nan)
 *
 * in float32 when every strong operand is float32 or float16 (a Python number
 * is weak and does not widen it), and in float64 otherwise. With `all`, the
 * Python bool `np.allclose` gives; otherwise the bool array, 0-d (a NumPy
 * scalar) when both operands are. `atol + rtol * |y|` is two roundings, as
 * NumPy's multiply and add are, so contraction is off (see linspace). */
#if defined(__GNUC__) && !defined(__clang__)
__attribute__((optimize("fp-contract=off")))
#endif
double pyib_array_isclose(double left, double right, bool weak_left, bool weak_right,
                          double rtol, double atol, bool equal_nan, bool all) {
#if defined(__clang__)
#pragma clang fp contract(off)
#endif
    int32_t a = array_index(left), b = array_index(right);
    int32_t ndim = 0;
    int64_t shape[PYIB_ARRAY_MAX_NDIM] = {0};
    broadcast_merge(a, &ndim, shape);
    broadcast_merge(b, &ndim, shape);
    bool any_strong = !weak_left || !weak_right;
    bool single = any_strong;
    if (!weak_left) single &= array_dtypes[a] == PYIB_DTYPE_F32 || array_dtypes[a] == PYIB_DTYPE_F16;
    if (!weak_right) single &= array_dtypes[b] == PYIB_DTYPE_F32 || array_dtypes[b] == PYIB_DTYPE_F16;
    int64_t size = 1;
    for (int32_t axis = 0; axis < ndim; axis++) size *= shape[axis];
    int32_t out = -1;
    if (!all) {
        validate_shape_capacity(PYIB_DTYPE_BOOL, ndim, shape);
        out = array_new_shape_at(PYIB_DTYPE_BOOL, ndim, shape);
    }
    bool every = true;
    for (int64_t i = 0; i < size; i++) {
        double x = array_get_at(a, broadcast_index(a, ndim, shape, i));
        double y = array_get_at(b, broadcast_index(b, ndim, shape, i));
        bool close;
        if (single) {
            float fx = (float)x, fy = (float)y;
            float bound = (float)atol + (float)rtol * fabsf(fy);
            close = (fabsf(fx - fy) <= bound && isfinite(fy)) || fx == fy;
        } else {
            close = (fabs(x - y) <= atol + rtol * fabs(y) && isfinite(y)) || x == y;
        }
        if (equal_nan && isnan(x) && isnan(y)) close = true;
        if (all) {
            if (!close) { every = false; break; }
        } else {
            array_set_at(out, i, close ? 1.0 : 0.0);
        }
    }
    if (all) return every ? 1.0 : 0.0;
    array_scalars[out] = ndim == 0;
    return array_id_of(out);
}

/* A view of elements start..stop (0 <= start <= stop <= extent) along one
 * axis, everything else whole: one piece of `np.split`. */
double pyib_array_axis_slice(double packed, int32_t axis, int64_t start, int64_t stop) {
    int32_t id = array_index(packed);
    int32_t ndim = array_ndims[id];
    int32_t view = array_new_view(id, ndim);
    array_offsets[view] = array_offsets[id] + start * array_strides[id][axis];
    for (int32_t a = 0; a < ndim; a++) {
        array_shapes[view][a] = array_shapes[id][a];
        array_strides[view][a] = array_strides[id][a];
    }
    array_shapes[view][axis] = stop - start;
    return array_id_of(view);
}

/* ------------------------------------------------------------- argsort */

/* Whether element `a` sorts strictly before `b`: NaN after every number, as
 * NumPy orders it. */
static bool argsort_before(int32_t id, bool integral, int64_t a, int64_t b) {
    if (integral) return array_get_i64_at(id, a) < array_get_i64_at(id, b);
    double x = array_get_at(id, a), y = array_get_at(id, b);
    if (isnan(x)) return false;
    if (isnan(y)) return true;
    return x < y;
}

/* Stable merge sort of `count` positions `base + k * stride`, as lane offsets
 * `k` in `order`, with `scratch` the same size. */
static void argsort_lane(int32_t id, bool integral, int64_t base, int64_t stride, int64_t count,
                         int64_t *order, int64_t *scratch) {
    for (int64_t k = 0; k < count; k++) order[k] = k;
    for (int64_t width = 1; width < count; width *= 2) {
        for (int64_t lo = 0; lo < count; lo += 2 * width) {
            int64_t mid = lo + width < count ? lo + width : count;
            int64_t hi = lo + 2 * width < count ? lo + 2 * width : count;
            int64_t i = lo, j = mid, out = lo;
            while (i < mid && j < hi) {
                /* Take from the right only when strictly smaller: stable. */
                if (argsort_before(id, integral, base + order[j] * stride, base + order[i] * stride))
                    scratch[out++] = order[j++];
                else
                    scratch[out++] = order[i++];
            }
            while (i < mid) scratch[out++] = order[i++];
            while (j < hi) scratch[out++] = order[j++];
        }
        memcpy(order, scratch, (size_t)count * sizeof *order);
    }
}

/* `np.argsort(a, axis)`: int64 indices that sort each lane along `axis`, or
 * the flattened array when `axis_given` is false. Stable, so equal elements
 * keep their order -- NumPy's `kind="stable"`; its default quicksort leaves
 * the order of equal elements unspecified. */
double pyib_array_argsort(double packed, bool axis_given, int64_t axis) {
    int32_t id = array_index(packed);
    int32_t rank = array_ndims[id];
    bool integral = !dtype_float(array_dtypes[id]);
    int64_t shape[PYIB_ARRAY_MAX_NDIM] = {0};
    for (int32_t a = 0; a < rank; a++) shape[a] = array_shapes[id][a];
    int64_t outer = 1, extent, inner = 1;
    int32_t out_rank = rank;
    int64_t out_shape[PYIB_ARRAY_MAX_NDIM];
    for (int32_t a = 0; a < rank; a++) out_shape[a] = shape[a];
    if (!axis_given || rank == 0) {
        if (axis_given && axis != 0 && axis != -1) array_fail("numpy: axis is out of bounds");
        extent = array_size_at(id);
        out_rank = 1;
        out_shape[0] = extent;
    } else {
        if (axis < 0) axis += rank;
        if (axis < 0 || axis >= rank) array_fail("numpy: axis is out of bounds");
        extent = shape[axis];
        for (int32_t a = 0; a < (int32_t)axis; a++) outer *= shape[a];
        for (int32_t a = (int32_t)axis + 1; a < rank; a++) inner *= shape[a];
    }
    int32_t out = array_new_shape_at(PYIB_DTYPE_I64, out_rank, out_shape);
    int64_t *order = malloc((size_t)(extent ? extent : 1) * 2 * sizeof *order);
    if (!order) array_fail("numpy: out of memory in argsort");
    for (int64_t o = 0; o < outer; o++) {
        for (int64_t i = 0; i < inner; i++) {
            int64_t base = o * extent * inner + i;
            argsort_lane(id, integral, base, inner, extent, order, order + extent);
            for (int64_t k = 0; k < extent; k++) array_set_i64_at(out, base + k * inner, order[k]);
        }
    }
    free(order);
    return array_id_of(out);
}

/* `np.round(a, decimals)` / `a.round(decimals)`: NumPy's
 * `rint(a * 10**d) / 10**d` (round half to even), or `rint(a / 10**-d) *
 * 10**-d` for negative `decimals`, in the array's own dtype. An integer
 * array with non-negative `decimals` is a copy. */
double pyib_array_round(double packed, int64_t decimals) {
    int32_t id = array_index(packed);
    int32_t copy = array_copy_at(id);
    int32_t dtype = array_dtypes[copy];
    int64_t size = array_size_at(copy);
    if (!dtype_float(dtype)) {
        if (decimals >= 0) return array_value(copy);
        double factor = pow(10.0, (double)-decimals);
        for (int64_t i = 0; i < size; i++) {
            double value = (double)array_get_i64_at(copy, i);
            array_set_i64_at(copy, i, (int64_t)(rint(value / factor) * factor));
        }
        return array_value(copy);
    }
    double factor = pow(10.0, (double)(decimals >= 0 ? decimals : -decimals));
    for (int64_t i = 0; i < size; i++) {
        double value = array_get_at(copy, i);
        double rounded = decimals >= 0 ? rint(value * factor) / factor : rint(value / factor) * factor;
        array_set_at(copy, i, rounded);
    }
    return array_value(copy);
}

/* NumPy's advanced indexing with one index array, always a copy:
 *   integer `idx` -- gather along axis 0, shape idx.shape + a.shape[1:],
 *                    negative indices counted from the end;
 *   boolean `idx` -- a mask over a's leading idx.ndim axes, shape
 *                    (count,) + a.shape[idx.ndim:], C order.
 * Returns the result's packed id, or NaN with NumPy's message in `error`. */
double pyib_array_fancy_index(double packed, double index_packed, char *error, size_t error_size) {
    int32_t a = array_index(packed), idx = array_index(index_packed);
    int32_t rank = array_ndims[a], idx_rank = array_ndims[idx];
    int32_t dtype = array_dtypes[a];
    bool floating = dtype_float(dtype);
    if (rank == 0) {
        snprintf(error, error_size, "too many indices for array: array is 0-dimensional, but 1 were indexed");
        return NAN;
    }
    int32_t idx_dtype = array_dtypes[idx];
    int64_t inner = 1;
    if (idx_dtype == PYIB_DTYPE_BOOL) {
        if (idx_rank > rank) {
            snprintf(error, error_size, "too many indices for array");
            return NAN;
        }
        for (int32_t axis = 0; axis < idx_rank; axis++) {
            if (array_shapes[idx][axis] != array_shapes[a][axis]) {
                snprintf(error, error_size,
                         "boolean index did not match indexed array along axis %d; size of axis is %lld but size of corresponding boolean axis is %lld",
                         axis, (long long)array_shapes[a][axis], (long long)array_shapes[idx][axis]);
                return NAN;
            }
        }
        for (int32_t axis = idx_rank; axis < rank; axis++) inner *= array_shapes[a][axis];
        int64_t cells = array_size_at(idx), count = 0;
        for (int64_t i = 0; i < cells; i++) count += array_get_at(idx, i) != 0;
        int64_t shape[PYIB_ARRAY_MAX_NDIM];
        shape[0] = count;
        for (int32_t axis = idx_rank; axis < rank; axis++) shape[1 + axis - idx_rank] = array_shapes[a][axis];
        int32_t out = array_new_shape_at(dtype, 1 + rank - idx_rank, shape);
        int64_t at = 0;
        for (int64_t i = 0; i < cells; i++) {
            if (array_get_at(idx, i) == 0) continue;
            for (int64_t k = 0; k < inner; k++, at++) {
                if (floating) array_set_at(out, at, array_get_at(a, i * inner + k));
                else array_set_i64_at(out, at, array_get_i64_at(a, i * inner + k));
            }
        }
        return array_value(out);
    }
    if (dtype_float(idx_dtype)) {
        snprintf(error, error_size, "arrays used as indices must be of integer (or boolean) type");
        return NAN;
    }
    if (idx_rank + rank - 1 > PYIB_ARRAY_MAX_NDIM) {
        snprintf(error, error_size, "array: rank exceeds the supported maximum");
        return NAN;
    }
    int64_t extent = array_shapes[a][0];
    for (int32_t axis = 1; axis < rank; axis++) inner *= array_shapes[a][axis];
    int64_t shape[PYIB_ARRAY_MAX_NDIM];
    for (int32_t axis = 0; axis < idx_rank; axis++) shape[axis] = array_shapes[idx][axis];
    for (int32_t axis = 1; axis < rank; axis++) shape[idx_rank + axis - 1] = array_shapes[a][axis];
    int64_t count = array_size_at(idx);
    for (int64_t i = 0; i < count; i++) {
        int64_t at = array_get_i64_at(idx, i);
        if (at < -extent || at >= extent) {
            snprintf(error, error_size, "index %lld is out of bounds for axis 0 with size %lld",
                     (long long)at, (long long)extent);
            return NAN;
        }
    }
    int32_t out = array_new_shape_at(dtype, idx_rank + rank - 1, shape);
    for (int64_t i = 0; i < count; i++) {
        int64_t row = array_get_i64_at(idx, i);
        if (row < 0) row += extent;
        for (int64_t k = 0; k < inner; k++) {
            if (floating) array_set_at(out, i * inner + k, array_get_at(a, row * inner + k));
            else array_set_i64_at(out, i * inner + k, array_get_i64_at(a, row * inner + k));
        }
    }
    array_scalars[out] = false;
    return array_value(out);
}
