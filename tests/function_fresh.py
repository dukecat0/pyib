# The interprocedural reclamation, widened from method calls to plain functions
# and to one level of local indirection.
#
# Before this, `p = make_point()` in a loop reclaimed nothing: a `CallStatic`
# target was not summarised at all, so its result was treated as owned
# elsewhere. And `def make(): p = Point(); return p` was not recognised as
# returning something fresh, because the returned value had to *be* the
# allocation. Both now qualify, so the two shapes below give their memory back
# where they once grew by one instance an iteration. See worklist.md Task 5.

class Point:
    def __init__(self, x, y):
        self.x = x
        self.y = y

    def total(self):
        return self.x + self.y


# A plain function returning the allocation directly -- the shape that already
# qualified, only it was a method before.
def make_direct(x):
    return Point(x, x * 2)


# The same, through one level of local indirection: `return p`, where `p` holds
# a fresh allocation and nothing else names it.
def make_via_local(x):
    p = Point(x, x * 2)
    return p


# `p = make_direct(i)` in a loop: the previous instance dies at each rebind.
def chained(n):
    total = 0
    p = make_direct(0)
    for i in range(n):
        p = make_direct(i)
        total = total + p.total()
    return total


# The same, through the local-indirection function.
def chained_local(n):
    total = 0
    p = make_via_local(0)
    for i in range(n):
        p = make_via_local(i)
        total = total + p.total()
    return total


print(chained(6))
print(chained_local(6))
