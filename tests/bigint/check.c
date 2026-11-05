/* Direct tests link the real backend; only runtime services are stubbed. */
#include "pyib_rt.h"
#include "bigint.h"
#include <assert.h>
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/wait.h>
#include <unistd.h>

static char *printed;
static size_t debt;
double pyib_str_new(const char *text, int32_t length) {
    free(printed);
    printed = malloc((size_t)length + 1);
    assert(printed);
    memcpy(printed, text, (size_t)length);
    printed[length] = 0;
    return 0;
}
void pyib_gc_note_allocation(size_t bytes) { debt += bytes; }
_Noreturn void pyib_trap_bad_id(const char *kind, int32_t id, int32_t live) {
    (void)kind; (void)id; (void)live; _Exit(77);
}
_Noreturn void pyib_trap_math(const char *message) {
    if (strcmp(message, "integer division or modulo by zero") == 0) _Exit(79);
    _Exit(78);
}
static double parse(const char *text) {
    return pyib_bigint_from_decimal(text, (int32_t)strlen(text));
}
static void expect(double id, const char *text) {
    pyib_bigint_to_string(id);
    assert(strcmp(printed, text) == 0);
}
static void storage(void) {
    pyib_bigint_init();
    const char *n = "-12345678901234567890123456789012345678901234567890";
    double h = parse(n);
    expect(h, n);
    assert(debt > 0);
    const char bounded[] = {'9','0','0','7','1','9','9','2','5','4','7','4','0','9','9','3','x'};
    expect(pyib_bigint_from_decimal(bounded, 16), "9007199254740993");
    expect(parse("+0000"), "0");
    expect(parse("-0000"), "0");
    assert(pyib_bigint_live_count() == 4);
    assert(pyib_bigint_limb_bytes() > 0);
    pyib_bigint_shutdown();
    assert(pyib_bigint_live_count() == 0);
    assert(pyib_bigint_capacity() == 0);
    puts("stage1 storage OK");
}
static void gc(void) {
    pyib_bigint_init();
    double keep = parse("9007199254740993");
    double dead = parse("123456789012345678901234567890");
    size_t initial = pyib_bigint_limb_bytes();
    pyib_bigint_gc_begin();
    pyib_bigint_gc_mark(keep);
    assert(pyib_bigint_gc_sweep() == 1);
    assert(pyib_bigint_live_count() == 1);
    assert(pyib_bigint_limb_bytes() < initial);
    expect(keep, "9007199254740993");
    double replacement = parse("99999999999999999999");
    assert(pyib_id_index_of(dead) == pyib_id_index_of(replacement));
    assert(dead != replacement);
    pid_t child = fork();
    assert(child >= 0);
    if (child == 0) { pyib_bigint_to_string(dead); _Exit(99); }
    int status;
    assert(waitpid(child, &status, 0) == child);
    assert(WIFEXITED(status) && WEXITSTATUS(status) == 77);
    pyib_bigint_release(dead); /* Must not release the new occupant. */
    expect(replacement, "99999999999999999999");
    pyib_bigint_release(replacement);
    pyib_bigint_release(replacement);
    assert(pyib_bigint_live_count() == 1);
    pyib_bigint_gc_begin();
    assert(pyib_bigint_gc_sweep() == 0); /* Prior marks do not survive begin. */
    assert(pyib_bigint_limb_bytes() == 0);
    int32_t table_capacity = pyib_bigint_capacity();
    for (int i = 0; i < 10000; i++) {
        double h = parse("10000000000000000000000000000000000");
        pyib_bigint_gc_begin();
        pyib_bigint_gc_mark(h);
        assert(pyib_bigint_gc_sweep() == 1);
        pyib_bigint_release(h);
    }
    assert(pyib_bigint_capacity() == table_capacity);
    pyib_bigint_init();
    assert(pyib_bigint_live_count() == 0);
    assert(pyib_bigint_capacity() == 0);
    pyib_bigint_shutdown();
    puts("stage1 gc/reuse/stale/lifecycle OK");
}
static void validation(void) {
    const char *invalid[] = {"", "+", "-", " 1", "1 ", "1_0", "1x", "++1", "--1", "1.0"};
    for (size_t i = 0; i < sizeof invalid / sizeof invalid[0]; i++) {
        pid_t child = fork();
        assert(child >= 0);
        if (!child) { parse(invalid[i]); _Exit(99); }
        int status;
        assert(waitpid(child, &status, 0) == child);
        assert(WIFEXITED(status) && WEXITSTATUS(status) == 78);
    }
    const double malformed[] = {-1, 0.5, NAN, INFINITY, -INFINITY, 9007199254740992.0};
    for (size_t i = 0; i < sizeof malformed / sizeof malformed[0]; i++) {
        pid_t child = fork();
        assert(child >= 0);
        if (!child) { pyib_bigint_gc_mark(malformed[i]); _Exit(99); }
        int status;
        assert(waitpid(child, &status, 0) == child);
        assert(WIFEXITED(status) && WEXITSTATUS(status) == 77);
    }
    pid_t child = fork();
    assert(child >= 0);
    if (!child) {
        const char nul[] = {'1', 0, '2'};
        pyib_bigint_from_decimal(nul, 3); _Exit(99);
    }
    int status;
    assert(waitpid(child, &status, 0) == child);
    assert(WIFEXITED(status) && WEXITSTATUS(status) == 78);
    puts("stage1 invalid decimal/embedded NUL/malformed handle validation OK");
}
static void table_growth(void) {
    double handles[2049];
    pyib_bigint_init();
    for (size_t i = 0; i < sizeof handles / sizeof handles[0]; i++)
        handles[i] = parse("123456789012345678901234567890");
    assert(pyib_bigint_live_count() == 2049);
    assert(pyib_bigint_capacity() >= 2049);
    pyib_bigint_gc_begin();
    for (int i = 0; i < 2049; i += 2) pyib_bigint_gc_mark(handles[i]);
    assert(pyib_bigint_gc_sweep() == 1025);
    for (int i = 0; i < 2049; i += 2) expect(handles[i], "123456789012345678901234567890");
    pyib_bigint_shutdown();
    assert(pyib_bigint_live_count() == 0 && pyib_bigint_limb_bytes() == 0);
    puts("stage1 table growth/partial sweep/teardown OK");
}
static void addition(void) {
    pyib_bigint_init();
    int32_t tag = -1;
    double result = pyib_int_binary(9007199254740991.0, PYIB_TAG_INT,
                                    2, PYIB_TAG_INT, 0, &tag);
    assert(tag == 35);
    expect(result, "9007199254740993");
    double a = parse("99999999999999999999999999999999999");
    double b = parse("-99999999999999999999999999999999998");
    result = pyib_int_binary(a, 35, b, 35, 0, &tag);
    assert(tag == PYIB_TAG_INT && result == 1);
    expect(a, "99999999999999999999999999999999999");
    result = pyib_int_binary(1, PYIB_TAG_BOOL, a, 35, 0, &tag);
    assert(tag == 35);
    expect(result, "100000000000000000000000000000000000");
    result = pyib_int_binary(-9007199254740991.0, PYIB_TAG_INT,
                             -1, PYIB_TAG_INT, 0, &tag);
    assert(tag == 35);
    expect(result, "-9007199254740992");
    pyib_bigint_shutdown();
    puts("stage2 exact addition/promotion/demotion OK");
}
static void subtraction(void) {
    int32_t tag;
    double result = pyib_int_binary(-9007199254740991.0, PYIB_TAG_INT,
                                   2, PYIB_TAG_INT, 1, &tag);
    assert(tag == 35);
    expect(result, "-9007199254740993");
    result = pyib_int_binary(result, 35, result, 35, 1, &tag);
    assert(tag == PYIB_TAG_INT && result == 0 && !signbit(result));
    result = pyib_int_binary(parse("9007199254740992"), 35,
                            1, PYIB_TAG_INT, 1, &tag);
    assert(tag == PYIB_TAG_INT && result == 9007199254740991.0);
    pyib_bigint_shutdown();
    puts("stage2 exact subtraction/demotion OK");
}
static void multiplication(void) {
    int32_t tag;
    double result = pyib_int_binary(9007199254740991.0, PYIB_TAG_INT,
                                   9007199254740991.0, PYIB_TAG_INT, 2, &tag);
    assert(tag == 35);
    expect(result, "81129638414606663681390495662081");
    double source = parse("-99999999999999999999999999999999999");
    result = pyib_int_binary(source, 35, 0, PYIB_TAG_BOOL, 2, &tag);
    assert(tag == PYIB_TAG_INT && result == 0 && !signbit(result));
    result = pyib_int_binary(source, 35, -1, PYIB_TAG_INT, 2, &tag);
    assert(tag == 35);
    expect(result, "99999999999999999999999999999999999");
    expect(source, "-99999999999999999999999999999999999");
    result = pyib_int_binary(parse("3002399751580330"), 35,
                            3, PYIB_TAG_INT, 2, &tag);
    assert(tag == PYIB_TAG_INT && result == 9007199254740990.0);
    pyib_bigint_shutdown();
    puts("stage2 exact multiplication/promotion/immutability OK");
}
static void floor_division(void) {
    pyib_bigint_init();
    const int a[] = {7, -7, 7, -7, 6, -6, 0};
    const int b[] = {3, 3, -3, -3, -3, 3, -3};
    const int q[] = {2, -3, -3, 2, -2, -2, 0};
    for (size_t i = 0; i < sizeof a / sizeof a[0]; i++) {
        int32_t tag;
        double result = pyib_int_binary(a[i], PYIB_TAG_INT, b[i], PYIB_TAG_INT, 3, &tag);
        assert(tag == PYIB_TAG_INT && result == q[i]);
    }
    int32_t tag;
    double result = pyib_int_binary(-9223372036854775808.0, PYIB_TAG_INT,
                                    -1, PYIB_TAG_INT, 3, &tag);
    assert(tag == 35);
    expect(result, "9223372036854775808");
    pyib_bigint_shutdown();
    double divisor = parse("9007199254740993");
    assert(divisor == 0); /* Packed handle zero is NOT integer zero. */
    result = pyib_int_binary(1, PYIB_TAG_BOOL, divisor, 35, 3, &tag);
    assert(tag == PYIB_TAG_INT && result == 0 && !signbit(result));
    expect(divisor, "9007199254740993");
    pyib_bigint_shutdown();
    puts("stage3 exact floor division/signs/legacy overflow/handle zero OK");
}
static void modulo(void) {
    const int a[] = {7, -7, 7, -7, 6, -6, 0};
    const int b[] = {3, 3, -3, -3, -3, 3, -3};
    const int r[] = {1, 2, -2, -1, 0, 0, 0};
    for (size_t i = 0; i < sizeof a / sizeof a[0]; i++) {
        int32_t tag;
        double result = pyib_int_binary(a[i], PYIB_TAG_INT, b[i], PYIB_TAG_INT, 4, &tag);
        assert(tag == PYIB_TAG_INT && result == r[i]);
        if (!r[i]) assert(!signbit(result));
    }
    pyib_bigint_shutdown();
    puts("stage3 exact modulo/floor signs/positive zero OK");
}
static void paired_divmod(void) {
    const int a[] = {7, -7, 7, -7};
    const int b[] = {3, 3, -3, -3};
    const int quotients[] = {2, -3, -3, 2}, remainders[] = {1, 2, -2, -1};
    for (size_t i = 0; i < sizeof a / sizeof a[0]; i++) {
        int32_t qt = -1, rt = -1;
        double r;
        double q = pyib_int_divmod(a[i], PYIB_TAG_INT, b[i], PYIB_TAG_INT, &qt, &r, &rt);
        assert(qt == PYIB_TAG_INT && rt == PYIB_TAG_INT);
        assert(q == quotients[i] && r == remainders[i]);
    }
    int32_t qt, rt;
    double r, h = parse("9007199254740993");
    double q = pyib_int_divmod(h, 35, 1, PYIB_TAG_BOOL, &qt, &r, &rt);
    assert(qt == 35 && rt == PYIB_TAG_INT && r == 0 && !signbit(r));
    expect(q, "9007199254740993");
    pyib_bigint_release(q);
    q = pyib_int_divmod(-1, PYIB_TAG_INT, h, 35, &qt, &r, &rt);
    assert(qt == PYIB_TAG_INT && q == -1 && rt == 35);
    expect(r, "9007199254740992");
    pyib_bigint_release(r);
    q = pyib_int_divmod(h, 35, h, 35, &qt, &r, &rt);
    assert(qt == PYIB_TAG_INT && q == 1 && rt == PYIB_TAG_INT && r == 0);
    expect(h, "9007199254740993");
    pyib_bigint_shutdown();
    puts("stage3 paired divmod/signs/independent tags/aliased inputs OK");
}
static void divmod_growth_cleanup(void) {
    const char *a_text = "-10000000000000000000000000000000000000001";
    const char *b_text = "100000000000000000003";
    /* Force the first, then the second output to cross table capacity. */
    for (int fill = 15; fill <= 16; fill++) {
        pyib_bigint_init();
        double a = parse(a_text), b = parse(b_text);
        for (int i = 2; i < fill; i++) parse("9007199254740993");
        assert(pyib_bigint_capacity() == 16);
        int32_t qt, rt;
        double r, q = pyib_int_divmod(a, 35, b, 35, &qt, &r, &rt);
        assert(qt == 35 && rt == 35);
        assert(pyib_bigint_live_count() == fill + 2 && pyib_bigint_capacity() == 32);
        expect(q, "-99999999999999999998");
        expect(r, "99999999999999999993");
        expect(a, a_text); expect(b, b_text);
        pyib_bigint_gc_begin();
        pyib_bigint_gc_mark(a); pyib_bigint_gc_mark(b); pyib_bigint_gc_mark(q);
        assert(pyib_bigint_gc_sweep() == 3);
        double replacement = parse("123456789012345678901234567890");
        pyib_bigint_release(r); /* Stale result cannot destroy a reused row. */
        expect(replacement, "123456789012345678901234567890");
        expect(q, "-99999999999999999998");
        expect(a, a_text); expect(b, b_text);
        pyib_bigint_shutdown();
        assert(pyib_bigint_limb_bytes() == 0);
    }
    double h = parse("9007199254740993");
    size_t limbs = pyib_bigint_limb_bytes();
    for (int i = 0; i < 10000; i++) {
        int32_t tag;
        double result = pyib_int_binary(-1, PYIB_TAG_INT, h, 35, 3, &tag);
        assert(tag == PYIB_TAG_INT && result == -1); /* Discard BIG remainder. */
        result = pyib_int_binary(h, 35, 1, PYIB_TAG_BOOL, 4, &tag);
        assert(tag == PYIB_TAG_INT && result == 0); /* Discard BIG quotient. */
        assert(pyib_bigint_live_count() == 1 && pyib_bigint_limb_bytes() == limbs);
        int32_t rt;
        double r, q = pyib_int_divmod(h, 35, 1, PYIB_TAG_BOOL, &tag, &r, &rt);
        assert(tag == 35 && rt == PYIB_TAG_INT && r == 0);
        pyib_bigint_gc_begin();
        pyib_bigint_gc_mark(h); pyib_bigint_gc_mark(q);
        assert(pyib_bigint_gc_sweep() == 2);
        pyib_bigint_release(q);
    }
    assert(pyib_bigint_capacity() == 16);
    expect(h, "9007199254740993");
    pyib_bigint_shutdown();
    assert(pyib_bigint_live_count() == 0 && pyib_bigint_limb_bytes() == 0);
    puts("stage3 paired output growth/GC/reuse/immutability/10000 unused-pair cleanup OK");
}
static void division_validation(void) {
    /* 3 operations x inline/bool/heap zero: exact integer-domain trap. */
    for (int op = 3; op <= 5; op++) for (int zero = 0; zero < 3; zero++) {
        pid_t child = fork(); assert(child >= 0);
        if (!child) {
            int32_t qt, rt;
            double r, b = zero == 2 ? parse("0") : 0;
            int32_t bt = zero == 2 ? 35 : zero == 1 ? PYIB_TAG_BOOL : PYIB_TAG_INT;
            if (op == 5) pyib_int_divmod(7, PYIB_TAG_INT, b, bt, &qt, &r, &rt);
            else pyib_int_binary(7, PYIB_TAG_INT, b, bt, op, &qt);
            _Exit(99);
        }
        int status; assert(waitpid(child, &status, 0) == child);
        assert(WIFEXITED(status) && WEXITSTATUS(status) == 79);
    }
    /* Every null output and non-integer operand is refused, not dereferenced. */
    for (int invalid = 0; invalid < 9; invalid++) {
        pid_t child = fork(); assert(child >= 0);
        if (!child) {
            int32_t qt, rt; double r;
            if (invalid < 3)
                pyib_int_divmod(7, PYIB_TAG_INT, 3, PYIB_TAG_INT,
                                invalid == 0 ? NULL : &qt, invalid == 1 ? NULL : &r,
                                invalid == 2 ? NULL : &rt);
            else {
                int op = 3 + (invalid - 3) / 2;
                bool left_float = invalid % 2;
                if (op == 5) pyib_int_divmod(7, left_float ? 0 : 18,
                    3, left_float ? 18 : 0, &qt, &r, &rt);
                else pyib_int_binary(7, left_float ? 0 : 18,
                    3, left_float ? 18 : 0, op, &qt);
            }
            _Exit(99);
        }
        int status; assert(waitpid(child, &status, 0) == child);
        assert(WIFEXITED(status) && WEXITSTATUS(status) == 78);
    }
    pyib_bigint_shutdown();
    puts("stage3 9 integer zero-domain/3 null-output/6 float-refusal death tests OK");
}
static void truth(void) {
    assert(!pyib_bigint_truthy(parse("-0000")));
    assert(pyib_bigint_truthy(parse("9007199254740993")));
    assert(pyib_bigint_truthy(parse("-9007199254740993")));
    pyib_bigint_shutdown();
    puts("stage2 truth OK");
}
static void comparison(void) {
    double odd = parse("9007199254740993");
    assert(pyib_bigint_compare(odd, 35, 9007199254740992.0, 0) == 1);
    assert(pyib_bigint_compare(9007199254740992.0, 0, odd, 35) == -1);
    assert(pyib_bigint_compare(odd, 35, 9007199254740994.0, 0) == -1);
    assert(pyib_bigint_compare(parse("-9007199254740993"), 35, -9007199254740992.0, 0) == -1);
    assert(pyib_bigint_compare(parse("0"), 35, -0.0, 0) == 0);
    assert(pyib_bigint_compare(parse("0"), 35, 0x1p-1074, 0) == -1);
    assert(pyib_bigint_compare(parse("0"), 35, -0x1p-1074, 0) == 1);
    assert(pyib_bigint_compare(parse("-1"), 35, -1.5, 0) == 1);
    assert(pyib_bigint_compare(parse("1"), 35, 1.5, 0) == -1);
    assert(pyib_bigint_compare(parse("1"), 35, 1, PYIB_TAG_BOOL) == 0);
    assert(pyib_bigint_compare(odd, 35, INFINITY, 0) == -1);
    assert(pyib_bigint_compare(odd, 35, -INFINITY, 0) == 1);
    assert(pyib_bigint_compare(odd, 35, NAN, 0) == 2);
    assert(pyib_bigint_compare(NAN, 0, odd, 35) == 2);
    assert(pyib_bigint_compare(parse("123456789012345678901234567890"), 35,
                              parse("123456789012345678901234567891"), 35) == -1);
    pyib_bigint_shutdown();
    puts("stage2 exact numeric/float/NaN comparison OK");
}
static void hashing(void) {
    const char *texts[] = {"0", "1", "-1", "9007199254740992", "18014398509481984",
                           "1267650600228229401496703205376"};
    for (size_t i = 0; i < sizeof texts / sizeof texts[0]; i++) {
        double value = parse(texts[i]);
        assert((uint32_t)pyib_bigint_hash(value) == pyib_hash_double(strtod(texts[i], NULL)));
        assert(pyib_bigint_hash(value) == pyib_bigint_hash(parse(texts[i])));
    }
    assert(pyib_bigint_hash(parse("9007199254740993")) ==
           pyib_bigint_hash(parse("+0009007199254740993")));
    assert(pyib_bigint_hash(parse("-000")) == pyib_bigint_hash(parse("0")));
    pyib_bigint_shutdown();
    puts("stage2 numeric hash consistency OK");
}
static int protocol(void) {
    char line[65536];
    pyib_bigint_init();
    while (fgets(line, sizeof line, stdin)) {
        char *text = strtok(line, "\n");
        assert(text);
        double h = parse(text);
        pyib_bigint_to_string(h);
        puts(printed);
        pyib_bigint_gc_begin();
        assert(pyib_bigint_gc_sweep() == 0);
    }
    assert(pyib_bigint_limb_bytes() == 0);
    pyib_bigint_shutdown();
    free(printed);
    return 0;
}
static double operand(char *text, int32_t tag) {
    return tag == 35 ? parse(text) : strtod(text, NULL);
}
static void print_integer(double payload, int32_t tag) {
    if (tag == 35) {
        pyib_bigint_to_string(payload);
        printf("%d\t%s", tag, printed);
    } else {
        assert(tag == PYIB_TAG_INT);
        if (payload == 0) assert(!signbit(payload));
        printf("%d\t%.0f", tag, payload);
    }
}
static int arithmetic_protocol(bool division) {
    char line[65536];
    pyib_bigint_init();
    while (fgets(line, sizeof line, stdin)) {
        char *operation = strtok(line, "\t\n");
        char *left_tag_text = strtok(NULL, "\t\n");
        char *left_text = strtok(NULL, "\t\n");
        char *right_tag_text = strtok(NULL, "\t\n");
        char *right_text = strtok(NULL, "\t\n");
        assert(operation && left_tag_text && left_text && right_tag_text && right_text);
        int32_t lt = atoi(left_tag_text), rt = atoi(right_tag_text);
        double left = operand(left_text, lt), right = operand(right_text, rt);
        int op = atoi(operation);
        if (division) {
            int32_t qt, remainder_tag;
            double r, q;
            int32_t before = pyib_bigint_live_count();
            if (op == 6) {
                q = pyib_int_divmod(left, lt, right, rt, &qt, &r, &remainder_tag);
                print_integer(q, qt); putchar('\t'); print_integer(r, remainder_tag); putchar('\n');
                assert(pyib_bigint_live_count() == before + (qt == 35) + (remainder_tag == 35));
            } else {
                assert(op == 3 || op == 4);
                q = pyib_int_binary(left, lt, right, rt, op, &qt);
                print_integer(q, qt); putchar('\n');
                assert(pyib_bigint_live_count() == before + (qt == 35));
            }
            if (lt == 35) { pyib_bigint_to_string(left); assert(strcmp(printed, left_text) == 0); }
            if (rt == 35) { pyib_bigint_to_string(right); assert(strcmp(printed, right_text) == 0); }
        } else if (op <= 2) {
            int32_t tag;
            double result = pyib_int_binary(left, lt, right, rt, op, &tag);
            if (tag == 35) {
                pyib_bigint_to_string(result);
                printf("%d\t%s\n", tag, printed);
            } else printf("%d\t%.0f\n", tag, result);
            /* Both operands must remain immutable, including aliased cases. */
            if (lt == 35) { pyib_bigint_to_string(left); assert(strcmp(printed, left_text) == 0); }
            if (rt == 35) { pyib_bigint_to_string(right); assert(strcmp(printed, right_text) == 0); }
        } else if (op == 3) {
            printf("%d\n", pyib_bigint_compare(left, lt, right, rt));
        } else if (op == 4) {
            assert(lt == 35);
            printf("%u\n", (uint32_t)pyib_bigint_hash(left));
        } else if (op == 5) {
            assert(lt == 35);
            printf("%d\n", pyib_bigint_truthy(left));
        } else abort();
        pyib_bigint_gc_begin();
        assert(pyib_bigint_gc_sweep() == 0);
    }
    assert(pyib_bigint_limb_bytes() == 0);
    pyib_bigint_shutdown();
    free(printed);
    return 0;
}
int main(int argc, char **argv) {
    if (argc > 1 && strcmp(argv[1], "protocol3") == 0) return arithmetic_protocol(true);
    if (argc > 1 && strcmp(argv[1], "protocol2") == 0) return arithmetic_protocol(false);
    if (argc > 1 && strcmp(argv[1], "protocol1") == 0) return protocol();
    storage();
    gc();
    validation();
    table_growth();
    if (argc > 1 && (strcmp(argv[1], "2") == 0 || strcmp(argv[1], "3") == 0)) {
        addition(); subtraction(); multiplication(); truth(); comparison(); hashing();
    }
    if (argc > 1 && strcmp(argv[1], "3") == 0) {
        floor_division(); modulo(); paired_divmod(); divmod_growth_cleanup(); division_validation();
    }
    free(printed);
    return 0;
}
