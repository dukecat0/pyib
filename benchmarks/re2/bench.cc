#include <re2/re2.h>
#include <algorithm>
#include <chrono>
#include <cstdint>
#include <cstdlib>
#include <iomanip>
#include <iostream>
#include <memory>
#include <stdexcept>
#include <string>
#include <vector>

extern "C" {
double bench_pyib_source(const char *, int32_t);
void *bench_pyib_compile(double, int32_t);
void bench_pyib_destroy(void *);
int bench_pyib_groups(void *);
int bench_pyib_match(void *, const char *, int32_t, int, int32_t *);
int bench_pyib_public_check(void *, const char *, int32_t, int, const int32_t *, int);
}

static volatile uint64_t sink;

struct Engine {
    bool is_pyib;
    double source;
    std::string expression;
    RE2::Options options;
    void *native = nullptr;
    std::unique_ptr<RE2> re2;

    Engine(const std::string &name, const std::string &pattern, int flags)
        : is_pyib(name == "pyib"), source(0), expression(pattern) {
        if (!is_pyib && name != "re2") throw std::runtime_error("unknown engine");
        options.set_log_errors(false);
        options.set_encoding(RE2::Options::EncodingLatin1);
        options.set_case_sensitive((flags & 2) == 0);
        options.set_dot_nl((flags & 16) != 0);
        options.set_longest_match(false);
        if (flags & 8) expression = "(?m)" + expression;
        if (is_pyib) source = bench_pyib_source(pattern.data(), pattern.size());
    }
    ~Engine() { clear(); }
    void compile(int flags) {
        if (is_pyib) native = bench_pyib_compile(source, flags);
        else {
            re2 = std::make_unique<RE2>(expression, options);
            if (!re2->ok()) throw std::runtime_error(re2->error());
        }
    }
    void clear() {
        if (native) { bench_pyib_destroy(native); native = nullptr; }
        re2.reset();
    }
    int groups() const {
        return is_pyib ? bench_pyib_groups(native) : re2->NumberOfCapturingGroups();
    }
    bool match(const std::string &subject, int anchor, int32_t *spans,
               absl::string_view *pieces, int count) {
        if (is_pyib) return bench_pyib_match(native, subject.data(), subject.size(), anchor, spans);
        bool found = re2->Match(subject, 0, subject.size(), static_cast<RE2::Anchor>(anchor), pieces, count);
        if (found) {
            for (int i = 0; i < count; ++i) {
                spans[2 * i] = pieces[i].data() ? pieces[i].data() - subject.data() : -1;
                spans[2 * i + 1] = pieces[i].data() ? spans[2 * i] + pieces[i].size() : -1;
            }
        }
        return found;
    }
};

int main(int argc, char **argv) {
    try {
        if (argc != 8) throw std::runtime_error("usage: regex_bench ENGINE OP ANCHOR FLAGS PATTERN SUBJECT ITERATIONS");
        std::string engine_name = argv[1], operation = argv[2];
        int anchor = std::stoi(argv[3]), flags = std::stoi(argv[4]);
        std::string pattern = argv[5], subject = argv[6];
        uint64_t iterations = std::stoull(argv[7]);
        if (anchor < 0 || anchor > 2 || iterations == 0) throw std::runtime_error("invalid anchor or iterations");
        if (operation != "check" && operation != "search" && operation != "compile" && operation != "compile_search")
            throw std::runtime_error("unknown operation");
        Engine engine(engine_name, pattern, flags);
        engine.compile(flags);
        int count = engine.groups() + 1;
        std::vector<int32_t> spans(2 * count), observed(2 * count);
        std::vector<absl::string_view> pieces(count);
        bool found = engine.match(subject, anchor, observed.data(), pieces.data(), count);
        if (engine.is_pyib && !bench_pyib_public_check(engine.native, subject.data(), subject.size(), anchor, observed.data(), found))
            throw std::runtime_error("kernel/public API mismatch");
        // Warm compilation and RE2's lazy matching machinery outside the timer.
        if (operation == "search" || operation == "check") {
            for (int i = 0; i < 8; ++i) engine.match(subject, anchor, spans.data(), pieces.data(), count);
        } else {
            engine.clear();
            for (int i = 0; i < 4; ++i) {
                engine.compile(flags);
                if (operation == "compile_search") engine.match(subject, anchor, spans.data(), pieces.data(), count);
                engine.clear();
            }
        }
        auto start = std::chrono::steady_clock::now();
        uint64_t checksum = 0;
        for (uint64_t i = 0; i < iterations; ++i) {
            if (operation == "compile" || operation == "compile_search") engine.compile(flags);
            if (operation == "compile") checksum += engine.groups() + 1;
            else {
                bool hit = engine.match(subject, anchor, spans.data(), pieces.data(), count);
                checksum += hit;
                if (hit) {
                    for (int slot : spans) checksum += static_cast<uint32_t>(slot);
                }
            }
            if (operation == "compile" || operation == "compile_search") engine.clear();
        }
        auto end = std::chrono::steady_clock::now();
        sink = checksum;
        double elapsed = std::chrono::duration<double, std::nano>(end - start).count();
        std::cout << std::setprecision(12) << "{\"ns_per_op\":" << elapsed / iterations
                  << ",\"iterations\":" << iterations << ",\"checksum\":" << checksum << ",\"spans\":";
        if (!found) std::cout << "null";
        else {
            std::cout << '[';
            for (int i = 0; i < count; ++i) {
                if (i) std::cout << ',';
                std::cout << '[' << observed[2 * i] << ',' << observed[2 * i + 1] << ']';
            }
            std::cout << ']';
        }
        std::cout << "}\n";
    } catch (const std::exception &error) {
        std::cerr << error.what() << '\n';
        return 1;
    }
}
