/* Keep the general stable sorter authoritative. Only indistinguishable equal
 * scalar values may use an unstable SIMD implementation; callers must already
 * have proved that every numeric tag is identical. No key/value records here. */
#include "sort.h"
#include <stddef.h>
#include <string.h>

#ifndef PYIB_HAVE_SIMD_SORT
int32_t pyib_sort_simd_target(void) { return 0; }
int32_t pyib_sort_simd_f64(double *values, int32_t length) {
    (void)values;
    (void)length;
    return 0;
}
#endif

#ifdef PYIB_HAVE_SIMD_SORT
static inline bool eligible_bits(double value) {
    uint64_t bits;
    memcpy(&bits, &value, sizeof bits);
    return (bits & UINT64_C(0x7fffffffffffffff)) <= UINT64_C(0x7ff0000000000000)
        && bits != UINT64_C(0x8000000000000000);
}
#endif

bool pyib_sort_try_numeric(double *values, int32_t length) {
#ifdef PYIB_HAVE_SIMD_SORT
    if (length < PYIB_SORT_SIMD_MIN_LENGTH) return false;
    /* Constant-work prefilter, not a correctness proof. Preserve the cheap
     * natural-run path instead of adding a full validation pass to sorted,
     * reversed and run-like inputs. Full safety validation follows below. */
    int previous = 0, changes = 0;
    for (size_t k = 1; k <= 32; ++k) {
        size_t at = (size_t)(length - 1) * k / 32;
        double a = values[at - 1], b = values[at];
        if (!eligible_bits(a) || !eligible_bits(b)) return false;
        int direction = (b > a) - (b < a);
        if (direction) {
            changes += previous != 0 && direction != previous;
            previous = direction;
        }
    }
    if (changes < 8 || pyib_sort_simd_target() == 0) return false;
    /* Neither NaNs (including payloads) nor negative zero may reach a sorter
     * whose equal elements can change order. Validate EVERY element, including
     * positions the prefilter did not examine, before mutating any storage. */
    bool safe = true;
    for (int32_t i = 0; i < length; ++i) safe &= eligible_bits(values[i]);
    if (!safe) return false;
    return pyib_sort_simd_f64(values, length) != 0;
#else
    (void)values;
    (void)length;
    return false;
#endif
}
