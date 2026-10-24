/* Table-free C ABI around pinned Highway VQSort. Keep this translation unit
 * native: LLVM runtime-bitcode cleanup must never remove ISA boundaries.
 * Per-target attributes are supplied by Highway, not -march=native. */
#include "sort.h"

// Only ship the measured AVX2/AVX-512 families. Newer variants require their
// own measurements; baseline dispatch itself remains ordinary x86-64 code.
#define HWY_DISABLED_TARGETS (HWY_AVX3_ZEN4 | HWY_AVX3_SPR | HWY_AVX10_2)
#undef HWY_TARGET_INCLUDE
#define HWY_TARGET_INCLUDE "sort_simd.cpp"
#include "hwy/foreach_target.h"
#include "hwy/contrib/sort/vqsort-inl.h"

HWY_BEFORE_NAMESPACE();
namespace pyib_sort_kernels {
namespace HWY_NAMESPACE {
void Sort(double *values, size_t length) {
    hwy::HWY_NAMESPACE::VQSortStatic(values, length, hwy::SortAscending());
}
}
}
HWY_AFTER_NAMESPACE();

#if HWY_ONCE
#include <atomic>
#include <cstdlib>
#include <cstring>
#include "hwy/detect_targets_impl.h"

namespace {
using SortFunction = void (*)(double *, size_t);
struct Kernel { SortFunction sort; int32_t target; };
constexpr Kernel unavailable = {nullptr, 0};
#if HWY_TARGETS & HWY_AVX2
constexpr Kernel avx2 = {pyib_sort_kernels::N_AVX2::Sort, 1};
#endif
#if HWY_TARGETS & HWY_AVX3
constexpr Kernel avx512 = {pyib_sort_kernels::N_AVX3::Sort, 2};
#endif
#if HWY_TARGETS & HWY_AVX3_DL
constexpr Kernel avx512dl = {pyib_sort_kernels::N_AVX3_DL::Sort, 3};
#endif
static_assert(std::atomic<const Kernel *>::is_always_lock_free, "x86-64 pointer atomics must be lock-free");
std::atomic<const Kernel *> selected{nullptr};

struct Platform {
#if HWY_OS_APPLE
    int Uname(struct utsname *name) const { return uname(name); }
    int SysctlByName(const char *name, void *oldp, size_t *oldlenp,
                    void *newp, size_t newlen) const {
        return sysctlbyname(name, oldp, oldlenp, newp, newlen);
    }
#endif
};

const Kernel *detect() {
    const char *mode = std::getenv("PYIB_SORT_SIMD");
    bool cap_avx2 = mode && std::strcmp(mode, "avx2") == 0;
    if (mode && !cap_avx2 && std::strcmp(mode, "auto") != 0) return &unavailable;
    // Pinned upstream CPUID AND OS XSAVE/XCR0 checks, including the macOS
    // AVX-512 context-switch restrictions. Never force an unsupported target.
    const int64_t supported = hwy::x86::DetectTargetsImpl(Platform{});
    if (!cap_avx2) {
#if HWY_TARGETS & HWY_AVX3_DL
        if (supported & HWY_AVX3_DL) return &avx512dl;
#endif
#if HWY_TARGETS & HWY_AVX3
        if (supported & HWY_AVX3) return &avx512;
#endif
    }
#if HWY_TARGETS & HWY_AVX2
    if (supported & HWY_AVX2) return &avx2;
#endif
    return &unavailable;
}
const Kernel *kernel() {
    const Kernel *value = selected.load(std::memory_order_relaxed);
    if (value) return value;
    const Kernel *candidate = detect();
    // Records are constant-initialized and immutable. Only the pointer needs
    // synchronization; no local-static guards or C++ runtime support required.
    if (!selected.compare_exchange_strong(value, candidate, std::memory_order_relaxed)) return value;
    return candidate;
}
}

extern "C" __attribute__((visibility("default"))) int32_t pyib_sort_simd_target(void) {
    return kernel()->target;
}
extern "C" __attribute__((visibility("default"))) int32_t pyib_sort_simd_f64(double *values, int32_t length) {
    const Kernel *chosen = kernel();
    if (!chosen->sort || length < 2) return 0;
    chosen->sort(values, static_cast<size_t>(length));
    return 1;
}
#endif
