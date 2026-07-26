# List comprehensions.
#
# 3.12 inlines a comprehension into the enclosing frame rather than giving it
# its own code object, so it borrows the loop variable's slot: it saves the old
# value with `LOAD_FAST_AND_CLEAR` and stores it back after `END_FOR`. Only
# that opcode and `LIST_APPEND` were new -- the surrounding `SWAP`, `FOR_ITER`,
# and `END_FOR` are the ordinary `for` loop machinery, and pyib's iterator
# already keeps CPython's stack discipline, which is what makes the depths in
# `SWAP 2` and `LIST_APPEND 2` line up.


def double_all(items):
    return [x * 2 for x in items]


def above(items, limit):
    return [x for x in items if x > limit]


nums = [1, 2, 3, 4]
print(double_all(nums))
print(above(nums, 2))
print(above(nums, 99))

# Over strings, with a method call in the element expression.
print([s.upper() for s in ["a", "bc"]])
print([len(s) for s in ["a", "bc", "def"]])
print([s + "!" for s in ["x", "y"]])

# The loop variable is borrowed from the enclosing scope and put back.
x = "kept"
squares = [x * x for x in nums]
print(squares)
print(x)

# A name that was never bound before the comprehension is still only the
# comprehension's, and stays usable after it.
fresh = [item for item in nums]
print(fresh)

# Empty source, and a result fed straight into something else.
print([v for v in []])
print(sum([v for v in nums]))
print(len([v for v in nums if v > 1]))

# Nested loops, in source order.
print([a + b for a in ["p", "q"] for b in ["1", "2"]])

# Over a dict, which iterates its keys.
counts = {"a": 1, "b": 2}
print([k for k in counts])
print([counts[k] for k in counts])

# Over a range, and over a tuple.
print([i * i for i in range(4)])
print([t for t in (10, 20)])

# Inside a method, where the loop variable shares a frame with `self`.
class Holder:
    def __init__(self, values):
        self.values = values

    def scaled(self, factor):
        return [v * factor for v in self.values]


print(Holder([1, 2, 3]).scaled(3))

# The shape platformdirs uses: a comprehension over a split, calling a method
# on each part.
def prefixed(text, sep):
    return [part + "/app" for part in text.split(sep)]


print(prefixed("/usr/local/share:/usr/share", ":"))
