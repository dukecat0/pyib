# Native-integer variants for functions that take no arguments.
#
# `int_specialize.rs` used to refuse these on the grounds that there was
# nothing to pass as an integer, so nothing to gain. That reads the boundary
# and misses the body: an `i64` loop is an add-recurrence LLVM's scalar
# evolution rewrites in closed form, and the same loop on `double` runs every
# iteration, because `fadd` is not associative. `accumulate()` below is the
# shape from `tests/.codon/sum.py` -- 50M iterations that fold to a constant as
# an i64 and cost ~70ms as a double.
#
# What the variant must not get wrong, given it now runs with no parameters to
# anchor it:
#
#   * the answer itself, for a loop, a `while`, and a `bool` return
#   * calls in both directions across the boundary -- a no-argument variant
#     calling one that takes arguments, and the reverse
#   * `//` and `%` on negatives, where Python floors and C truncates
#   * the 2^53 trap, which the tagged path raises and the variant must too


def accumulate():
    total = 0
    for k in range(1000):
        total = total + k
    return total


def countdown():
    n = 20
    seen = 0
    while n > 0:
        seen = seen + n
        n = n - 3
    return seen


def is_even_total():
    return accumulate() % 2 == 0


def add(a, b):
    return a + b


def calls_out():
    # A no-argument variant calling one that takes arguments: the callee is in
    # the subset too, so the call stays in i64 rather than going back through
    # the tagged path.
    total = 0
    for k in range(10):
        total = add(total, k * k)
    return total


def calls_in(times):
    # The reverse direction: a variant with parameters calling one without.
    total = 0
    for _ in range(times):
        total = add(total, accumulate())
    return total


def floor_and_mod():
    # Python floors toward negative infinity; C truncates toward zero. The
    # variant emits the sign adjustment, and this is what checks it.
    return (-7 // 2) * 100 + (-7 % 2)


def near_the_limit():
    # Just under 2^53, where a double still represents every integer exactly.
    return 9007199254740991


print(accumulate())
print(countdown())
print(is_even_total())
print(calls_out())
print(calls_in(3))
print(floor_and_mod())
print(near_the_limit())

# The same functions through a name, so the call is not a direct static call:
# the tagged path is what runs here, and it must agree with the variant above.
f = accumulate
print(f())
