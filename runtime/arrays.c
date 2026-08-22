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
 * buffer, a dtype, up to two dimensions of shape and stride, an offset into the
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
 * DTYPES, AND WHY THERE ARE THREE. pyib has one number type; numpy's dtype is
 * visible in the first line of output -- `np.array([1, 2, 3])` prints `[1 2 3]`
 * and `np.zeros(3)` prints `[0. 0. 0.]` -- so a float64-only subset would be
 * wrong on the most common call there is. int64 and float64 both exist, and
 * bool exists because a comparison returns one. The buffer holds the real type,
 * so an int64 element is a true 64-bit integer and wraps as numpy's does; the
 * limit is at the boundary, where extracting an element yields a pyib number,
 * which is a double.
 */

#include <math.h>
#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>

#include "arrays.h"
#include "pyib_id.h"

/* The collector's allocation counter, declared here rather than reached through
 * pyib_rt.h so this file keeps compiling on its own for the numpy checks. */
extern int32_t pyib_gc_allocated;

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
    case PYIB_DTYPE_BOOL:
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
        array_links = realloc(array_links, (size_t)capacity * sizeof(int32_t));
        array_table_capacity = capacity;
    }
    pyib_array_gens[id] = 0;
    pyib_next_array_id = id + 1;
    /* Counted like every other allocation, or a program that allocates nothing
     * but arrays never reaches the threshold and never collects. */
    pyib_gc_allocated++;
    return id;
}

