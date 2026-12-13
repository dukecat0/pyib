/* runtime/arrays.h -- the array table's interface.
 *
 * Its own header rather than lines in `pyib_rt.h` for the reason `pool.h` and
 * `pyib_id.h` are their own, plus one specific to this table: `arrays.c`
 * includes nothing but this and `pyib_id.h`, which is what lets
 * `tests/fuzz_numpy_arrays.py` compile it with a small driver and check it
 * against numpy with no runtime linked at all. `pyib_rt.h` includes this file,
 * so every other runtime source still sees the declarations, and
 * `src/runtime_api.rs` mirrors them -- which is what makes a function declared
 * there and missing here a link error during `cargo build` rather than a
 * miscompile found later.
 *
 * IDS. An array is named the way every other table names a row: a packed
 * `{index, generation}` double, so a stale id trips its generation check
 * instead of reading whatever occupies the row now.
 */

#ifndef PYIB_ARRAYS_H
#define PYIB_ARRAYS_H

#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>

/* NumPy 2 supports at most 64 dimensions; rank zero is a scalar shape. */
#define PYIB_ARRAY_MAX_NDIM 64

/* Stable dtype codes. Promotion is an explicit type rule in arrays.c;
 * float16 and int8 have genuine two-byte and one-byte numeric buffers. */
#define PYIB_DTYPE_F64 0
#define PYIB_DTYPE_I64 1
#define PYIB_DTYPE_BOOL 2
#define PYIB_DTYPE_F16 3
#define PYIB_DTYPE_I8 4
/* float32: four-byte buffers, arithmetic rounded to single precision at each
 * operation, as NumPy's float32 loops do. */
#define PYIB_DTYPE_F32 5

/* Binary operators. The comparisons are the run `PYIB_OP_EQ`..`PYIB_OP_GE`,
 * so one range test tells the result-dtype rule which group an operator is
 * in; `maximum` and `minimum` come after them and are arithmetic. */
#define PYIB_OP_ADD 0
#define PYIB_OP_SUB 1
#define PYIB_OP_MUL 2
#define PYIB_OP_TRUEDIV 3
#define PYIB_OP_FLOORDIV 4
#define PYIB_OP_POW 5
#define PYIB_OP_EQ 6
#define PYIB_OP_NE 7
#define PYIB_OP_LT 8
#define PYIB_OP_LE 9
#define PYIB_OP_GT 10
#define PYIB_OP_GE 11
#define PYIB_OP_MAXIMUM 12
#define PYIB_OP_MINIMUM 13
/* `%` / np.remainder / np.mod: Python's modulo, the sign of the divisor. */
#define PYIB_OP_MOD 14
/* `&`, `|`, `^` (np.bitwise_and/or/xor): bool and integer dtypes only. */
#define PYIB_OP_AND 15
#define PYIB_OP_OR 16
#define PYIB_OP_XOR 17

enum PyibArrayUnaryOp {
#define NUMPY_UNARY_OP(symbol, code, name, policy, real, integral) PYIB_UNARY_##symbol = code,
#define NUMPY_UNARY_ALIAS(name, symbol)
#include "numpy_unary.def"
#undef NUMPY_UNARY_OP
#undef NUMPY_UNARY_ALIAS
    PYIB_UNARY_COUNT
};

/* The columns the collector walks. A NULL `data` is a dead row; `bases[id]` is
 * the row whose buffer this one borrows, or -1. */
extern void **pyib_array_data;
extern int32_t *pyib_array_bases;
extern uint32_t *pyib_array_gens;
extern int32_t pyib_next_array_id;

/* THE ABI. Every id below is a packed `{index, generation}` double and so is
 * every count, because that is what generated code has in hand at a call site --
 * the convention pyib_rt.h's header comment states. The implementation inside
 * arrays.c works in row indices and `int64_t` extents; `array_index` is the one
 * conversion, and where a stale id is caught. */

/* Report an unrecoverable array fault: a line on stderr and exit(1). */
void pyib_array_trap(const char *message);

