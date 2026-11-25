#ifndef PYIB_NUMPY_BLAS_H
#define PYIB_NUMPY_BLAS_H

#include <stdbool.h>
#include <stdint.h>

/* Row-major inputs and a fresh, disjoint row-major output. Returns false when
 * the native kernel should handle this product. No array descriptors escape. */
bool pyib_numpy_blas_matmul(double *out, const double *a, const double *b,
                            int64_t rows, int64_t columns, int64_t k);
bool pyib_numpy_blas_matmul_f32(float *out, const float *a, const float *b,
                                int64_t rows, int64_t columns, int64_t k);

/* Vectorized exp over `count` contiguous doubles, from the platform's vector
 * math library (Accelerate's vvexp on macOS). Returns false, writing nothing,
 * when none is available; the caller then uses libm. Results may differ from
 * libm's exp by one ulp, which is why only the opt-in fast-math path calls
 * this. */
bool pyib_numpy_vector_exp(double *out, const double *in, int64_t count);

#endif
