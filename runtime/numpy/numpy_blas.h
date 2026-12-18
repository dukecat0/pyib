#ifndef PYIB_NUMPY_BLAS_H
#define PYIB_NUMPY_BLAS_H

#include <stdbool.h>
#include <stdint.h>

/* Row-major inputs and a fresh, disjoint row-major output. Returns false when
 * the native kernel should handle this product, which then overwrites every
 * cell of `out` -- a library checked after the call may already have written
 * there. No array descriptors escape.
 * `b` is (k, columns), or with `b_transposed` the (columns, k) matrix whose
 * transpose is the right operand. */
bool pyib_numpy_blas_matmul(double *out, const double *a, const double *b,
                            int64_t rows, int64_t columns, int64_t k, bool b_transposed);
bool pyib_numpy_blas_matmul_f32(float *out, const float *a, const float *b,
                                int64_t rows, int64_t columns, int64_t k, bool b_transposed);

/* Vectorized exp over `count` contiguous doubles, from the platform's vector
 * math library (Accelerate's vvexp on macOS). Returns false, writing nothing,
 * when none is available; the caller then uses libm. Results may differ from
 * libm's exp by one ulp, which is why only the opt-in fast-math path calls
 * this. */
bool pyib_numpy_vector_exp(double *out, const double *in, int64_t count);

#endif
