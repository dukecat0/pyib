#ifndef PYIB_NUMPY_DTYPE_H
#define PYIB_NUMPY_DTYPE_H
#include <stdbool.h>
#include <stdint.h>
#define PYIB_NUMPY_TYPE_FLAG 32
/* Immutable values: dtype code, optionally marked as its scalar class. */
int32_t pyib_numpy_dtype_code(double value, int32_t tag, int32_t fallback);
double pyib_numpy_dtype(double value, int32_t tag);
double pyib_numpy_scalar_construct(double type, double value, int32_t tag);
double pyib_numpy_dtype_attribute(double value, const char *name, int32_t *tag);
bool pyib_numpy_dtype_equal(double lhs, int32_t lhs_tag, double rhs, int32_t rhs_tag);
int32_t pyib_numpy_dtype_text(double value, bool repr, char *out, int32_t cap);
#endif
