"""Arithmetic on values the compiler cannot type (callback arguments, tuple
elements), which takes the number-first arm: ints and bools, floats, mixed
pairs, the 2**53 boundary and promotion past it, signed floor division and
modulo, true division, zero divisors raising ZeroDivisionError, signed
zeros, and non-numbers still reaching their own paths. Float floor division
and modulo follow CPython's float_divmod (`1.0 // 0.1` is 9.0)."""


def apply(op, a, b):
    return op((a, b))


def add(p):
    a, b = p
    return a + b


def sub(p):
    a, b = p
    return a - b


def mul(p):
    a, b = p
    return a * b


def div(p):
    a, b = p
    return a / b


def floordiv(p):
    a, b = p
    return a // b


def mod(p):
    a, b = p
    return a % b


top = 9007199254740991  # 2**53 - 1, the largest small int
values = [0, 1, -1, 7, -7, 3, -3, True, False, 2.5, -0.0, 0.0, -1.5, 1e300, 2 ** 20 + 3, -(2 ** 20)]
for name, op in [("+", add), ("-", sub), ("*", mul), ("/", div), ("//", floordiv), ("%", mod)]:
    row = []
    for a in values:
        for b in values:
            try:
                r = apply(op, a, b)
                row.append(repr(r) + type(r).__name__[0])
            except ZeroDivisionError as e:
                row.append("Z")
            except OverflowError:
                row.append("O")
    print(name, " ".join(row))

pairs = [("ab", "cd"), ([1], [2]), ((1,), (2, 3)), ("x", 3), ([0], 2)]
for a, b in pairs:
    print(apply(add if not isinstance(b, int) else mul, a, b))
acc = 0
for k in range(100000):
    acc = apply(add, acc, k)
print(acc, apply(add, top - 1, 1), apply(sub, -(top - 1), 1), apply(floordiv, top, -2), apply(mod, -top, 10))
print(apply(mod, 1.0, 0.1), apply(floordiv, 1.0, 0.1), apply(mod, -0.0, 3.0), apply(floordiv, 5.0, -0.0001))
print(apply(mul, 0, -5), apply(mul, -0.0, 3), apply(mul, 0, -2.5), apply(mod, -7, 2.5), apply(floordiv, 7.5, -2))
