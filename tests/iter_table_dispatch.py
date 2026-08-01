# Sizing an iterator whose tag is only known at runtime.
#
# The loop setup has to turn the iterable into a count to stop at, and which
# table holds that count depends on the tag: a list or tuple ends at its
# length, a dict at its key count, a string at its character count, and
# anything else is a range carrying its own stop bound. Each of those is read
# by indexing a table with the iterable's *payload*, which is only an index
# into that table when the tag agrees.
#
# So every arm has to be a branch. Computing all of them and selecting the
# right one reads the wrong tables too, and the read is what faults -- long
# before the select would have thrown the value away.


def running(items):
    total = 0
    for value in items:
        total = total + value
        yield total


def keys_of(mapping):
    for k in mapping:
        yield k


def chars_of(text):
    for c in text:
        yield c


# Defined, never instantiated. An instance keeps its attributes in a dict, so
# a class in the program is what makes the compiler emit the dict arm at all --
# but nothing here builds a dict, so the dict table is never allocated and
# stays a null pointer. Reading a dict length through it, only to discard the
# value, is a segfault; this class is the whole reason the loops below are
# worth compiling.
class NeverBuilt:
    def __init__(self, limit):
        self.limit = limit

    def scaled(self):
        return self.limit * 2


# The generator is what forces the runtime dispatch: its iterator state lives
# in the heap frame, so the loop cannot be specialised down to a known tag.
for v in running([1, 2, 3]):
    print(v)
for v in running((10, 20)):
    print(v)

# The other arms, in the same program, so a branch that guards the wrong way
# shows up as a wrong answer rather than staying unreached.
for k in keys_of({"x": 1, "y": 2}):
    print(k)
for c in chars_of("abc"):
    print(c)


# And with the dict table genuinely in use, to pin that guarding the read did
# not stop it happening when it should.
built = {"k": 5, "j": 6}
for k in keys_of(built):
    print(k, built[k])

total = 0
for v in running([4, 5, 6]):
    total = total + v
print(total)
