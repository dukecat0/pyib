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


# Not covered here: a generator that drives *another* generator inside its own
# body. That suspends the outer one mid-way through the inner one's loop, and
# the inner generator's marker does not survive the round trip correctly -- see
# the generators entry in TODO.md.
