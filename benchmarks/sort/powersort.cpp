#include "bridge.h"
#include <algorithm>
#include <vector>
#include <limits>
#include <numeric>
#include <random>
#include <cmath>
#include "sorts/powersort_4way.h"
extern "C" void sort_power2(double *values, size_t n) {
    if (n < 2) return;
    using Iterator = std::vector<double>::iterator;
    algorithms::powersort<Iterator> sorter;
    sorter.sort(Iterator(values), Iterator(values + n));
}
extern "C" void sort_power4(double *values, size_t n) {
    if (n < 2) return;
    using Iterator = std::vector<double>::iterator;
    algorithms::powersort_4way<Iterator, 24, algorithms::GENERAL_BY_STAGES_SPLIT> sorter;
    sorter.sort(Iterator(values), Iterator(values + n));
}
extern "C" void sort_power4_numeric(double *values, size_t n) {
    if (n < 2) return;
    // The sentinel must be strictly greater than the input. Preserve infinities
    // by using the nonsentinel variant for those uncommon arrays.
    for (size_t i = 0; i < n; ++i) {
        if (!std::isfinite(values[i])) { sort_power4(values, n); return; }
    }
    using Iterator = std::vector<double>::iterator;
    algorithms::powersort_4way<Iterator, 24, algorithms::WILLEM_TUNED> sorter;
    sorter.sort(Iterator(values), Iterator(values + n));
}
extern "C" void sort_power2_half(double *values, size_t n) {
    if (n < 2) return;
    using Iterator = std::vector<double>::iterator;
    algorithms::powersort<Iterator, 24, algorithms::COPY_SMALLER> sorter;
    sorter.sort(Iterator(values), Iterator(values + n));
}
struct Record {
    double key;
    int index;
    bool operator<(const Record &other) const { return key < other.key; }
    bool operator>(const Record &other) const { return key > other.key; }
    bool operator<=(const Record &other) const { return key <= other.key; }
    bool operator>=(const Record &other) const { return key >= other.key; }
};
// Upstream instantiates numeric sentinel branches even for the nonsentinel
// merge choices. Enable those unused templates without changing the selected
// COPY_BOTH / GENERAL_INDICES algorithms.
namespace std {
template<> class numeric_limits<Record> {
public:
    static constexpr bool is_specialized = true, has_infinity = true;
    static Record infinity() { return {numeric_limits<double>::infinity(), -1}; }
    static Record max() { return {numeric_limits<double>::max(), -1}; }
};
}
extern "C" int powersort_stability_check(void) {
    std::mt19937_64 rng(0x51544142494c4954ULL);
    for (size_t n : {2, 3, 15, 24, 25, 63, 64, 65, 257, 4096}) {
        std::vector<Record> original(n);
        for (size_t i = 0; i < n; ++i) original[i] = {double(rng() % 17), int(i)};
        auto expected = original;
        std::stable_sort(expected.begin(), expected.end());
        auto two = original, four = original;
        algorithms::powersort<std::vector<Record>::iterator> a;
        algorithms::powersort_4way<std::vector<Record>::iterator, 24, algorithms::GENERAL_BY_STAGES_SPLIT> b;
        a.sort(two.begin(), two.end());
        b.sort(four.begin(), four.end());
        for (size_t i = 0; i < n; ++i)
            if (two[i].index != expected[i].index || four[i].index != expected[i].index) return 0;
        auto numeric = original, half = original;
        algorithms::powersort_4way<std::vector<Record>::iterator, 24, algorithms::WILLEM_TUNED> c;
        algorithms::powersort<std::vector<Record>::iterator, 24, algorithms::COPY_SMALLER> d;
        c.sort(numeric.begin(), numeric.end());
        d.sort(half.begin(), half.end());
        for (size_t i = 0; i < n; ++i)
            if (numeric[i].index != expected[i].index || half[i].index != expected[i].index) return 0;
    }
    return 1;
}