double pyib_array_new(int32_t dtype, int32_t ndim, double rows, double columns);
double pyib_array_stride_at(double id, int32_t axis);
double pyib_array_itemsize(double id);
int32_t pyib_array_promote_dtype(int32_t left, int32_t right);
double pyib_array_matmul(double left, double right, double out, int32_t dtype, int32_t casting);
double pyib_array_scale_add(double source, double scale, double addend);
double pyib_array_new_shape(int32_t dtype, int32_t ndim, const int64_t *shape);
double pyib_array_reshape_shape(double id, int32_t ndim, const int64_t *shape);
double pyib_array_index_tuple(double id, int32_t count, const int64_t *indices);
size_t pyib_array_format_ndim(int32_t dtype, const void *values, int32_t ndim, const int64_t *shape, char *out, size_t cap);
size_t pyib_array_format_repr(int32_t dtype, const void *values, int32_t ndim, const int64_t *shape,
                              const char *dtype_name, bool implied, char *out, size_t cap);
double pyib_array_zeros(double count);
double pyib_array_ones(double count);
double pyib_array_arange(double start, double stop, double step, int32_t dtype);
double pyib_array_linspace(double start, double stop, double count);
double pyib_array_copy(double id);
/* Exact C-order bytes, including integer precision and floating bit patterns. */
void pyib_array_copy_to_buffer(double id, void *destination, size_t bytes);
/* NumPy-facing array-like coercion, implemented by array_bridge.c. */
double pyib_numpy_astype(double value, double dtype, int32_t tag);
double pyib_numpy_array_operand(double value, int32_t tag);
double pyib_array_cast(double id, int32_t dtype);
/* Opt-in fast math (compile-time PYIB_FAST_MATH=1): float64 np.exp may use
 * the platform's vector exp, within one ulp of libm rather than bit-equal. */
void pyib_numpy_set_fast_math(bool enabled);
/* np.load of one .npy file; *status 1 = cannot read (OSError), 2 = not a
 * well-formed .npy file (ValueError). The bridge form takes a str/Path id. */
double pyib_array_load_npy(const char *path, int32_t *status);
void *pyib_array_buffer(double packed);
/* safetensors.numpy.load_file: a dict of name -> array; *status as np.load. */
double pyib_safetensors_load(double path, int32_t *status);
double pyib_numpy_load(double path, int32_t *status);
double pyib_array_unary_into(double id, int32_t op, double out, double where);
double pyib_numpy_unary(double value, int32_t tag, int32_t op,
                        double out, int32_t out_tag, double where, int32_t where_tag);
double pyib_numpy_array(double value, int32_t tag, double dtype, int32_t dtype_tag);
double pyib_numpy_full(double shape, int32_t shape_tag, double fill,
                       double dtype, int32_t dtype_tag);
double pyib_numpy_reshape(double id, double shape, int32_t tag);
double pyib_array_scalar_value(double id);
double pyib_array_item_value(double id);
double pyib_array_scalar_copy(double id);
double pyib_array_scalar_element(double id, double index);
double pyib_array_element_number(double id, double index);
/* One part of a basic index, as `pyib_array_basic_index` reads it. The
 * bridge has already expanded an Ellipsis into whole slices. */
#define PYIB_INDEX_INTEGER 0
#define PYIB_INDEX_SLICE 1
#define PYIB_INDEX_ELLIPSIS 2
#define PYIB_INDEX_NEWAXIS 3
double pyib_array_basic_index(double id, int32_t count, const uint8_t *kind, const int64_t *start,
                              const int64_t *stop, const int64_t *step, const uint8_t *omitted);
double pyib_numpy_scalar_number(double value, int32_t tag);
double pyib_numpy_scalar_index(double id, double index, int32_t tag);
double pyib_numpy_index_parts(double id, int32_t id_tag, int32_t count, const uint8_t *slices,
                              const double *values, const int32_t *tags);
double pyib_array_index_key(double id, double key, int32_t key_tag);
void pyib_numpy_scalar_set(double id, double index, int32_t tag, double value, int32_t value_tag);
double pyib_numpy_binop_scalar(double array, double value, int32_t tag, int32_t op, bool left);
void pyib_numpy_scalar_index_check(double id, bool store, int32_t *status, double *message);
double pyib_value_array_compare(double left, int32_t left_tag, double right, int32_t right_tag,
                                int32_t op, int32_t *status, double *message);
