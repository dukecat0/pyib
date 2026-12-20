/* Native immutable integer heap; no CPython dependency. */
#ifndef PYIB_BIGINT_H
#define PYIB_BIGINT_H
#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>
#ifdef __cplusplus
extern "C" {
#endif
/* Module lifecycle: init discards the prior module's table, as does shutdown. */
void pyib_bigint_init(void);
void pyib_bigint_shutdown(void);
/* Signed ASCII decimal, explicit length, no whitespace or embedded NUL. */
double pyib_bigint_from_decimal(const char *text, int32_t length);
double pyib_bigint_to_string(double handle);
/* Release ignores stale/dead handles, but ordinary access always validates. */
void pyib_bigint_release(double handle);
void pyib_bigint_gc_begin(void);
void pyib_bigint_gc_mark(double handle);
int32_t pyib_bigint_gc_sweep(void);
int32_t pyib_bigint_live_count(void);
int32_t pyib_bigint_capacity(void);
size_t pyib_bigint_limb_bytes(void);
/* op: 0 add, 1 subtract, 2 multiply, 3 floor divide, 4 modulo,
 *     5 lshift, 6 rshift, 7 bitand, 8 bitor, 9 bitxor.
 * Exact INT/BOOL/BIGINT inputs only. Zero divisors trap in the integer domain;
 * compiler callers must perform their catchable zero check first. */
double pyib_int_binary(double lhs, int32_t lhs_tag, double rhs, int32_t rhs_tag,
                       int32_t op, int32_t *out_tag);
/* Compute once. All three output pointers must be nonnull. Each result is
 * normalized independently to INT (abs <= 2^53-1) or immutable BIGINT. */
double pyib_int_divmod(double lhs, int32_t lhs_tag, double rhs, int32_t rhs_tag,
                       int32_t *out_q_tag, double *out_remainder, int32_t *out_r_tag);
double pyib_bigint_invert(double value, int32_t tag, int32_t *out_tag);
double pyib_bigint_abs(double value, int32_t tag, int32_t *out_tag);
double pyib_bigint_to_double(double value, int32_t tag);
double pyib_bigint_from_double(double value, int32_t *out_tag);
double pyib_int_truediv(double lhs, int32_t lhs_tag, double rhs, int32_t rhs_tag);
double pyib_bigint_pow(double a, int32_t a_tag, double b, int32_t b_tag,
                       int32_t *out_tag);
double pyib_bigint_powmod(double a, int32_t a_tag, double b, int32_t b_tag,
                          double m, int32_t m_tag, int32_t *out_tag,
                          int32_t *status, double *message);
double pyib_bigint_hex(double handle);
double pyib_bigint_parse_int(const char *raw, int32_t length, int32_t base,
                             int32_t *out_tag, int32_t *out_ok);
bool pyib_bigint_truthy(double handle);
/* Exact numeric comparison, including float; 2 is unordered (NaN). */
int32_t pyib_bigint_compare(double lhs, int32_t lhs_tag,
                           double rhs, int32_t rhs_tag);
int32_t pyib_bigint_hash(double handle);
#ifdef __cplusplus
}
#endif
#endif
