# The dunder methods a class defines, and where they are dispatched from.
#
# `Tag::Object` deliberately does not record *which* class an instance is, so
# every one of these is a runtime dispatch on the object's class id. Two of them
# cannot be decided at the call site at all: `print([a, b])` renders its
# elements inside `runtime/print.c` and `[a] == [b]` recurses into
# `pyib_deep_equal`, both with the emitter long gone. The module registers a
# dispatch function with each, which is why the direct and the nested case
# cannot disagree -- and why both are tested here.
#
# Before this, every case below printed the instance's raw payload: `print(a)`
# gave `0.0` and `a == b` was `False` for two equal instances. Silent, and wrong.
#
# What is *not* here: a class defining neither `__str__` nor `__repr__`. CPython
# prints `<__main__.C object at 0x7f...>`, whose address no compiled binary can
# reproduce, so that case cannot match and is not meant to.

results = []


class Point:
    def __init__(self, x, y):
        self.x = x
        self.y = y

    def __str__(self):
        return "Point(" + str(self.x) + ", " + str(self.y) + ")"

    def __repr__(self):
        return "P<" + str(self.x) + "," + str(self.y) + ">"

    def __eq__(self, other):
        return self.x == other.x and self.y == other.y

    def __len__(self):
        return self.x + self.y


class ReprOnly:
    def __init__(self, n):
        self.n = n

    # No `__str__`. CPython falls back to `__repr__` for `str()` and for
    # `print`, which is the rule this has to reproduce.
    def __repr__(self):
        return "ReprOnly(" + str(self.n) + ")"


class Sized:
    def __init__(self, n):
        self.n = n

    def __len__(self):
        return self.n


# `__str__` directly, and `__repr__` through a container.
a = Point(1, 2)
b = Point(1, 2)
c = Point(3, 4)
print(a)
print([a, c])
print((a, c))

# A dict renders both its keys and its values with repr.
print({"first": a})

# Nested one level deeper, so the runtime recurses through a container into a
# container before reaching the instance.
print([[a], [c]])

# `__eq__`, directly and through a container. Two distinct instances holding
# equal attributes are equal; the same pair inside lists must agree.
print(a == b, a == c)
print([a] == [b], [a] == [c])
print(a != b, a != c)

# The identity case: a class with no `__eq__` compares by identity, which is
# CPython's default and what the dispatch falls back to.
s = Sized(2)
t = Sized(2)
print(s == s, s == t)

# `str()` on a class that defines only `__repr__` uses it.
r = ReprOnly(7)
print(r)
print([r])
print(str(r))

# `__len__`, on a class that also defines other dunders and on one that does not.
print(len(a), len(c), len(Sized(9)))

# Through a function, so the receiver's tag arrives from a parameter rather than
# from the construction site.
def describe(value):
    return str(value)


def compare(left, right):
    return left == right


print(describe(a))
print(compare(a, b), compare(a, c))

# In a list built by appending, which is how the element type reaches the
# printer for the nested case.
points = []
points.append(Point(5, 6))
points.append(Point(7, 8))
print(points)
print(len(points))
for point in points:
    results.append(str(point))
print(results)
