"""`==`/`!=` where a side's tag is only known at run time (an `n % i` result
that may be a BigInt, a callback's argument): two inline numbers compare as
numbers -- int with float, bool with int, signed zeros, NaN -- and BigInts,
strings, containers and objects still compare structurally."""


def same(p):
    a, b = p
    return a == b, a != b


def is_prime(n):
    factors = 0
    for i in range(2, n):
        if n % i == 0:
            factors += 1
    return factors == 0


nan = float("nan")
values = [0, 1, -1, True, False, 1.0, 0.0, -0.0, 2.5, nan, 100000000000000000000, 100000000000000000000, 1180591620717411303424, "1", (1,), [1], None]
for a in values:
    print("".join("T" if same((a, b))[0] else "." for b in values), [same((a, b))[1] for b in values].count(True))
print(sum(1 for n in range(2, 300) if is_prime(n)))


class Point:
    def __init__(self, x):
        self.x = x

    def __eq__(self, other):
        return isinstance(other, Point) and self.x == other.x


print(same((Point(1), Point(1))), same((Point(1), 1)), same((1, Point(1))))
