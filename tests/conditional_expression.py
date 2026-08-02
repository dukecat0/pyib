# Conditional expressions, and specifically the ones that leave a value live
# across a control-flow merge.
#
# `(a if c else b) + 1` on its own does not: CPython 3.12 duplicates the tail
# into both arms, so there is no merge to carry anything. It takes a larger
# surrounding expression -- `total + (x if c else y)` -- before the arms have to
# rejoin with a value in hand. That is the case the IR needs block parameters
# for, so it is the one worth pinning.


def pick(c, a, b):
    return (a if c else b) + 1


def nested(c, d, a, b, e):
    return (a if c else b) + (d if e else a)


def accumulate(n):
    total = 0
    i = 0
    while i < n:
        total = total + (i if i < 5 else 100)
        i = i + 1
    return total


def both_arms_call(c, n):
    return abs(n if c else -n) + len("ab")


def chained(c, d, x):
    return (1 if c else 2) + (3 if d else 4) + x


print(pick(1, 10, 20))
print(pick(0, 10, 20))

print(nested(1, 7, 3, 4, 0))
print(nested(0, 7, 3, 4, 1))
print(nested(1, 7, 3, 4, 1))

print(accumulate(0))
print(accumulate(1))
print(accumulate(5))
print(accumulate(10))

print(both_arms_call(1, -5))
print(both_arms_call(0, -5))

print(chained(1, 1, 100))
print(chained(0, 0, 100))
print(chained(1, 0, 100))

# Nested in a condition, so the merge feeds a branch rather than an operator.
def guarded(c, a, b):
    if (a if c else b) > 5:
        return "big"
    return "small"


print(guarded(1, 9, 1))
print(guarded(0, 9, 1))
print(guarded(1, 1, 9))
