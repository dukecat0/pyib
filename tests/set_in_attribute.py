# A set the compiler cannot see the type of.
#
# An instance attribute has no type in the lattice — `self.items` is `Top`
# whatever was assigned to it — so every operation on one is a runtime dispatch
# on the tag the value carries. Three of those dispatches had no arm for a set,
# and a value with no arm does not fail: it falls into the *list* arm and reads
# a set's row id out of the list table. `len(self.items)` came back 0 for a set
# with two things in it, `x in self.items` trapped or lied, and `self.items.add`
# was compiled as a Tk menu's `add` — in a program with no GUI in it — so the
# element quietly went nowhere.
#
# Every line here is one CPython and pyib have to agree on, and the shapes are
# ordinary: a set built in `__init__`, added to from a method, measured, and
# asked about. What made them hard to see is that none of them is *wrong* on a
# set the compiler can name — a local one works — so the bug only appears once
# the set is behind an attribute, which is where sets usually live.


class Bag:
    def __init__(self):
        self.items = set()
        self.seeded = {7, 8}

    def put(self, value):
        self.items.add(value)

    def size(self):
        return len(self.items)

    def has(self, value):
        return value in self.items

    def drop(self, value):
        self.items.discard(value)


bag = Bag()
print(bag.size(), len(bag.seeded))

bag.put(1)
bag.put(2)
bag.put(1)
print(bag.size(), bag.has(1), bag.has(5))

bag.drop(1)
print(bag.size(), bag.has(1))

# The same set reached from outside the class, which is the same unsettled
# receiver by a different route.
bag.items.add(9)
print(len(bag.items), 9 in bag.items, 4 in bag.items)
print(sorted(bag.items))

# Read into a local first, so the value is one the compiler still cannot name
# but the attribute is not in the expression.
held = bag.items
held.add(4)
print(len(held), len(bag.items), 4 in held)


# A method whose name a builtin also has. The compiler used to resolve this by
# name alone and pick the *class*, so `self.items.add(value)` called `Store.add`
# again — until the stack ran out. The receiver's tag is what decides now, and
# it can only be decided while the program runs.
class Store:
    def __init__(self):
        self.items = set()

    def add(self, value):
        self.items.add(value)
        return len(self.items)


store = Store()
print(store.add("a"), store.add("b"), store.add("a"))
