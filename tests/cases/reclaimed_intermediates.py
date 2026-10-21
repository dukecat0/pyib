# Values a region reclaims that no allocation site names.
#
# DESIGN.md#memory, *Untracked intermediates*: an instruction that allocates more than
# once has a `dst` for one of them and nothing for the rest -- a set literal
# builds a list to hand to `pyib_set_from_list`, an f-string of three parts
# concatenates twice and keeps only the second result. Those unnamed
# allocations are released by the instruction that made them, which is a proof
# about that one instruction rather than anything the escape analysis checked.
#
# So this file is the other half of `tests/cases/object_regions.py`: that one pins
# down what must *not* be freed, and this one exercises everything that now is,
# in the shapes where freeing it early would show. A release that came too soon
# prints the wrong string, the wrong length or a `pyib: internal error` from a
# generation check -- none of which is subtle, which is the point of printing
# the values rather than counting them.
#
# Every loop here is inside a function on purpose. A module-level loop reaches a
# safepoint, and the collector would paper over a region that freed nothing;
# inside a function nothing collects, so what the regions do is all there is.

pieces = []
kept_slices = []


def set_literals(n):
    # The set literal's intermediate list is released the moment
    # `pyib_set_from_list` has copied the members out. The members are strings
    # built in the same iteration, so a release that took the list's *elements*
    # with it -- rather than the list's own row and buffers -- would empty the
    # set that just copied them.
    total = 0
    for i in range(n):
        s = {"a" + str(i), "b" + str(i), "a" + str(i)}
        total = total + len(s)
    return total


def fstrings(n):
    # Four parts, so three concatenations and two intermediates. The last
    # result is the value; the two before it are freed. Printing the string
    # rather than its length is deliberate -- a released buffer that happened to
    # be reused would still have the right length.
    out = ""
    for i in range(n):
        out = f"<{i}:{i + 1}:{out}>"
    return out


def slices(n):
    # A slice result is the region's now, where the lattice settled the
    # container on a sequence this path really builds. A *string* slice is
    # deliberately not here: it comes back holding a list id built from the
    # string's payload, which is a wrong answer that predates the region work
    # (DESIGN.md#roadmap), and codegen refuses to track a site it cannot trust.
    base = [0, 1, 2, 3, 4, 5]
    total = 0
    for i in range(n):
        window = base[i % 4 : i % 4 + 2]
        total = total + window[0] + window[1]
    return total


def kept_slice(n):
    # The same allocation, escaping. `kept_slices` outlives the call, so nothing
    # here may be released -- and the read below is what would catch it.
    for i in range(n):
        kept_slices.append([i, i + 1, i + 2][1:])
    return len(kept_slices)


def ranges(n):
    # A range row recycles now. Two live at once per iteration, so a release
    # that handed the same row out twice would have `len` disagree with itself.
    total = 0
    for i in range(n):
        short = range(3)
        long = range(0, 10, 2)
        total = total + len(short) + len(long)
    return total


def kept_ranges(n):
    # Ranges that outlive the loop that made them, read back afterwards. A row
    # freed while one of these still names it would read whatever the next range
    # wrote. Bound to names rather than appended to a list: a *list* of ranges
    # built in a loop is broken for reasons that predate the range table
    # recycling anything (DESIGN.md#roadmap), so it would test that bug rather than this
    # one.
    first = range(0, n)
    second = range(1, n + 1)
    third = range(2, n + 2)
    for i in range(n):
        spare = range(i, i + 2)
        if len(spare) < 0:
            return -1
    return len(first) + len(second) + len(third)


def joins(n):
    # The list handed to `join` is built here and kept by nobody: a `str`
    # receiver is immutable, so the runtime has nowhere to put it. The strings
    # inside it are the same question one level down.
    total = 0
    for i in range(n):
        text = ",".join(["a", str(i), "b" + str(i)])
        total = total + len(text)
    return total


def sets_by_method(n):
    # `set()` then `.add()`: the receiver is the runtime's, which cannot keep
    # it, so the set is frame-local despite the method calls.
    total = 0
    for i in range(n):
        s = set()
        s.add(i)
        s.add(i + 1)
        s.add(i)
        f = frozenset([i, i + 1, i + 2])
        total = total + len(s) + len(f)
    return total


def set_operators(n):
    # `|`, `&`, `-` each build a fresh row that the frame owns.
    total = 0
    for i in range(n):
        a = {i, i + 1, i + 2}
        b = {i + 1, i + 2, i + 3}
        total = total + len(a | b) + len(a & b) + len(a - b)
    return total


def escaping_pieces(n):
    # An f-string that escapes into a global. Nothing in the fold may be freed
    # early, and the *result* may not be freed at all.
    for i in range(n):
        pieces.append(f"p{i}-{i * 2}")
    return len(pieces)


print(set_literals(4))
print(fstrings(3))
print(slices(6))
print(kept_slice(3))
print(kept_slices)
print(ranges(4))
print(kept_ranges(4))
print(joins(4))
print(sets_by_method(4))
print(set_operators(4))
print(escaping_pieces(4))
print(pieces)
