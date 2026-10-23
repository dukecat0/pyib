/* Repeated single-threaded full list-sort calls. Input reset and exact
 * validation are outside CLOCK_MONOTONIC intervals; per-call allocations and
 * eligibility/adaptivity scans are inside. No LTO. Production C is unchanged. */
#include "bridge.h"
#include <algorithm>
#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <limits>
#include <numeric>
#include <random>
#include <stdexcept>
#include <string>
#include <time.h>
#include <vector>

using RawSort = void (*)(double *, size_t);
struct Method { const char *name; RawSort raw; int adaptive; };
static void sort_std(double *p, size_t n) { std::sort(p, p + n); }
static void sort_stable(double *p, size_t n) { std::stable_sort(p, p + n); }
static const Method methods[] = {
    {"pyib", nullptr, false}, {"std_sort", sort_std, false},
    {"std_stable_sort", sort_stable, false}, {"powersort2", sort_power2, false},
    {"powersort4_stages", sort_power4, false}, {"xss_avx2", sort_xss_avx2, false},
    {"xss_avx512", sort_xss_avx512, false}, {"vqsort", sort_vq, false},
    {"hybrid_xss512", sort_xss_avx512, true},
    {"powersort4_numeric", sort_power4_numeric, false},
    {"powersort2_half", sort_power2_half, false},
    {"hybrid_vq_conservative", sort_vq, 2},
};
static constexpr size_t num_methods = sizeof methods / sizeof methods[0];
static volatile uint64_t sink;
static uint64_t now_ns() {
    timespec t;
    if (clock_gettime(CLOCK_MONOTONIC, &t)) throw std::runtime_error("clock_gettime");
    return uint64_t(t.tv_sec) * 1000000000ULL + uint64_t(t.tv_nsec);
}
static uint64_t bits(double x) { uint64_t u; std::memcpy(&u, &x, sizeof u); return u; }

// Not a production patch: this adapter measures a safe numeric specialization.
// General/mixed/string/keyed sorting remains the existing stable implementation.
static void apply(size_t method, double id) {
    const Method &m = methods[method];
    if (!m.raw) { pyib_list_sort(id); return; }
    sort_view v = bench_view(id);
    if (v.length < 2) return;
    if (m.adaptive == 1 && v.length < 256) { pyib_list_sort(id); return; }
    if (m.adaptive == 2) {
        // Reject run-like inputs with constant bounded work, BEFORE a full
        // eligibility scan. This is deliberately conservative, not a tuned
        // threshold presented as a universal optimum.
        if (v.length < 4096 || !v.numeric) { pyib_list_sort(id); return; }
        int previous = 0, changes = 0;
        for (int k = 1; k <= 32; ++k) {
            size_t at = size_t(v.length - 1) * size_t(k) / 32;
            if (v.tags[at] != v.tags[0] || v.tags[at - 1] != v.tags[0]) {
                pyib_list_sort(id); return;
            }
            double a = v.values[at - 1], b = v.values[at];
            int direction = int(b > a) - int(b < a);
            if (direction) {
                changes += previous != 0 && direction != previous;
                previous = direction;
            }
        }
        if (changes < 8) { pyib_list_sort(id); return; }
    }
    bool eligible = v.numeric != 0;
    size_t drops = 0;
    for (int32_t i = 0; i < v.length; ++i) {
        double x = v.values[i];
        eligible &= v.tags[i] == v.tags[0] && !std::isnan(x)
                    && !(x == 0.0 && std::signbit(x));
        if (m.adaptive == 1 && i) drops += x < v.values[i - 1];
    }
    if (!eligible) { pyib_list_sort(id); return; }
    if (m.adaptive == 1) {
        if (drops == 0) return;
        if (drops == size_t(v.length - 1)) {
            std::reverse(v.values, v.values + v.length);
            return;
        }
        // Conservative run-density heuristic; measured as a separate candidate.
        if (drops < size_t(v.length) / 64) { pyib_list_sort(id); return; }
    }
    m.raw(v.values, size_t(v.length));
}

