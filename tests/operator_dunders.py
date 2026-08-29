# Operator overloading, and calling an instance.
#
# Python asks the left operand's type for `__add__` and the right one's for
# `__radd__`, and pyib can ask neither at compile time: an instance attribute
# has no type in the lattice, so `self.points[i] * basis` arrives with both
# sides unsettled. The question is asked of the runtime tag instead, with the
# ordinary numeric path as one arm of the same branch.
#
# What made this urgent is the arm that is *not* a dunder. Arithmetic on an
# unsettled value applies the machine operation to the payload, so an instance
# with no matching method came back as a number computed from its row id --
# `2 * v` printed `0.0` for a class defining `__mul__` but not `__rmul__`, with
# nothing said. That case now traps naming the method it looked for, which is
# why it cannot appear in a differential test: see `tests/unguarded_errors.py`.
#
# `spl(t)` is the other half. An instance is callable when its class defines
# `__call__`, and Codon's `chaos` is built on both: a `Spline` called like a
# function, and a `GVector` with `__add__`, `__sub__`, `__mul__`, and
# `__rmul__ = __mul__` -- a method bound under a second name in the class body.


class V:
    def __init__(self, x, y):
        self.x = x
        self.y = y

    def __add__(self, other):
        return V(self.x + other.x, self.y + other.y)

    def __sub__(self, other):
        return V(self.x - other.x, self.y - other.y)

    def __mul__(self, k):
        return V(self.x * k, self.y * k)

    # The class-body alias, which is how Python spells "these are the same
    # method". Without it `2 * v` had no method to reach.
    __rmul__ = __mul__

    def __str__(self):
        return "V(" + str(self.x) + ", " + str(self.y) + ")"


a = V(1, 2)
b = V(10, 20)
print(a + b)
print(b - a)
print(a * 3)
print(3 * a)

# Through values the lattice cannot name: a list element, and an attribute.
class Cloud:
    def __init__(self, points):
        self.points = points

    def centre(self):
        total = V(0, 0)
        for point in self.points:
            total = total + point
        return total * (1.0 / len(self.points))

    def spread(self):
        return self.points[1] - self.points[0]


cloud = Cloud([a, b, V(4, 4)])
print(cloud.centre())
print(cloud.spread())
print(cloud.points[0] * 2, 2 * cloud.points[0])

# The same operators on ordinary values, in the same program, still mean what
# they always did -- which is the arm the branch falls through to.
print(1 + 2, 3 * 4, 10 - 3, 7 % 3, 7 // 2, 2 ** 5, 9 / 2)
print("ab" * 2, "a" + "b", [1] + [2], [0] * 3)


# An instance called like a function.
class Scale:
    def __init__(self, factor):
        self.factor = factor

    def __call__(self, value):
        return value * self.factor


class Greet:
    def __call__(self, name="world"):
        return "hi " + name


double = Scale(2)
print(double(21))
print(Greet()(), Greet()("there"))

# Through a value, which is where `chaos` reaches one: a callable held in a
# list behind an attribute, called by subscripting it.
class Pipeline:
    def __init__(self):
        self.stages = [Scale(2), Scale(5)]

    def run(self, index, value):
        return self.stages[index](value)


pipeline = Pipeline()
print(pipeline.run(0, 3), pipeline.run(1, 3))


# Handed to a plain function, beside a lambda, so one call site takes both.
def apply(f, value):
    return f(value)


print(apply(double, 4), apply(lambda v: v + 1, 4))

# Deliberately not here: a `__call__` that is a *generator*. The call goes
# through the runtime dispatch, which merges its arms into an untagged value, so
# the loop that would drive it has no way to know it is driving a generator --
# `list(Counting()(4))` traps naming the problem rather than answering. Loud,
# and the shape nothing in the corpus needs yet.

# `print`'s own keywords, which `chaos` needs for `print("r", end="")`.
print("a", end="")
print("b")
print(1, 2, 3, sep="-")
print("x", "y", sep="", end="!\n")
parts = ["p", "q"]
delimiter = "/"
print(parts[0], parts[1], sep=delimiter)
print("none-means-default", sep=None, end=None)
