# Default arguments.
def add(a, b=2):
    return a + b


print(add(1))
print(add(1, 5))

# Several defaults, filled right to left.
def span(a, b=10, c=100):
    return a + b + c


print(span(1))
print(span(1, 20))
print(span(1, 20, 300))


# Keyword arguments, in and out of declaration order.
def label(first, second):
    return first + "-" + second


print(label("a", "b"))
print(label("a", second="b"))
print(label(first="a", second="b"))
print(label(second="b", first="a"))


# Keywords combined with defaults, skipping a middle parameter.
def describe(name, prefix="<", suffix=">"):
    return prefix + name + suffix


print(describe("x"))
print(describe("x", "["))
print(describe("x", suffix="]"))
print(describe("x", suffix="]", prefix="["))
print(describe(name="x", suffix="!"))


# Defaults of every constant type.
def kinds(a=1, b="text", c=True, d=None):
    print(a)
    print(b)
    print(c)
    print(d)


kinds()
kinds(2)
kinds(2, "other")
kinds(d="filled")
kinds(c=False, a=9)


# A default that is never overridden, alongside a mixed-type return.
def maybe(flag, fallback=None):
    if flag:
        return "yes"
    return fallback


print(maybe(True))
print(maybe(False))
print(maybe(False, "no"))
print(maybe(False) is None)


# Keyword arguments to a function called in a loop.
def scale(value, factor=2):
    return value * factor


total = 0
for i in range(4):
    total = total + scale(i, factor=3)
print(total)

total = 0
for i in range(4):
    total = total + scale(i)
print(total)


# Nested calls, each using keywords.
def outer(x, pad=1):
    return inner(x, extra=pad) + pad


def inner(x, extra=0):
    return x + extra


print(outer(5))
print(outer(5, pad=10))
print(outer(x=5, pad=2))


# Defaults referencing earlier-defined constants still work positionally.
def clamp(value, low=0, high=10):
    if value < low:
        return low
    if value > high:
        return high
    return value


print(clamp(-5))
print(clamp(50))
print(clamp(5))
print(clamp(50, high=100))
print(clamp(-5, low=-100))
