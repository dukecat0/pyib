/* NumPy argmax/argmin, where, tril/triu, permute, isclose, argsort, round and fancy indexing. */
#include "arrays_internal.h"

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
