/* NumPy reductions, axis reductions, concatenate/stack joins and matmul. */
#include "arrays_internal.h"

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

double pyib_array_sum(double id) { return array_sum_at(array_index(id)); }
double pyib_array_mean(double id) { return array_mean_at(array_index(id)); }

double pyib_array_extreme(double id, bool want_max) {
    return array_extreme_at(array_index(id), want_max);
}

bool pyib_array_is_truthy(double id) { return array_is_truthy_at(array_index(id)); }
bool pyib_array_any(double id) { return array_any_at(array_index(id)); }
bool pyib_array_all(double id) { return array_all_at(array_index(id)); }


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