struct Input {
    std::vector<double> values, expected;
    std::vector<int32_t> tags, expected_tags;
    double list;
};
struct Ref { double value; int32_t tag; };
static Input make_input(size_t n, const std::string &dist, uint64_t seed) {
    Input in;
    std::mt19937_64 rng(seed);
    const int32_t int_tag = bench_tag(0), float_tag = bench_tag(1);
    const int32_t bool_tag = bench_tag(2), str_tag = bench_tag(3);
    in.values.resize(n); in.tags.assign(n, int_tag);
    for (size_t i = 0; i < n; ++i) {
        double x = double(int64_t(rng() % (1ULL << 40)) - (1LL << 39));
        if (dist == "random_float") {
            x = std::ldexp(double(int64_t(rng() % (1ULL << 52)) - (1LL << 51)), -16);
            in.tags[i] = float_tag;
        } else if (dist == "sorted" || dist == "nearly_sorted") x = double(i);
        else if (dist == "reversed") x = double(n - i);
        else if (dist == "duplicates32" || dist == "mixed_numeric") x = double(rng() % 32);
        else if (dist == "all_equal") x = 7.0;
        else if (dist == "organ_pipe") x = double(std::min(i, n - 1 - i));
        else if (dist == "skewed_runs") {
            if (i < n / 2) x = double(n / 2 + i);
            else {
                int64_t j = int64_t(i - n / 2);
                x = double(int64_t(n / 2) - (j / 32 + 1) * 32 + j % 32);
            }
        } else if (dist == "strings") {
            char buffer[64];
            int length = std::snprintf(buffer, sizeof buffer, "shared-prefix-%010llu", (unsigned long long)(rng() % 1000000000));
            x = bench_string(buffer, length); in.tags[i] = str_tag;
        } else if (dist == "signed_zero") {
            x = (i % 3 == 0) ? -0.0 : (i % 3 == 1 ? 0.0 : double(int(i % 7) - 3));
            in.tags[i] = float_tag;
        } else if (dist == "nan_guard") {
            if (i % 7 == 0) { uint64_t u = 0x7ff8000000000000ULL + i; std::memcpy(&x, &u, 8); }
            in.tags[i] = float_tag;
        } else if (dist == "infinities") {
            x = i % 3 ? x : (i % 2 ? INFINITY : -INFINITY); in.tags[i] = float_tag;
        } else if (dist == "subnormal") {
            x = std::ldexp(double(int64_t(rng() % 2001) - 1000), -1074); in.tags[i] = float_tag;
        }
        if (dist == "mixed_numeric") {
            in.tags[i] = i % 3 == 0 ? int_tag : (i % 3 == 1 ? float_tag : bool_tag);
            if (in.tags[i] == bool_tag) x = double(rng() & 1);
        }
        in.values[i] = x;
    }
    if (dist == "nearly_sorted" && n) {
        for (size_t k = 0; k < std::max(size_t(1), n / 100); ++k) {
            size_t i = rng() % n, j = std::min(n - 1, i + size_t(rng() % 1000));
            std::swap(in.values[i], in.values[j]);
        }
    }
    in.list = bench_create(in.values.data(), in.tags.data(), int32_t(n));
    in.expected.resize(n); in.expected_tags.resize(n);
    if (dist == "nan_guard") {
        // NaNs are not a total order. Assert exact existing behavior on fallback,
        // rather than claiming a different algorithm matches CPython's choices.
        pyib_list_sort(in.list);
        auto v = bench_view(in.list);
        if (n) {
            std::memcpy(in.expected.data(), v.values, n * sizeof(double));
            std::memcpy(in.expected_tags.data(), v.tags, n * sizeof(int32_t));
        }
    } else {
        std::vector<Ref> ref(n);
        for (size_t i = 0; i < n; ++i) ref[i] = {in.values[i], in.tags[i]};
        std::stable_sort(ref.begin(), ref.end(), [str_tag](const Ref &a, const Ref &b) {
            return a.tag == str_tag ? bench_string_cmp(a.value, b.value) < 0 : a.value < b.value;
        });
        for (size_t i = 0; i < n; ++i) { in.expected[i] = ref[i].value; in.expected_tags[i] = ref[i].tag; }
    }
    return in;
}
static void reset(Input &in) {
    if (!in.values.empty()) bench_reset(in.list, in.values.data(), in.tags.data(), int32_t(in.values.size()));
}
static void check(const Input &in, size_t method) {
    auto v = bench_view(in.list);
    size_t n = in.values.size();
    if (v.length != int32_t(n) || (n && (std::memcmp(v.values, in.expected.data(), n * sizeof(double))
                                    || std::memcmp(v.tags, in.expected_tags.data(), n * sizeof(int32_t)))))
        throw std::runtime_error(std::string("exact values/tags/stability mismatch: ") + methods[method].name);
    if (n) sink = bits(v.values[n / 2]);
}
static double measure(size_t method, std::vector<Input> &bank, uint64_t target_ns) {
    uint64_t elapsed = 0, calls = 0;
    do {
        for (auto &in : bank) reset(in);
        uint64_t start = now_ns();
        for (auto &in : bank) apply(method, in.list);
        elapsed += now_ns() - start;
        calls += bank.size();
        for (auto &in : bank) check(in, method);
    } while (elapsed < target_ns);
    return double(elapsed) / double(calls);
}
static int correctness() {
    if (!powersort_stability_check()) throw std::runtime_error("Powersort record stability");
    size_t checks = 0;
    for (const char *dist : {"random_int", "random_float", "sorted", "reversed", "nearly_sorted",
                             "duplicates32", "all_equal", "organ_pipe", "skewed_runs", "strings",
                             "mixed_numeric", "signed_zero", "nan_guard", "infinities", "subnormal"}) {
        for (size_t n : {0, 1, 2, 3, 7, 15, 16, 17, 23, 24, 25, 31, 32, 33, 63, 64, 65,
                         127, 128, 129, 255, 256, 257, 511, 512, 513, 1023, 1024, 1025, 4097}) {
            Input in = make_input(n, dist, 0x123456789ULL + n);
            for (size_t m = 0; m < num_methods; ++m) { reset(in); apply(m, in.list); check(in, m); ++checks; }
            bench_release(in.list);
        }
    }
    std::printf("{\"status\":\"pass\",\"exact_sort_checks\":%zu,\"powersort_record_stability\":true}\n", checks);
    return 0;
}
int main(int argc, char **argv) {
    try {
        bench_init();
        if (!__builtin_cpu_supports("avx512dq") || !__builtin_cpu_supports("avx2"))
            throw std::runtime_error("benchmark requires AVX2 and AVX-512F/DQ; not a portable production binary");
        if (argc == 2 && std::string(argv[1]) == "--check") return correctness();
        if (argc == 2 && std::string(argv[1]) == "--info") {
            std::printf("{\"vqsort_target\":\"%s\",\"avx2\":true,\"avx512dq\":true,\"methods\":[", sort_vq_target());
            for (size_t m = 0; m < num_methods; ++m) std::printf("%s\"%s\"", m ? "," : "", methods[m].name);
            std::puts("]}"); return 0;
        }
        if (argc != 5) throw std::runtime_error("usage: bench N DISTRIBUTION RUNS TARGET_MS | --check | --info");
        size_t n = std::stoull(argv[1]);
        std::string dist = argv[2];
        int runs = std::stoi(argv[3]);
        uint64_t target = uint64_t(std::stod(argv[4]) * 1000000.0);
        if (n > 10000000 || runs < 1 || runs > 30 || target < 1000000) throw std::runtime_error("invalid benchmark parameters");
        size_t batch = std::max(size_t(1), std::min(size_t(16), size_t(262144) / std::max(size_t(1), n)));
        std::vector<Input> bank;
        for (size_t i = 0; i < batch; ++i) bank.push_back(make_input(n, dist, 0x51a7ULL + i * 997 + n));
        std::mt19937_64 rng(0x51eedULL + n);
        std::vector<size_t> order(num_methods);
        std::iota(order.begin(), order.end(), 0);
        std::vector<std::vector<double>> samples(num_methods);
        // One randomized warmup round, then randomized paired rounds.
        for (int r = -1; r < runs; ++r) {
            std::shuffle(order.begin(), order.end(), rng);
            for (size_t m : order) {
                double ns = measure(m, bank, target);
                if (r >= 0) samples[m].push_back(ns);
            }
        }
        std::printf("{\"n\":%zu,\"distribution\":\"%s\",\"batch\":%zu,\"samples\":{", n, dist.c_str(), batch);
        for (size_t m = 0; m < num_methods; ++m) {
            std::printf("%s\"%s\":[", m ? "," : "", methods[m].name);
            for (size_t r = 0; r < samples[m].size(); ++r) std::printf("%s%.9f", r ? "," : "", samples[m][r]);
            std::printf("]");
        }
        std::puts("},\"exact_validation\":true}");
        for (auto &in : bank) bench_release(in.list);
        return 0;
    } catch (const std::exception &e) { std::fprintf(stderr, "%s\n", e.what()); return 2; }
}
