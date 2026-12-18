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

#include "arrays_internal.h"

static int32_t array_zeros_at(int64_t count);
static int32_t array_ones_at(int64_t count);
static int32_t array_arange_at(double start, double stop, double step, int32_t dtype);
static int32_t array_linspace_at(double start, double stop, int64_t count);
static int32_t array_slice_at(int32_t id, int64_t start, int64_t stop, int64_t step);
static int32_t array_row_at(int32_t id, int64_t row);
static int32_t array_reshape_at(int32_t id, int32_t ndim, int64_t rows, int64_t columns);
static int32_t array_transpose_at(int32_t id);
static void array_shape_text_at(int32_t id, char *out, size_t cap);
static size_t array_format_at(int32_t id, char *out, size_t cap);

/* ------------------------------------------------------------- the columns */

/* `data`, `bases` and `gens` are not static: the collector reads them directly,
 * the way it reads `pyib_set_keys` -- it walks rows rather than holding ids, so
 * going through an accessor per row would buy nothing. A NULL `data` is a dead
 * row, which is the same "is this row live" test the set table uses. */
void **pyib_array_data = NULL;
int32_t *pyib_array_bases = NULL;
uint32_t *pyib_array_gens = NULL;


int32_t *array_dtypes = NULL;
int32_t *array_ndims = NULL;
int64_t (*array_shapes)[PYIB_ARRAY_MAX_NDIM] = NULL;
int64_t (*array_strides)[PYIB_ARRAY_MAX_NDIM] = NULL;
int64_t *array_offsets = NULL;
bool *array_owns = NULL;
/* A NumPy scalar shares the typed 0-D descriptor, but has scalar repr. */
bool *array_scalars = NULL;
/* Doubles as the free-list link while a row is dead, the way the set table uses
 * `used` -- it is the field nothing may read of a released row. */
int32_t *array_links = NULL;

int32_t pyib_next_array_id = 0;
static int32_t array_table_capacity = 0;
static int32_t array_free_head = -1;

/* How this file reports an unrecoverable state. Its own rather than one of
 * `pyib_rt.h`'s `pyib_trap_*`, for two reasons: those name a specific fault
 * where this carries whatever text the caller has, and reaching them would mean
 * including `pyib_rt.h`, which is exactly what keeps this file checkable on its
 * own against numpy. */
void array_fail(const char *message) {
    fprintf(stderr, "pyib: %s\n", message);
    exit(1);
}

/* The same failure, reachable from array_bridge.c so both halves of the array
 * code report the same way. Not one of `pyib_rt.h`'s `pyib_trap_*`: those name
 * a specific fault (a stale id, a stack bound, a `math` domain) and this one
 * carries whatever text the caller has. */
void pyib_array_trap(const char *message) { array_fail(message); }

size_t array_item_size(int32_t dtype) {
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
void validate_shape_capacity(int32_t dtype, int32_t ndim, const int64_t *shape) {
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

int64_t array_size_at(int32_t id) {
    int64_t size = 1;
    for (int32_t axis = 0; axis < array_ndims[id]; axis++) {
        size *= array_shapes[id][axis];
    }
    return size;
}

int32_t array_ndim_at(int32_t id) { return array_ndims[id]; }
int32_t array_dtype_at(int32_t id) { return array_dtypes[id]; }
int64_t array_shape_at_at(int32_t id, int32_t axis) {
    if (axis < 0 || axis >= array_ndims[id]) array_fail("array: axis is out of bounds (unsized object for a 0-D array)");
    return array_shapes[id][axis];
}

/* The array this one is a view of, or -1. `collect.c` marks through this. */
int32_t array_base_of_at(int32_t id) { return array_bases[id]; }

int32_t array_new_shape_at(int32_t dtype, int32_t ndim, const int64_t *shape) {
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

int32_t array_new_at(int32_t dtype, int32_t ndim, int64_t rows, int64_t columns) {
    if (ndim > 2) array_fail("array: use the shape constructor for more than two axes");
    int64_t shape[PYIB_ARRAY_MAX_NDIM] = {rows, columns};
    return array_new_shape_at(dtype, ndim, shape);
}

/* A row sharing `base`'s buffer. The caller sets shape, strides and offset. */
int32_t array_new_view(int32_t base, int32_t ndim) {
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
int32_t array_index(double packed) {
    uint32_t index = pyib_id_index_of(packed);
    if (index >= (uint32_t)pyib_next_array_id
        || pyib_array_gens[index] != pyib_id_gen_of(packed)) {
        array_fail("array: stale id");
    }
    return (int32_t)index;
}

double array_id_of(int32_t id) {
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
int64_t array_element_offset(int32_t id, int64_t index) {
    int64_t offset = array_offsets[id];
    for (int32_t axis = array_ndims[id] - 1; axis >= 0; axis--) {
        int64_t extent = array_shapes[id][axis];
        if (!extent) array_fail("array: cannot access an empty array");
        offset += (index % extent) * array_strides[id][axis];
        index /= extent;
    }
    return offset;
}

double array_get_at(int32_t id, int64_t index) {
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

int64_t array_get_i64_at(int32_t id, int64_t index) {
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

void array_set_at(int32_t id, int64_t index, double value) {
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

void array_set_i64_at(int32_t id, int64_t index, int64_t value) {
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
bool array_is_contiguous(int32_t id) {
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
int32_t array_copy_at(int32_t id) {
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


/* The result shape of `left op right`, or a failure naming both shapes the way
 * numpy names them. v0 broadcasts a size-1 array (and a scalar, which reaches
 * here as one) against any shape, and nothing else. */
/* Trailing-axis broadcasting, including rank zero and empty axes. */
void broadcast_merge(int32_t id, int32_t *ndim, int64_t shape[PYIB_ARRAY_MAX_NDIM]) {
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

int64_t broadcast_index(int32_t id, int32_t ndim, const int64_t shape[PYIB_ARRAY_MAX_NDIM], int64_t flat) {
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