static int32_t array_take_row(void) {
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
static void array_fill_contiguous_strides(int32_t id) {
    int32_t ndim = array_ndims[id];
    int64_t stride = 1;
    for (int32_t axis = ndim - 1; axis >= 0; axis--) {
        array_strides[id][axis] = stride;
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
static int64_t array_shape_at_at(int32_t id, int32_t axis) { return array_shapes[id][axis]; }

/* The array this one is a view of, or -1. `collect.c` marks through this. */
int32_t array_base_of_at(int32_t id) { return array_bases[id]; }

static int32_t array_new_at(int32_t dtype, int32_t ndim, int64_t rows, int64_t columns) {
    if (ndim < 1 || ndim > PYIB_ARRAY_MAX_NDIM) {
        array_fail("array: only 1 and 2 dimensions are supported");
    }
    int32_t id = array_take_row();
    array_dtypes[id] = dtype;
    array_ndims[id] = ndim;
    array_shapes[id][0] = rows;
    array_shapes[id][1] = ndim > 1 ? columns : 0;
    array_offsets[id] = 0;
    array_bases[id] = -1;
    array_owns[id] = true;
    array_fill_contiguous_strides(id);

    int64_t size = array_size_at(id);
    size_t bytes = (size_t)size * array_item_size(dtype);
    /* `malloc(0)` may return NULL, which `array_data == NULL` uses as "released".
     * One byte keeps an empty array distinguishable from a dead row. */
    array_data[id] = array_alloc(bytes == 0 ? 1 : bytes);
    if (array_data[id] == NULL) {
        array_fail("array: out of memory");
    }
    return id;
}

/* A row sharing `base`'s buffer. The caller sets shape, strides and offset. */
static int32_t array_new_view(int32_t base, int32_t ndim) {
    int32_t id = array_take_row();
    array_dtypes[id] = array_dtypes[base];
    array_ndims[id] = ndim;
    array_shapes[id][0] = 0;
    array_shapes[id][1] = 0;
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
    if (array_ndims[id] == 1) {
        return array_offsets[id] + index * array_strides[id][0];
    }
    int64_t columns = array_shapes[id][1];
    int64_t row = columns == 0 ? 0 : index / columns;
    int64_t column = columns == 0 ? 0 : index % columns;
    return array_offsets[id] + row * array_strides[id][0]
           + column * array_strides[id][1];
}

static double array_get_at(int32_t id, int64_t index) {
    int64_t at = array_element_offset(id, index);
    switch (array_dtypes[id]) {
    case PYIB_DTYPE_F64:
        return ((const double *)array_data[id])[at];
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
        return (int64_t)((const double *)array_data[id])[at];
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
    case PYIB_DTYPE_I64:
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
 * the dtype rather than this deriving it from the doubles. */
static int32_t array_arange_at(double start, double stop, double step, int32_t dtype) {
    if (step == 0.0) {
        array_fail("arange: step cannot be zero");
    }
    double span = (stop - start) / step;
    int64_t count = span <= 0 ? 0 : (int64_t)ceil(span);
    int32_t id = array_new_at(dtype, 1, count, 0);
    for (int64_t i = 0; i < count; i++) {
        array_set_at(id, i, start + (double)i * step);
    }
    return id;
}

/* `np.linspace`, including the part that matters: the last element is assigned
 * `stop` rather than computed, so `linspace(0, 1, 5)[4]` is exactly 1.0 and not
 * whatever four additions of 0.25 produce. numpy does the same and a
 * differential test sees the difference. */
static int32_t array_linspace_at(double start, double stop, int64_t count) {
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
    if (array_ndims[id] != 1) {
        array_fail("array: slicing is 1-D only");
    }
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

    int32_t view = array_new_view(id, 1);
    array_shapes[view][0] = count;
    array_strides[view][0] = array_strides[id][0] * step;
    array_offsets[view] = array_offsets[id] + start * array_strides[id][0];
    return view;
}

/* One row of a 2-D array: `grid[1]` is a 1-D view, so writing through it
 * writes into `grid`. */
static int32_t array_row_at(int32_t id, int64_t row) {
    if (array_ndims[id] != 2) {
        array_fail("array: row indexing needs 2 dimensions");
    }
    int32_t view = array_new_view(id, 1);
    array_shapes[view][0] = array_shapes[id][1];
    array_strides[view][0] = array_strides[id][1];
    array_offsets[view] = array_offsets[id] + row * array_strides[id][0];
    return view;
}

/* Whether the elements sit adjacent in the buffer in flat order, which is what
 * makes a reshape expressible as a stride rebuild rather than a copy. */
static bool array_is_contiguous(int32_t id) {
    int64_t expected = 1;
    for (int32_t axis = array_ndims[id] - 1; axis >= 0; axis--) {
        if (array_strides[id][axis] != expected) {
            return false;
        }
        expected *= array_shapes[id][axis];
    }
    return true;
}

/* `reshape` is a view when the array is contiguous and a *copy* when it is not,
 * which is numpy's rule rather than a shortcut: `a[::2].reshape(3, 2)` cannot
 * be described by strides, so numpy gathers it, and the result aliases nothing.
 * Refusing the case instead would diverge from numpy on ordinary code; copying
 * matches it, including the part where a write to the result is not seen by the
 * source. */
static int32_t array_reshape_at(int32_t id, int32_t ndim, int64_t rows, int64_t columns) {
    int64_t size = array_size_at(id);
    int64_t wanted = ndim == 1 ? rows : rows * columns;
    if (wanted != size) {
        array_fail("array: cannot reshape, sizes differ");
    }
    if (!array_is_contiguous(id)) {
        int32_t gathered = array_copy_at(id);
        int32_t reshaped = array_reshape_at(gathered, ndim, rows, columns);
        /* The gathered copy is now reachable only through the reshape, which
         * borrows its buffer -- so the reshape must own it, and the row that
         * allocated it must not free it a second time. */
        array_owns[reshaped] = true;
        array_owns[gathered] = false;
        array_bases[reshaped] = -1;
        return reshaped;
    }
    int32_t view = array_new_view(id, ndim);
    array_shapes[view][0] = rows;
    array_shapes[view][1] = ndim > 1 ? columns : 0;
    array_offsets[view] = array_offsets[id];
    array_fill_contiguous_strides(view);
    return view;
}

/* `.T`: the same buffer read with its axes swapped. */
static int32_t array_transpose_at(int32_t id) {
    int32_t ndim = array_ndims[id];
    int32_t view = array_new_view(id, ndim);
    array_offsets[view] = array_offsets[id];
    if (ndim == 1) {
        array_shapes[view][0] = array_shapes[id][0];
        array_strides[view][0] = array_strides[id][0];
        return view;
    }
    array_shapes[view][0] = array_shapes[id][1];
    array_shapes[view][1] = array_shapes[id][0];
    array_strides[view][0] = array_strides[id][1];
    array_strides[view][1] = array_strides[id][0];
    return view;
}

/* A contiguous array with the same shape, dtype and values. */
static int32_t array_copy_at(int32_t id) {
    int32_t out = array_new_at(array_dtypes[id], array_ndims[id], array_shapes[id][0],
                                 array_shapes[id][1]);
    int64_t size = array_size_at(id);
    for (int64_t i = 0; i < size; i++) {
        if (array_dtypes[id] == PYIB_DTYPE_F64) {
            array_set_at(out, i, array_get_at(id, i));
        } else {
            array_set_i64_at(out, i, array_get_i64_at(id, i));
        }
    }
    return out;
}

/* ------------------------------------------------------ elementwise ops */

/* numpy's promotion, for the three dtypes here: bool loses to int64, which
 * loses to float64. True division and the float ufuncs always give float64,
 * and a comparison always gives bool -- both are the operator's rule rather
 * than the operands', so they are decided at the call below.
 *
 * Two bools under an arithmetic operator are *not* promoted, because numpy does
 * something else entirely there: `+` is logical or and `*` is logical and, both
 * staying bool; `-` raises `TypeError`; and `//` and `**` produce **int8**, a
 * dtype this file does not have. Four rules, none of them promotion. STDLIB.md
 * says an error naming the case beats a plausible wrong answer, so this refuses
 * it. A bool against a number is ordinary promotion and works. */
static int32_t promote(int32_t left, int32_t right) {
    if (left == PYIB_DTYPE_F64 || right == PYIB_DTYPE_F64) {
        return PYIB_DTYPE_F64;
    }
    if (left == PYIB_DTYPE_I64 || right == PYIB_DTYPE_I64) {
        return PYIB_DTYPE_I64;
    }
    array_fail("array: arithmetic between two bool arrays is not supported");
    return PYIB_DTYPE_BOOL;
}

static bool op_is_comparison(int32_t op) { return op >= PYIB_OP_EQ; }

/* Python's floor division, which is numpy's: toward negative infinity, not
 * toward zero as C's `/` truncates. */
static int64_t floor_div_i64(int64_t a, int64_t b) {
    if (b == 0) {
        array_fail("integer division or modulo by zero");
    }
    int64_t quotient = a / b;
    if ((a % b != 0) && ((a < 0) != (b < 0))) {
        quotient--;
    }
    return quotient;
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
        return floor(a / b);
    case PYIB_OP_POW:
        return pow(a, b);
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
    case PYIB_OP_POW: {
        if (b < 0) {
            /* numpy raises here rather than returning a float, because the
             * result dtype is fixed before the values are seen. */
            array_fail("Integers to negative integer powers are not allowed.");
        }
        int64_t result = 1;
        for (int64_t i = 0; i < b; i++) {
            result = (int64_t)((uint64_t)result * (uint64_t)a);
        }
        return result;
    }
    default:
        array_fail("array: unknown elementwise operator");
        return 0;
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
static void broadcast_shape(int32_t left, int32_t right, int32_t *ndim, int64_t *rows,
                            int64_t *columns) {
    int64_t left_size = array_size_at(left);
    int64_t right_size = array_size_at(right);
    int32_t wider = left_size >= right_size ? left : right;
    bool compatible = left_size == right_size || left_size == 1 || right_size == 1;
    if (compatible && left_size == right_size) {
        compatible = array_ndims[left] == array_ndims[right]
                     && array_shapes[left][0] == array_shapes[right][0]
                     && array_shapes[left][1] == array_shapes[right][1];
    }
    if (!compatible) {
        char message[128];
        char left_text[32];
        char right_text[32];
        array_shape_text_at(left, left_text, sizeof left_text);
        array_shape_text_at(right, right_text, sizeof right_text);
        /* numpy's wording, trailing space included. */
        snprintf(message, sizeof message,
                 "operands could not be broadcast together with shapes %s %s ",
                 left_text, right_text);
        array_fail(message);
    }
    *ndim = array_ndims[wider];
    *rows = array_shapes[wider][0];
    *columns = array_shapes[wider][1];
}

static int32_t array_binop_at(int32_t left, int32_t right, int32_t op) {
    int32_t ndim = 0;
    int64_t rows = 0;
    int64_t columns = 0;
    broadcast_shape(left, right, &ndim, &rows, &columns);

    int32_t dtype;
    if (op_is_comparison(op)) {
        dtype = PYIB_DTYPE_BOOL;
    } else if (op == PYIB_OP_TRUEDIV) {
        dtype = PYIB_DTYPE_F64;
    } else {
        dtype = promote(array_dtypes[left], array_dtypes[right]);
    }

    int32_t out = array_new_at(dtype, ndim, rows, columns);
    int64_t size = array_size_at(out);
    int64_t left_size = array_size_at(left);
    int64_t right_size = array_size_at(right);

    for (int64_t i = 0; i < size; i++) {
        int64_t a_at = left_size == 1 ? 0 : i;
        int64_t b_at = right_size == 1 ? 0 : i;
        if (dtype == PYIB_DTYPE_BOOL) {
            bool value = apply_compare(op, array_get_at(left, a_at),
                                       array_get_at(right, b_at));
            array_set_i64_at(out, i, value ? 1 : 0);
        } else if (dtype == PYIB_DTYPE_I64) {
            array_set_i64_at(out, i,
                               apply_i64(op, array_get_i64_at(left, a_at),
                                         array_get_i64_at(right, b_at)));
        } else {
            array_set_at(out, i,
                           apply_f64(op, array_get_at(left, a_at),
                                     array_get_at(right, b_at)));
        }
    }
    return out;
}

static int32_t array_unary_at(int32_t id, int32_t op) {
    /* `-x` keeps the dtype and `abs` keeps the kind; every other unary here is a
     * float ufunc, which gives float64 whatever it was handed. numpy refuses
     * `-x` on a bool array (`TypeError`), so this does too rather than picking
     * an integer width it does not have. */
    int32_t dtype = op == PYIB_UNARY_NEG ? array_dtypes[id] : PYIB_DTYPE_F64;
    if (op == PYIB_UNARY_ABS) {
        dtype = array_dtypes[id] == PYIB_DTYPE_F64 ? PYIB_DTYPE_F64 : PYIB_DTYPE_I64;
    }
    if (array_dtypes[id] == PYIB_DTYPE_BOOL && (op == PYIB_UNARY_NEG || op == PYIB_UNARY_ABS)) {
        array_fail("array: the unary operators are not supported on a bool array");
    }
    int32_t out = array_new_at(dtype, array_ndims[id], array_shapes[id][0],
                                 array_shapes[id][1]);
    int64_t size = array_size_at(out);
    for (int64_t i = 0; i < size; i++) {
        if (dtype == PYIB_DTYPE_I64) {
            int64_t value = array_get_i64_at(id, i);
            array_set_i64_at(out, i,
                               op == PYIB_UNARY_NEG ? (int64_t)(0 - (uint64_t)value)
                                                    : (value < 0 ? -value : value));
            continue;
        }
        double value = array_get_at(id, i);
        switch (op) {
        case PYIB_UNARY_NEG:
            value = -value;
            break;
        case PYIB_UNARY_ABS:
            value = fabs(value);
            break;
        case PYIB_UNARY_SQRT:
            value = sqrt(value);
            break;
        case PYIB_UNARY_EXP:
            value = exp(value);
            break;
        default:
            array_fail("array: unknown unary operator");
        }
        array_set_at(out, i, value);
    }
    return out;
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

static double pairwise_sum(int32_t id, int64_t start, int64_t count) {
    if (count < 8) {
        double total = 0.0;
        for (int64_t i = 0; i < count; i++) {
            total += array_get_at(id, start + i);
        }
        return total;
    }
    if (count <= PYIB_PW_BLOCKSIZE) {
        double r[8];
        for (int64_t lane = 0; lane < 8; lane++) {
            r[lane] = array_get_at(id, start + lane);
        }
        int64_t i = 8;
        for (; i < count - (count % 8); i += 8) {
            for (int64_t lane = 0; lane < 8; lane++) {
                r[lane] += array_get_at(id, start + i + lane);
            }
        }
        double total = ((r[0] + r[1]) + (r[2] + r[3])) + ((r[4] + r[5]) + (r[6] + r[7]));
        for (; i < count; i++) {
            total += array_get_at(id, start + i);
        }
        return total;
    }
    int64_t half = count / 2;
    half -= half % 8;
    return pairwise_sum(id, start, half) + pairwise_sum(id, start + half, count - half);
}

static double array_sum_at(int32_t id) {
    int64_t size = array_size_at(id);
    if (array_dtypes[id] != PYIB_DTYPE_F64) {
        /* An integer sum is exact in any order, so it needs no blocking -- and
         * numpy's integer reduction is a plain loop for the same reason. */
        int64_t total = 0;
        for (int64_t i = 0; i < size; i++) {
            total = (int64_t)((uint64_t)total + (uint64_t)array_get_i64_at(id, i));
        }
        return (double)total;
    }
    return pairwise_sum(id, 0, size);
}

static double array_mean_at(int32_t id) {
    int64_t size = array_size_at(id);
    if (size == 0) {
        return NAN;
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
    if (array_ndims[id] == 1) {
        snprintf(out, cap, "(%lld,)", (long long)array_shapes[id][0]);
    } else {
        snprintf(out, cap, "(%lld, %lld)", (long long)array_shapes[id][0],
                 (long long)array_shapes[id][1]);
    }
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

    void *values = array_alloc((size_t)(size == 0 ? 1 : size)
                               * array_item_size(dtype));
    void *scratch = array_alloc(pyib_array_format_scratch((size_t)size) + 1);
    if (values == NULL || scratch == NULL) {
        array_fail("array: out of memory while printing");
    }
    for (int64_t i = 0; i < size; i++) {
        switch (dtype) {
        case PYIB_DTYPE_F64:
            ((double *)values)[i] = array_get_at(id, i);
            break;
        case PYIB_DTYPE_I64:
            ((int64_t *)values)[i] = array_get_i64_at(id, i);
            break;
        default:
            ((uint8_t *)values)[i] = array_get_i64_at(id, i) != 0 ? 1 : 0;
            break;
        }
    }
    size_t needed = pyib_array_format_shaped(dtype, values, rows, columns, scratch, out,
                                             cap);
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
