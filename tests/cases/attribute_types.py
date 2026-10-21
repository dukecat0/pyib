# What an instance attribute holds, and what knowing it is worth.
#
# `Tag::Object` does not record which class an instance is -- the slot table is
# indexed by class id at runtime -- so an attribute's type cannot be read off
# its receiver. It is joined by *name* instead, over every store in the program:
# two classes that disagree about `items` join to nothing, and a name a class
# body also binds as a method, a property or a constant is refused outright,
# because none of those is a store.
#
# Until that join existed, `self.items` was `Top` however plainly `__init__`
# assigned a `set()` to it, and every operation on one was dispatched on the tag
# the value happened to carry. Where an arm was missing, it was dispatched on a
# *guess*: `self.items.update(xs)` was emitted as a **list**'s `update` and
# silently did nothing, which is the shape below that has no loud failure mode
# at all.
#
# The set operators are here for a different reason. pyib reproduces CPython's
# set iteration order, and a union, an intersection and a difference each build
# their result by a route CPython chose deliberately -- which side is walked,
# whether the table is resized once up front or grown as it fills. Getting the
# members right and the route wrong prints a correct set in an order CPython
# does not use, and `tests/fuzz_programs.py` is what noticed.


class Bag:
    def __init__(self):
        self.items = set()
        self.log = []
        self.label = "bag"
        self.count = 0

    # A method whose name a *builtin* also has, on an attribute whose name a
    # builtin also has. Both are decided by the attribute's type now.
    def update(self, values):
        self.items.update(values)
        return sorted(self.items)

    def pop(self):
        return self.log.pop()

    def shout(self):
        # A string attribute repeated. `s * 2` on an unsettled operand applied
        # the machine multiply to the string's row id and printed a number.
        return self.label * 2

    def bump(self):
        self.count += 1
        return self.count


bag = Bag()
print(bag.update([1, 2]))
print(bag.update([2, 3]))
print(bag.update({4, 1}))
bag.log.append("a")
bag.log.append("b")
print(bag.pop(), bag.pop())
print(bag.shout())
print(bag.bump(), bag.bump())
print(len(bag.items), 3 in bag.items, 9 in bag.items)


# Two classes that disagree about a name: the join is nothing, and every
# operation on `holding` goes back to the runtime tag -- which still has to be
# right. It is a *different* name from `Bag.items` on purpose: a name the join
# cannot settle, whose method a class also defines, is the half of this that is
# still open. `self.items.update(xs)` in a program where some other class
# assigns a number to `items` has no tag to dispatch on and no arity to settle
# it either, so it resolves to the class's `update` and calls itself. Loud, and
# not something a differential test can hold.
class Tally:
    def __init__(self):
        self.holding = 0
        # `label` is a string in `Bag` and a number here, so the join gives it
        # up and `bag.shout()` goes back to the runtime tag -- which is the arm
        # that has to be right whatever the lattice says.
        self.label = 7

    def add(self, n):
        self.holding += n
        return self.holding


tally = Tally()
print(tally.add(2), tally.add(3))
print(sorted(bag.items))


# Set algebra through attributes, where neither side is a name the compiler can
# settle, and the same algebra on locals beside it.
class Pair:
    def __init__(self, left, right):
        self.left = set(left)
        self.right = set(right)

    def union(self):
        return self.left | self.right

    def both(self):
        return self.left & self.right

    def only_left(self):
        return self.left - self.right

    def either(self):
        return self.left ^ self.right


pair = Pair([-3, -1, 0], [-4, -3, -2, 8])
print(list(pair.union()))
print(list(pair.both()))
print(list(pair.only_left()))
print(list(pair.either()))
print(list(pair.union() - set()))
print(list({-3, -1, 0} | {-4, -3, -2, 8}))
print(list({-3, -1, 0} & {-4, -3, -2, 8}))
print(list({-3, -1, 0} - {-4, -3, -2, 8}))
print(list({-3, -1, 0} ^ {-4, -3, -2, 8}))

# The same operators as *methods*, which take any iterable rather than a set.
# A list argument used to be handed to the runtime as a set id.
print(sorted(pair.left.union([7, 8])))
print(sorted(pair.left.intersection([-3, 5])))
print(sorted(pair.left.difference([-3])))
print(sorted(pair.left.symmetric_difference([-3, 5])))
print(pair.left.issubset([-3, -1, 0, 1]), pair.left.issuperset([-3]))


# A list parameter whose elements feed an attribute cycle. The first parameter
# pass knows `path` is a list before it knows what the list holds. That partial
# observation must be replaced on the next pass; keeping it forever leaves
# `node.visits` unknown in both this function and `score`, despite the integer
# initializer and the only caller passing a list of Nodes.
class Node:
    def __init__(self):
        self.visits = 0

    def score(self):
        return self.visits * 2

    def play(self):
        child = Node()
        path = [self]
        path.append(child)
        self.update_path(path)
        return child.score()

    def update_path(self, path):
        for node in path:
            node.visits += 1


root = Node()
print(root.play(), root.play(), root.score())