int32_t pyib_array_scalar_text(double id, bool repr, char *out, int32_t cap);
bool pyib_array_is_scalar(double id);

/* Views. Each shares the base's buffer, so a write through one is visible
 * through the other -- which is why the collector marks base through view. */
double pyib_array_slice(double id, double start, double stop, double step);
double pyib_array_row(double id, double row);
double pyib_array_reshape(double id, int32_t ndim, double rows, double columns);
double pyib_array_transpose(double id);

double pyib_array_reduce(double id, int32_t op, int32_t axis_count, const int64_t *axes, bool keepdims, int32_t dtype, double out);
double pyib_numpy_reduce(double value, int32_t tag, int32_t op, double axis, int32_t axis_tag, double keepdims, int32_t keepdims_tag, double dtype, int32_t dtype_tag, double out, int32_t out_tag);
double pyib_numpy_arg_reduce(double value, int32_t tag, int32_t want_max, double axis, int32_t axis_tag, double keepdims, int32_t keepdims_tag);
double pyib_numpy_where(double condition, int32_t condition_tag, double x, int32_t x_tag, double y, int32_t y_tag);
double pyib_numpy_tril(double value, int32_t tag, double k, int32_t k_tag);
double pyib_numpy_triu(double value, int32_t tag, double k, int32_t k_tag);
double pyib_numpy_invert(double value, int32_t tag);
double pyib_numpy_logical(double left, int32_t left_tag, double right, int32_t right_tag, int32_t op);
double pyib_numpy_std(double value, int32_t tag, double axis, int32_t axis_tag, double ddof, int32_t ddof_tag, double keepdims, int32_t keepdims_tag);
double pyib_numpy_full_value(double shape, int32_t shape_tag, double fill, int32_t fill_tag,
                             double dtype, int32_t dtype_tag);
double pyib_numpy_full_like(double value, int32_t tag, double fill, int32_t fill_tag,
                            double dtype, int32_t dtype_tag);
double pyib_numpy_transpose(double value, int32_t tag, double axes, int32_t axes_tag);
double pyib_numpy_swapaxes(double value, int32_t tag, double first, int32_t first_tag,
                           double second, int32_t second_tag);
double pyib_numpy_expand_dims(double value, int32_t tag, double axis, int32_t axis_tag);
double pyib_numpy_squeeze(double value, int32_t tag, double axis, int32_t axis_tag);
double pyib_numpy_broadcast_to(double value, int32_t tag, double target, int32_t target_tag);
double pyib_numpy_isclose(double left, int32_t left_tag, double right, int32_t right_tag,
                          double rtol, int32_t rtol_tag, double atol, int32_t atol_tag,
                          double equal_nan, int32_t equal_nan_tag, int32_t all);
double pyib_numpy_split(double value, int32_t tag, double sections, int32_t sections_tag,
                        double axis, int32_t axis_tag);
double pyib_numpy_var(double value, int32_t tag, double axis, int32_t axis_tag, double ddof, int32_t ddof_tag, double keepdims, int32_t keepdims_tag);
double pyib_array_binop(double left, double right, int32_t op);
double pyib_array_arg_reduce(double packed, bool want_max, bool axis_given, int64_t axis, bool keepdims);
double pyib_array_where(double condition, double x, double y, int32_t dtype);
double pyib_array_tril(double packed, int64_t k);
double pyib_array_triu(double packed, int64_t k);
double pyib_array_permute(double packed, const int64_t *perm);
double pyib_array_axis_slice(double packed, int32_t axis, int64_t start, int64_t stop);
double pyib_array_strided_view(double packed, int32_t ndim, const int64_t *shape, const int64_t *strides);
double pyib_array_isclose(double left, double right, bool weak_left, bool weak_right,
                          double rtol, double atol, bool equal_nan, bool all);
