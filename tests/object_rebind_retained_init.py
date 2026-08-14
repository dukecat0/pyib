# The rebind reclamation, refused because a constructor keeps what it built.
#
# Separate from object_rebind.py for a reason worth stating: the summary is
# keyed by bare method name, so one `__init__` that stores `self` disqualifies
# every `__init__` in the program. Putting this class in the other file would
# switch the optimisation off there and quietly turn its adversarial cases into
# tests of nothing.
#
# `Construct` records its *arguments* as escaping and says nothing about the
# instance, so without asking `Receivers` about `__init__` the analysis would
# call this a fresh allocation the caller may own -- and the rebind would free
# an instance `built` still names.

built = []
values = []


class Registered:
    def __init__(self, n):
        self.n = n
        # The whole point: the instance is in a global before the constructor
        # returns, and nothing at the construction site says so.
        built.append(self)

    def next(self):
        return Registered(self.n + 1)

    def value(self):
        return self.n


def chained(n):
    # Reads exactly like object_rebind.py's reclaimable shape. It is not one:
    # every instance is in `built`, so freeing on rebind would empty rows the
    # global still points at.
    c = Registered(0)
    for i in range(n):
        c = c.next()
    return c.value()


print(chained(5))
print(len(built))
for item in built:
    values.append(item.value())
print(values)
