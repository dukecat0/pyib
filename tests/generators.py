# Generators.
#
# Every other unit keeps its frame in allocas, which is fine because the frame
# dies when the function returns. A generator's does not: it suspends at each
# `yield` and the next step picks up where it left off, so the locals, the
# operand stack, and any loop's iterator state all have to outlive the call.
#
# So a generator's frame lives on the heap and the body becomes a state machine:
# the entry block switches on a resume index, `YIELD_VALUE` records the next one
# and returns, and falling off the end reports "done". Calling a generator
# function builds one without running the body.


def pair():
    yield 1
    yield 2
    yield 3


def with_args(n):
    yield n
    yield n + 1


def over_range(n):
    # A loop spanning a yield: the iterator's position lives in the frame, or
    # it would restart from zero on every resume.
    yield "start"
    for i in range(n):
        yield i * 2
    yield "end"


def running(items):
    # State carried across a suspension.
    total = 0
    for value in items:
        total = total + value
        yield total


def strings():
    yield "a"
    yield "bc"


for v in pair():
    print(v)
for v in with_args(5):
    print(v)
for v in over_range(3):
    print(v)
for v in running([1, 2, 3]):
    print(v)
for v in strings():
    print(v, len(v))

# Held in a local, driven in the same block.
def drive():
    gen = with_args(10)
    out = 0
    for v in gen:
        out = out + v
    return out


print(drive())

# Two generators of the same function, each driven where it is built. A
# generator has to reach its loop with a compile-time tag; held across a block
# boundary the tag is dropped, and rather than read the generator id as a list
# id the loop traps. So each one is iterated directly.
def two():
    a = 0
    for v in with_args(1):
        a = a + v
    b = 0
    for v in with_args(100):
        b = b + v
    return a * 1000 + b


print(two())

# A generator that yields nothing at all.
def empty():
    if False:
        yield 1


count = 0
for v in empty():
    count = count + 1
print(count)

# Generator *methods*. Dispatch merges its branches into one value, so the tag
# has to be put back when every implementation is a generator -- otherwise the
# loop cannot tell it is driving a generator rather than indexing a sequence.
class Source:
    def __init__(self, limit):
        self.limit = limit

    def values(self):
        for i in range(self.limit):
            yield i * 3

    def labelled(self):
        yield "first"
        yield "second"


s = Source(3)
for v in s.values():
    print(v)
for v in s.labelled():
    print(v)


# Two classes defining the same generator method, so the call really dispatches.
class Other:
    def __init__(self, limit):
        self.limit = limit

    def values(self):
        yield self.limit
        yield self.limit + 1


def drive_values(holder):
    out = 0
    for v in holder.values():
        out = out + v
    return out


print(drive_values(Source(3)))
print(drive_values(Other(10)))


# Yielding from inside a loop over something that is not a range. The operand
# stack has to survive the suspension: the loop's iterator marker sits on it,
# and `FOR_ITER` pops that marker on every resume. Zeroing `sp` on entry (right
# for an ordinary unit, wrong for a generator, whose `sp` lives in the saved
# frame) threw it away and the element load faulted on a null buffer.
def each(items):
    for v in items:
        yield v


for v in each([1, 2, 3]):
    print(v)
for v in each(["a", "b"]):
    print(v)


def built():
    xs = [10, 20]
    for v in xs:
        yield v


for v in built():
    print(v)


# A generator driving another generator: the outer one suspends mid-way through
# the inner one's loop, so the inner marker makes the round trip too.
def nested(n):
    for i in range(n):
        for v in with_args(i * 10):
            yield v


for v in nested(2):
    print(v)


# Over a dict, and over a tuple.
def keys_of(mapping):
    for k in mapping:
        yield k


for k in keys_of({"x": 1, "y": 2}):
    print(k)
for v in each((7, 8)):
    print(v)


# An exhausted generator, driven again after later generators have been built.
#
# This is the one case the generator table's free list can get wrong. A
# generator that runs off the end has its frame freed and its row recycled, so
# `spent` below names a row that `reused` is now living in -- and a handle that
# only carried a row index would drive *that* generator instead of reporting
# done. What stops it is the generation the handle carries beside the index: it
# is bumped when the row is released, so a handle to the previous occupant no
# longer matches, and the mismatch reads as "finished", which is what an
# exhausted generator is. CPython raises StopIteration here and prints nothing.
spent = pair()
for v in spent:
    print(v)

reused = with_args(5)
for v in reused:
    print(v)
for v in spent:
    print("a spent generator yielded", v)

# And one abandoned part-way, whose row is *not* released -- the collector's to
# reclaim, not the free list's. What matters here is that the generators built
# after it are unaffected.
abandoned = pair()
for v in abandoned:
    print(v)
    break
for v in pair():
    print(v)