double pyib_array_argsort(double packed, bool axis_given, int64_t axis);
double pyib_numpy_argsort(double value, int32_t tag, double axis, int32_t axis_tag);
double pyib_numpy_index_operand(double value, int32_t tag, int32_t *out_tag);
double pyib_array_round(double packed, int64_t decimals);
double pyib_array_fancy_index(double packed, double index_packed, char *error, size_t error_size);
double pyib_numpy_fancy_index(double value, double index, int32_t index_tag, int32_t *status, double *message);
double pyib_array_tolist(double id, int32_t *out_tag);
double pyib_numpy_round(double value, int32_t tag, double decimals, int32_t decimals_tag);
/* axis=MAX_NDIM means flatten for concatenate; dtype=-1 means infer.
 * casting codes: no, equiv, safe, same_kind, unsafe. Inputs are packed ids. */
double pyib_array_join(int32_t count, const double *inputs, int32_t axis, bool stack, int32_t dtype, double out, int32_t casting);
double pyib_numpy_join(double values, int32_t tag, bool stack, double axis, int32_t axis_tag, double out, int32_t out_tag, double dtype, int32_t dtype_tag, double casting, int32_t casting_tag);
double pyib_array_binary_into(double left, double right, int32_t op, double out, double mask);
double pyib_numpy_binary(double left, int32_t left_tag, double right, int32_t right_tag, int32_t op, double out, int32_t out_tag, double mask, int32_t mask_tag);
double pyib_numpy_inplace(double left, int32_t left_tag, double right, int32_t right_tag, int32_t op);
double pyib_array_unary(double id, int32_t op);
double pyib_array_get(double id, double index);
void pyib_array_set(double id, double index, double value);
void pyib_array_set_scalar(double id, double index, double scalar);
void pyib_numpy_set_element(double id, double index, double value, int32_t tag);
double pyib_array_size(double id);
int32_t pyib_array_ndim(double id);
int32_t pyib_array_dtype(double id);
double pyib_array_shape_at(double id, int32_t axis);
double pyib_array_sum(double id);
double pyib_array_mean(double id);
double pyib_array_extreme(double id, bool want_max);
bool pyib_array_is_truthy(double id);
/* `a.any()` / `a.all()`. Empty is False for `any` and True for `all`, which is
 * numpy's rule and the one a disjunction and a conjunction each give. */
bool pyib_array_any(double id);
bool pyib_array_all(double id);
void pyib_array_shape_text(double id, char *out, int32_t cap);

/* Takes a packed id, like every other table's release -- that is what a region
 * logs and what the collector sweeps with. */
double pyib_array_id_of(int32_t row);
void pyib_array_release(double packed);
void pyib_array_free_all(void);

/* Printing -- runtime/array_format.c builds the cells; `pyib_array_format`
 * gathers a view's elements (they are not adjacent) and dispatches on dtype.
 * Both return the length the full text needs, like `snprintf`, and write at
 * most `cap` bytes including the NUL. */
int pyib_array_format_half(char *out, size_t cap, double value, int precision, bool exponential);
/* narrow: 1 = float16, 2 = float32 (round-trip measured in that type). */
int pyib_array_format_narrow(char *out, size_t cap, double value, int precision, bool exponential,
                             int narrow);
size_t pyib_array_format_scratch(size_t count);
size_t pyib_array_format_f64(const double *values, size_t count, void *scratch,
                             char *out, size_t cap);
size_t pyib_array_format_i64(const int64_t *values, size_t count, void *scratch,
                             char *out, size_t cap);
size_t pyib_array_format_bool(const uint8_t *values, size_t count, void *scratch,
                              char *out, size_t cap);
size_t pyib_array_format_shaped(int32_t dtype, const void *values, int64_t rows,
                                int64_t columns, void *scratch, char *out, size_t cap);
/* The array's text, `snprintf`-style: at most `cap` bytes including the NUL,
 * returning the length the full text needs. `print.c` sizes with one call and
 * fills with a second, so an array renders the same in `print(a)`, `str(a)`,
 * an f-string and inside a list. */
int32_t pyib_array_text(double id, char *out, int32_t cap);
/* `repr(a)` of an array with at least one dimension: `array([...])`, with a
 * `dtype=` suffix unless NumPy implies it. */
int32_t pyib_array_repr_text(double id, char *out, int32_t cap);

#endif /* PYIB_ARRAYS_H */
