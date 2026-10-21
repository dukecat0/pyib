# A range consumed by a sequence builtin, and containers under ordering.
#
# Two silent wrong answers, found through the same program (Codon's
# `set_partition`):
#
# * A range's payload is a row of the *range* table. Handed to a builtin that
#   reads list tables -- `list(r)`, `sum(r)`, `len(r)` -- it was read as a list
#   id: a trap in a program with no lists yet ("list id 0 is out of range
#   (0 live)"), and whatever list row 0 held once one existed. The partitions
#   `pf` below yields were corrupted by exactly that.
# * Ordering compared payloads, so two lists ordered by table id and `.sort()`
#   on a list of lists reordered allocation order rather than content --
#   `[10]` sorted before `[9]`, and the consumer's `p.sort()` corrupted every
#   partition after it.
#
# Every case below is one that would catch either half.


def conforms(candidate, minsize, forgive):
    deficit = 0
    for p in candidate:
        need = minsize - len(p)
        if need > 0:
            deficit += need
    return deficit <= forgive


def pf(collection, minsize=1, forgive=0):
    if len(collection) == 1:
        yield [collection]
        return
    first = collection[0]
    for smaller in pf(collection[1:], minsize, forgive=forgive + 1):
        for n, subset in enumerate(smaller):
            candidate = smaller[:n] + [[first] + subset] + smaller[n + 1:]
            if conforms(candidate, minsize, forgive):
                yield candidate
        candidate = [[first]] + smaller
        if conforms(candidate, minsize, forgive):
            yield candidate


# The shape that found both bugs: the range is materialised before any other
# list exists, and each yielded partition is sorted in place.
something = list(range(1, 8))
v = pf(something, minsize=2)
x = 0
for p in v:
    p.sort()
    x += p[len(p) // 3][0]
print(x)

# Ranges through every builtin that walks a sequence, including as the first
# container the program allocates.
print(list(range(1, 6)))
print(tuple(range(1, 8, 2)))
print(len(range(1, 6)))
print(sum(range(1, 6)))
print(min(range(3, 6)), max(range(3, 6)))
print(sorted(range(5, 0, -1)))
print(any(n > 3 for n in range(6)), all(n > 3 for n in range(6)))
print(list(enumerate(range(10, 13))))
print(list(zip(range(3), range(10, 13))))
# `reversed(r)` is a fresh list here; CPython's own repr carries an address.
print(list(reversed(range(4))))
print(list(range(0)))
print(len(range(5, 2)), sum(range(5, 2)))

# A range bound to a local, so its bounds crossed an edge before conversion.
r = range(2, 20, 4)
print(list(r), len(r), sum(r))

# Lexicographic ordering, at compile time and on values of runtime-known tag.
a = [[1, 2], [3]]
print(a < [[3]])
b = [10, 9]
b.sort()
print(b)
c = [[10], [9]]
c.sort()
print(c)
d = [[1], [1, 5], [2]]
d.sort()
print(d)
e = [["b"], ["a"]]
e.sort()
print(e)
f = [(2,), (1,), (1, 5)]
f.sort()
print(f)

# Ordering where the tag is only known at runtime.
g = [["b"], ["a"]]
if 1:
    g = [[3], [1, 2]]
g.sort()
print(g)


def pick(left, right):
    return left < right


print(pick([1, 2], [1, 3]), pick([2], [1, 9]))
print(pick("ab", "ac"), pick([1, 2], [1, 2, 0]))

# Sorting does not disturb the source of an unrelated copy.
src = [3, 1, 2]
copy = src[:]
copy.sort()
print(src, copy)

# Min and max over containers of containers.
print(min([[2], [1]]), max([[2], [1]]))
