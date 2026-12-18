/* Private, table-free numeric sorting boundary. Not a Python runtime API. */
#ifndef PYIB_SORT_H
#define PYIB_SORT_H
#include <stdbool.h>
#include <stdint.h>
#ifdef __cplusplus
extern "C" {
#endif
#define PYIB_SORT_SIMD_MIN_LENGTH 4096
/* 0 unavailable/disabled, 1 AVX2, 2 AVX-512, 3 AVX-512 DL. */
int32_t pyib_sort_simd_target(void);
/* Native, CPU-dispatched kernel; returns 0 without mutation if unavailable. */
int32_t pyib_sort_simd_f64(double *values, int32_t length);
/* Guarded numeric-only optimization. False leaves all input bits untouched. */
bool pyib_sort_try_numeric(double *values, int32_t length);
#ifdef __cplusplus
}
#endif
#endif
