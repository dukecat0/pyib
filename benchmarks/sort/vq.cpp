/* Static host-target VQSort: isolates algorithm speed from CPU dispatch. */
#define VQSORT_ONLY_STATIC 1
#define HWY_COMPILE_ONLY_STATIC 1
#include "bridge.h"
#include "hwy/contrib/sort/vqsort-inl.h"
extern "C" void sort_vq(double *values, size_t n) {
    hwy::HWY_NAMESPACE::VQSortStatic(values, n, hwy::SortAscending());
}
extern "C" const char *sort_vq_target(void) { return hwy::TargetName(HWY_TARGET); }
