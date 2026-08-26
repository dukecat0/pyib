# Ranges stored in containers, and crossed through functions.
#
# A range's payload is a row of the *range* table. `len(r)` on a directly
# bound range knew that; the runtime-dispatch tails of `len` and truthiness
# did not -- they handled string, list and dict and let a range fall into
# the list arm, which read the range table's row id as a *list* id. So
# `for r in xs: len(r)` answered 0 while `len(xs[i])` was right, `len` of a
# dict-stored range answered 0, and `if r:` was true even for `range(0)`.

xs = []
for i in range(2):
    xs.append(range(i, i + 3))

# In a list: indexed, and walked.
print(len(xs[0]), len(xs[1]))
total = 0
for r in xs:
    total = total + len(r)
print(total)
print(list(xs[1]))

# In a dict value.
d = {}
d["k"] = range(5, 8)
print(len(d["k"]), list(d["k"]))

# In a tuple.
t = (range(0, 2), range(0, 4))
print(len(t[0]), len(t[1]))


# Passed to a function, and returned from one.
def length_of(value):
    return len(value)


def make_range(start, stop):
    return range(start, stop)


def total_of(value):
    count = 0
    for n in value:
        count = count + n
    return count


fr = make_range(2, 9)
print(length_of(fr), length_of(xs[0]))
print(total_of(fr), total_of(d["k"]))

# Truthiness: false exactly when the range yields nothing -- including the
# directly bound case, which took the always-true default before this.
empty = range(5, 5)
print(bool(empty), bool(range(0)), bool(range(0, 1)), bool(fr), bool(xs[1]))
if empty:
    print("EMPTY TRUTHY")
if fr:
    print("non-empty ok")

# Iterating stored ranges, direct and converted.
count = 0
for n in xs[1]:
    count = count + n
print(count)
print(list(make_range(3, 6)))
