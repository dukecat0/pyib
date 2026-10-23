#ifndef PYIB_SORT_BENCH_BRIDGE_H
#define PYIB_SORT_BENCH_BRIDGE_H
#include <stddef.h>
#include <stdint.h>
#ifdef __cplusplus
extern "C" {
#endif
struct sort_view { double *values; int32_t *tags; int32_t length; int numeric; };
struct sort_view bench_view(double id);
void bench_init(void);
double bench_create(const double *values, const int32_t *tags, int32_t n);
void bench_reset(double id, const double *values, const int32_t *tags, int32_t n);
void bench_release(double id);
double bench_string(const char *s, int32_t n);
int bench_string_cmp(double a, double b);
int32_t bench_tag(int kind); /* 0 int, 1 float, 2 bool, 3 str */
void pyib_list_sort(double id);
void sort_xss_avx2(double *values, size_t n);
void sort_xss_avx512(double *values, size_t n);
void sort_vq(double *values, size_t n);
const char *sort_vq_target(void);
void sort_power2(double *values, size_t n);
void sort_power4(double *values, size_t n);
void sort_power4_numeric(double *values, size_t n);
void sort_power2_half(double *values, size_t n);
int powersort_stability_check(void);
#ifdef __cplusplus
}
#endif
#endif
