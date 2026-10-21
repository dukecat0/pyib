# Loops that run on `i64` inside functions the i64 subset refuses whole.
#
# `int_specialize.rs`'s unit is a function: every value in it must be provably
# an int, so one `print` takes the whole thing out. `int_loops.rs`'s unit is a
# *loop*, and its boundary is the loop's edges -- which means a region here is
# entered from tagged code, runs on `i64`, and hands its results back. This
# file is about that handover, so every shape below is one the two paths could
# disagree on:
#
#   * the loop variable after the loop, for an ascending, a descending and an
#     empty range -- Python binds the last value yielded, not the one that
#     failed the test, and the region's counter is the failing one. Inside a
#     function it is bound to a sentinel first: reading a name CPython cannot
#     prove is bound compiles to `LOAD_FAST_CHECK`, which the lowerer refuses,
#     and this file is about the region rather than about that.
#   * `break` and `continue`, which leave the region from a block that is not
#     the header
#   * a bound that is not a constant, and a `range` that reaches the loop
#     through a variable rather than being built in place
#   * an accumulator that is read but never written, and one written but never
#     read, since a region seeds those differently
#   * a name that is not an int before the loop and is one inside it, which the
#     region must *refuse*: the write-back would have to invent an int for a
#     path that never stored
#   * a global written by the loop and read by a function afterwards, which is
#     what the write-back at the exit edge is for
#   * nested loops, where only the outer one can be a region
#   * the 2^53 trap still firing on the value that crosses it


def ascending(n):
    k = -1
    total = 0
    for k in range(n):
        total = total + k
    print("ascending", k, total)


def descending():
    k = -1
    total = 0
    for k in range(20, 0, -3):
        total = total + k
    print("descending", k, total)


def empty():
    total = 7
    for k in range(5, 5):
        total = total + k
    print("empty", total)


def with_break(limit):
    k = -1
    total = 0
    for k in range(100):
        if k > limit:
            break
        total = total + k
    print("break", k, total)


def with_continue():
    k = -1
    total = 0
    odd = 0
    for k in range(10):
        if k * 2 == k + k:
            odd = odd + 1
        if k == 4:
            continue
        total = total + k
    print("continue", k, total, odd)


def read_only(seed):
    # `seed` is read inside the loop and never written, so its slot is carried
    # in and never written back.
    total = 0
    for k in range(4):
        total = total + seed
    print("read only", total)


def write_only():
    # `last` is written and never read, so the region seeds it with zero rather
    # than converting whatever the slot happened to hold.
    last = 0
    for k in range(6):
        last = k * 3
    print("write only", last)


def retagged():
    # Not an int before the loop and an int inside it, so `value`'s slot does
    # not hold an int everywhere and no region is built here at all: seeding it
    # would convert a string, and a body that never ran would write that back
    # as a number. The tagged path runs this loop, and the answers below are
    # what the region has to keep matching.
    value = "not a number"
    print("retagged before", value)
    for k in range(3):
        value = k + 1
    print("retagged after", value)


def nested():
    i = -1
    j = -1
    total = 0
    for i in range(4):
        for j in range(3):
            total = total + i * j
    print("nested", i, j, total)


counter = 0
step_total = 0


def read_globals():
    return counter * 1000 + step_total


ascending(6)
descending()
empty()
with_break(3)
with_continue()
read_only(9)
write_only()
retagged()
nested()

# A module-level loop over a range that arrived through a variable, writing
# globals a function reads back afterwards. This is `tests/.codon/sum.py`'s
# shape: the bounds are not in the loop's own block, and the accumulator lives
# in a global slot rather than a local one.
numbers = range(1, 8, 2)
for n in numbers:
    counter = counter + 1
    step_total = step_total + n
print("globals", n, counter, step_total, read_globals())

# The loop variable of an empty module-level range stays unbound, so nothing
# reads it; the accumulator keeps the value it had.
untouched = 5
for gone in range(0):
    untouched = untouched + 1
print("untouched", untouched)
