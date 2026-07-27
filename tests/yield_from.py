# `yield from`.
#
# 3.12 lowers it to a two-instruction loop: `SEND` steps the sub-iterator and
# either falls through to a `YIELD_VALUE` that re-yields the item, or jumps to
# `END_SEND` carrying the sub-iterator's result. Both edges are the same depth,
# which is what lets the emitter push once and branch twice.


def inner():
    yield 1
    yield 2


def outer():
    yield 0
    yield from inner()
    yield 3


for v in outer():
    print(v)


# Delegating to a generator that yields nothing: the first `SEND` already
# reports done, so the yield edge never runs.
def empty():
    if False:
        yield 1


def around_empty():
    yield "before"
    yield from empty()
    yield "after"


for v in around_empty():
    print(v)


# Two delegations in one generator, so the frame holds two sets of sub-iterator
# state and each `SEND` has to find its own.
def twice():
    yield from inner()
    yield from inner()


total = 0
for v in twice():
    total = total + v
print(total)


# Chained delegation: the middle generator is both a delegator and a
# sub-iterator, and every item makes two hops.
def middle():
    yield from inner()
    yield 9


def top():
    yield from middle()


for v in top():
    print(v)


# Sequences, not generators. `yield from` counts these the way a `for` loop
# does, and the position lives in the frame -- it spans a suspension by
# construction, so an alloca would restart it from zero on each resume.
def over_list():
    yield from [10, 20, 30]


def over_tuple():
    yield from (4, 5)


def over_range(n):
    yield from range(n)


def over_dict(mapping):
    yield from mapping


def over_argument(items):
    yield "start"
    yield from items
    yield "end"


for v in over_list():
    print(v)
for v in over_tuple():
    print(v)
for v in over_range(4):
    print(v)
for v in over_dict({"a": 1, "b": 2}):
    print(v)
for v in over_argument([7, 8]):
    print(v)
for v in over_argument([]):
    print(v)


# Mixed element types, so the item's tag really is only known at runtime.
def mixed():
    yield from ["a", 2, True]


for v in mixed():
    print(v)


# Delegation inside a loop: a fresh sub-iterator each time round, driven from
# the same `SEND`.
def repeated(n):
    for i in range(n):
        yield from [i, i * 10]


for v in repeated(3):
    print(v)


# A `for` loop and a `yield from` in the same generator, each with its own
# iterator slots in the frame.
def both(items):
    for item in items:
        yield item
    yield from items


for v in both([1, 2]):
    print(v)


# The value of the expression is the sub-generator's `return` value, which is
# not part of what it yields.
def returns_value():
    yield "y"
    return "done"


def collects():
    result = yield from returns_value()
    yield result


for v in collects():
    print(v)


# State carried across the delegation, to pin that the locals survive the
# suspensions inside it.
def counted(items):
    seen = 0
    yield from items
    seen = seen + 1
    yield seen


for v in counted([1, 2]):
    print(v)


# A generator method delegating to another generator.
class Source:
    def __init__(self, limit):
        self.limit = limit

    def values(self):
        yield from range(self.limit)

    def labelled(self):
        yield "first"
        yield from self.values()


s = Source(3)
for v in s.labelled():
    print(v)


# Driven from inside a function rather than at module level.
def drive():
    out = 0
    for v in twice():
        out = out + v
    return out


print(drive())
