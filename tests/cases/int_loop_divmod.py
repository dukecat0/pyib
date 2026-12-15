# `//` and `%` inside native i64 loops: Python's rounding, and a zero divisor
# raising from the iteration that divides by it.


def count_divisors(n):
    factors = 0
    for i in range(2, n):
        if n % i == 0:
            factors += 1
    return factors


def signs():
    total = 0
    for a in range(-7, 8):
        for b in (-3, -2, 2, 3):
            total = total * 3 + a // b + a % b
    return total


def floor_sums(limit):
    q = 0
    r = 0
    for k in range(-limit, limit):
        q = q + k // 4
        r = r + k % -5
    return q, r


def divide_down(n):
    seen = 0
    for k in range(n, -3, -1):
        seen = seen + 100 // k
    return seen


def guarded(n):
    try:
        return divide_down(n)
    except ZeroDivisionError as exc:
        return "ZeroDivisionError: " + str(exc)


def mod_by_zero():
    acc = 0
    for k in range(5):
        try:
            acc = acc + 7 % (k - 2)
        except ZeroDivisionError:
            acc = acc + 1000
    return acc


print([count_divisors(n) for n in (2, 3, 12, 97, 360)])
print(signs())
print(floor_sums(50))
print(guarded(5))
print(mod_by_zero())

total = 0
for i in range(2, 2000):
    if count_divisors(i) == 0:
        total += 1
print(total)

big = 0
for k in range(1, 40):
    big = big + 10**15 // k
print(big)
