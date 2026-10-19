#ifndef PYIB_NUMPY_BLAS_H
#define PYIB_NUMPY_BLAS_H

#include <stdbool.h>
#include <stdint.h>

/* Row-major inputs and a fresh, disjoint row-major output. Returns false when
 * the native kernel should handle this product. No array descriptors escape. */
bool pyib_numpy_blas_matmul(double *out, const double *a, const double *b,
                            int64_t rows, int64_t columns, int64_t k);

#endif
