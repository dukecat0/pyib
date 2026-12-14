# Native i64 loops: every way out of the fast path must agree with CPython.


def sum_range(n):
    total = 0
    for k in range(n):
        total = total + k
    return total


def grows_past_doubles():
    # Leaves the exactly-representable range partway: the loop is replayed
    # on the tagged path and the result is a BigInt.
    total = 0
    for k in range(0, 10**17, 10**15):
        total = total + k
    return total


def factorial(n):
    product = 1
    for i in range(1, n + 1):
        product = product * i
    return product


def seeded_big():
    total = 10**20
    for k in range(10):
        total = total + k
    return total


def with_break(limit):
    total = 0
    count = 0
    for k in range(1000):
        if k > limit:
            break
        total = total + k
        count = count + 1
    return total, count


def counting_down():
    total = 0
    for k in range(100, -100, -3):
        total = total - k * 2
    return total


def nested(n):
    grand = 0
    for i in range(n):
        inner = 0
        for j in range(i):
            inner = inner + j * i
        grand = grand + inner
    return grand


def nested_overflow():
    rows = []
    for i in range(4):
        acc = 0
        for j in range(1, 40):
            acc = acc + 10 ** (i * 5) * j * j
        rows.append(acc)
    return rows


def side_counter():
    # A second variable written each iteration before the overflow: the
    # replay must not see the native loop's partial writes.
    steps = 0
    value = 1
    for k in range(80):
        steps = steps + 1
        value = value + value
    return steps, value


print(sum_range(0), sum_range(1), sum_range(10), sum_range(100000))
print(grows_past_doubles())
print(factorial(10), factorial(25), factorial(30))
print(seeded_big())
print(with_break(10), with_break(5000))
print(counting_down())
print(nested(30))
print(nested_overflow())
print(side_counter())

total = 0
for k in range(1000000):
    total = total + k
print(total)

big = 2**52
for k in range(5):
    big = big + k
print(big)
