# NotImplemented singleton semantics
print(NotImplemented)
print(repr(NotImplemented))
print(str(NotImplemented))
print(bool(NotImplemented))
print(NotImplemented is NotImplemented)
print(NotImplemented == NotImplemented)
print(NotImplemented != NotImplemented)
print(NotImplemented == None)
print(NotImplemented is None)
print(type(NotImplemented).__name__)


class Scalar:
    def __init__(self, v):
        self.v = v

    def __repr__(self):
        return f"Scalar({self.v})"

    def __add__(self, other):
        if isinstance(other, Scalar):
            return Scalar(self.v + other.v)
        return NotImplemented

    def __radd__(self, other):
        if isinstance(other, int):
            return Scalar(other + self.v)
        return NotImplemented

    def __sub__(self, other):
        if isinstance(other, Scalar):
            return Scalar(self.v - other.v)
        return NotImplemented

    def __rsub__(self, other):
        if isinstance(other, int):
            return Scalar(other - self.v)
        return NotImplemented

    def __eq__(self, other):
        if isinstance(other, Scalar):
            return self.v == other.v
        return NotImplemented

    def __lt__(self, other):
        if isinstance(other, Scalar):
            return self.v < other.v
        return NotImplemented

    def __gt__(self, other):
        if isinstance(other, Scalar):
            return self.v > other.v
        return NotImplemented


class Wrapper:
    def __init__(self, v):
        self.v = v

    def __repr__(self):
        return f"Wrapper({self.v})"

    def __add__(self, other):
        return NotImplemented

    def __radd__(self, other):
        if isinstance(other, Scalar):
            return Scalar(other.v + self.v * 10)
        return NotImplemented

    def __eq__(self, other):
        if isinstance(other, Scalar):
            return self.v == other.v
        if isinstance(other, Wrapper):
            return self.v == other.v
        return NotImplemented

    def __gt__(self, other):
        if isinstance(other, Scalar):
            return self.v > other.v
        return NotImplemented

    def __lt__(self, other):
        if isinstance(other, Scalar):
            return self.v < other.v
        return NotImplemented


class Refuser:
    def __add__(self, other):
        return NotImplemented

    def __radd__(self, other):
        return NotImplemented

    def __eq__(self, other):
        return NotImplemented

    def __lt__(self, other):
        return NotImplemented

    def __gt__(self, other):
        return NotImplemented


class InPlaceFallback:
    def __init__(self, v):
        self.v = v

    def __iadd__(self, other):
        if isinstance(other, int) and other > 0:
            self.v += other
            return self
        return NotImplemented

    def __add__(self, other):
        return InPlaceFallback(self.v + 100)


# Binary forward + reflected fallback via NotImplemented
s = Scalar(3)
w = Wrapper(4)
print(s + Scalar(5))
print(2 + s)
print(s + w)
print(10 - s)

# Both return NotImplemented -> TypeError
r = Refuser()
try:
    _ = r + 1
    print("BAD: r + 1 succeeded")
except TypeError:
    print("r + 1 TypeError")

try:
    _ = 1 + r
    print("BAD: 1 + r succeeded")
except TypeError:
    print("1 + r TypeError")

try:
    _ = r + s
    print("BAD: r + s succeeded")
except TypeError:
    print("r + s TypeError")

# In-place fallback when __iadd__ returns NotImplemented
ip = InPlaceFallback(1)
ip += 5
print("ip1:", ip.v)
ip += 0
print("ip2:", ip.v)

# Equality fallback via NotImplemented (direct + container)
print("eq1:", s == Scalar(3))
print("eq2:", s == Wrapper(3))
print("eq3:", s == Wrapper(9))
print("ne1:", s != Wrapper(3))
print("ne2:", s != Wrapper(9))
print("eq_refuser_self:", r == r)
print("eq_refuser_other:", r == Refuser())
print("ne_refuser_self:", r != r)
print("ne_refuser_other:", r != Refuser())
print("eq_in_list:", Scalar(3) in [Wrapper(1), Wrapper(3)])

# Ordering fallback via NotImplemented
print("lt_fallback:", Scalar(3) < Wrapper(5))
print("gt_fallback:", Scalar(5) > Wrapper(3))
try:
    _ = r < Refuser()
    print("BAD: r < r succeeded")
except TypeError:
    print("r < r TypeError")

try:
    _ = s < r
    print("BAD: s < r succeeded")
except TypeError:
    print("s < r TypeError")
