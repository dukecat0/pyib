#ifndef PYIB_ARRAYS_INTERNAL_H
#define PYIB_ARRAYS_INTERNAL_H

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

#define array_alloc(bytes) malloc(bytes)
#define array_free(pointer) free(pointer)

#define array_data pyib_array_data
#define array_bases pyib_array_bases
#define array_dtypes pyib_array_dtypes
#define array_ndims pyib_array_ndims
#define array_shapes pyib_array_shapes
#define array_strides pyib_array_strides
#define array_offsets pyib_array_offsets
#define array_owns pyib_array_owns
#define array_scalars pyib_array_scalars
#define array_links pyib_array_links

extern int32_t *pyib_array_dtypes;
extern int32_t *pyib_array_ndims;
extern int64_t (*pyib_array_shapes)[PYIB_ARRAY_MAX_NDIM];
extern int64_t (*pyib_array_strides)[PYIB_ARRAY_MAX_NDIM];
extern int64_t *pyib_array_offsets;
extern bool *pyib_array_owns;
extern bool *pyib_array_scalars;
extern int32_t *pyib_array_links;

/* Shared internal array helpers across runtime/numpy/ translation units. */
#define array_fail pyib_arr_fail
#define array_item_size pyib_arr_item_size
#define array_size_at pyib_arr_size_at
#define array_ndim_at pyib_arr_ndim_at
#define array_dtype_at pyib_arr_dtype_at
#define array_shape_at_at pyib_arr_shape_at_at
#define array_new_shape_at pyib_arr_new_shape_at
#define array_new_at pyib_arr_new_at
#define array_new_view pyib_arr_new_view
#define array_index pyib_arr_index
#define array_id_of pyib_arr_id_of
#define array_element_offset pyib_arr_element_offset
#define array_get_at pyib_arr_get_at
#define array_get_i64_at pyib_arr_get_i64_at
#define array_set_at pyib_arr_set_at
#define array_set_i64_at pyib_arr_set_i64_at
#define array_is_contiguous pyib_arr_is_contiguous
#define array_copy_at pyib_arr_copy_at
#define broadcast_merge pyib_arr_broadcast_merge
#define broadcast_index pyib_arr_broadcast_index
#define validate_shape_capacity pyib_arr_validate_shape_capacity
#define operand_f64 pyib_arr_operand_f64

void pyib_arr_fail(const char *message);
size_t pyib_arr_item_size(int32_t dtype);
int64_t pyib_arr_size_at(int32_t id);
int32_t pyib_arr_ndim_at(int32_t id);
int32_t pyib_arr_dtype_at(int32_t id);
int64_t pyib_arr_shape_at_at(int32_t id, int32_t axis);
int32_t pyib_arr_new_shape_at(int32_t dtype, int32_t ndim, const int64_t *shape);
int32_t pyib_arr_new_at(int32_t dtype, int32_t ndim, int64_t rows, int64_t columns);
int32_t pyib_arr_new_view(int32_t base, int32_t ndim);
int32_t pyib_arr_index(double packed);
double pyib_arr_id_of(int32_t id);
int64_t pyib_arr_element_offset(int32_t id, int64_t index);
double pyib_arr_get_at(int32_t id, int64_t index);
int64_t pyib_arr_get_i64_at(int32_t id, int64_t index);
void pyib_arr_set_at(int32_t id, int64_t index, double value);
void pyib_arr_set_i64_at(int32_t id, int64_t index, int64_t value);
bool pyib_arr_is_contiguous(int32_t id);
int32_t pyib_arr_copy_at(int32_t id);
void pyib_arr_broadcast_merge(int32_t id, int32_t *ndim, int64_t shape[PYIB_ARRAY_MAX_NDIM]);
int64_t pyib_arr_broadcast_index(int32_t id, int32_t ndim, const int64_t shape[PYIB_ARRAY_MAX_NDIM], int64_t flat);
void pyib_arr_validate_shape_capacity(int32_t dtype, int32_t ndim, const int64_t *shape);
const double *pyib_arr_operand_f64(int32_t id, int64_t count, void **owned);

#define ARRAY_GATHER(SRC_TYPE, CONVERT)                                            \
    do {                                                                           \
        const SRC_TYPE *source =                                                   \
            (const SRC_TYPE *)array_data[id] + array_offsets[id];                  \
        if (array_ndims[id] == 1) {                                                \
            int64_t step = array_strides[id][0];                                   \
            if (step == 1) {                                                       \
                for (int64_t i = 0; i < count; i++) {                              \
                    SRC_TYPE v = source[i];                                        \
                    buffer[i] = (CONVERT);                                         \
                }                                                                  \
            } else {                                                               \
                for (int64_t i = 0; i < count; i++) {                              \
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

static inline double array_value(int32_t id) { return array_id_of(id); }
static inline bool array_is_dense(int32_t id) { return array_is_contiguous(id); }

static inline bool dtype_float(int32_t dtype) {
    return dtype == PYIB_DTYPE_F64 || dtype == PYIB_DTYPE_F16 || dtype == PYIB_DTYPE_F32;
}

static inline bool dtype_single(int32_t dtype) {
    return dtype == PYIB_DTYPE_F16 || dtype == PYIB_DTYPE_F32;
}

static inline int32_t promote(int32_t left, int32_t right) {
    if (left == PYIB_DTYPE_F64 || right == PYIB_DTYPE_F64) return PYIB_DTYPE_F64;
    if ((dtype_single(left) && right == PYIB_DTYPE_I64) ||
        (dtype_single(right) && left == PYIB_DTYPE_I64)) return PYIB_DTYPE_F64;
    if (left == PYIB_DTYPE_F32 || right == PYIB_DTYPE_F32) return PYIB_DTYPE_F32;
    if (left == PYIB_DTYPE_F16 || right == PYIB_DTYPE_F16) return PYIB_DTYPE_F16;
    if (left == PYIB_DTYPE_I64 || right == PYIB_DTYPE_I64) return PYIB_DTYPE_I64;
    if (left == PYIB_DTYPE_I8 || right == PYIB_DTYPE_I8) return PYIB_DTYPE_I8;
    return PYIB_DTYPE_BOOL;
}

static inline bool same_kind_cast(int32_t from, int32_t to) {
    if (from == to) return true;
    if (dtype_float(to)) return true;
    return !dtype_float(from) && to != PYIB_DTYPE_BOOL;
}

#endif /* PYIB_ARRAYS_INTERNAL_H */
