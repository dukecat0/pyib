# Checked i64 function specialization: every overflow, BigInt input, bool
# return, negation, range edge case, and side-effecting caller must agree with
# CPython bit-for-bit.


def fib_rec(n):
    if n <= 1:
        return n
    return fib_rec(n - 1) + fib_rec(n - 2)


def fib_iter(n):
    a = 0
    b = 1
    for _ in range(n):
        nxt = a + b
        a = b
        b = nxt
    return a


def double_steps(n):
    if n == 0:
        return 1
    half = double_steps(n - 1)
    return half + half


def cancel_wide(x):
    # Intermediate exceeds 2**53 (10**18) yet stays inside i64 and returns 7.
    return (x * 1000000000) - (x * 1000000000) + 7


def mul_pair(a, b):
    return a * b


def sub_pair(a, b):
    return a - b


def negate(x):
    return -x


def inc(x):
    return x + 1


def is_product_gt(a, b, limit):
    return a * b > limit


def is_product_eq(a, b, target):
    return a * b == target


def add_bool(flag):
    return flag + 10


def sum_range_step(start, end, step):
    total = 0
    for k in range(start, end, step):
        total = total + k
    return total


def mutate_then_overflow(xs, n):
    # Must not replay the list write when double_steps(n) overflows i64.
    xs[0] = xs[0] + 1
    return double_steps(n)


print(fib_rec(0), fib_rec(1), fib_rec(20))
print(fib_iter(10), fib_iter(80), fib_iter(100))

# Small, crosses 2**53 return boundary (53), and crosses i64 inside recursion (64, 70).
print(double_steps(10))
print(double_steps(52))
print(double_steps(53))
print(double_steps(63))
print(double_steps(64))
print(double_steps(70))

print(cancel_wide(1000000000))
print(mul_pair(1000, 2000))
print(mul_pair(1000000000, 1000000000))
print(mul_pair(10000000000, 10000000000))
print(mul_pair(-10000000000, -10000000000))

big = double_steps(80)
print(sub_pair(10, 25))
print(sub_pair(big, 1))
print(sub_pair(-big, big))

print(negate(42), negate(-42), negate(0))
print(negate(double_steps(53)))
print(negate(-double_steps(63)))

# Legacy exact wide int() feeding a specialized function.
legacy = int("9007199254740992")
print(inc(legacy))
print(inc(big))
print(inc(5))

# Bool return with small, wide-i64, and BigInt-overflow products.
print(is_product_gt(10, 20, 150))
print(is_product_gt(100000, 200000, 100))
print(is_product_eq(1000000000, 1000000000, 1000000000000000000))
print(is_product_eq(10000000000, 10000000000, 100000000000000000000))
print(is_product_eq(-10000000000, 10000000000, 100000000000000000000))
print(add_bool(True), add_bool(False))

# Range loops: ascending, descending, large step overflow.
print(sum_range_step(0, 10, 2))
print(sum_range_step(10, -5, -3))
print(sum_range_step(0, 1000000000000000000, 100000000000000000))

# Side-effect safety: mutation must run once even on overflow replay.
counter = [0]
val1 = mutate_then_overflow(counter, 10)
val2 = mutate_then_overflow(counter, 70)
print(counter[0], val1, val2)
