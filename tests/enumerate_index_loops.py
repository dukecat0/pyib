# The `enumerate`/`zip` index-loop rewrite (DESIGN.md#performance, finding 2): a call the
# pre-scan consumes directly as an unpacking `for` is never materialised, so
# every shape here is one the rewrite must either take or leave -- and either
# way answer exactly as CPython does.

# The headline shape: list, unpacked, index used as an int.
xs = [10, 20, 30]
total = 0
for i, x in enumerate(xs):
    total = total + i * 100 + x
print(total)  # (0*100+10) + (1*100+20) + (2*100+30) = 260

# A tuple source: the same tables, the same rewrite.
total = 0
for i, x in enumerate((7, 8, 9)):
    total = total + i * x
print(total)  # 0*7 + 1*8 + 2*9 = 26

# A mixed-type list: the element keeps its own tag, read back from the table.
for i, x in enumerate([1, "two", 3.5, None, True]):
    print(i, x)

# zip, both lengths equal, both positions subscripted.
total = 0
for a, b in zip([1, 2, 3], [10, 20, 30]):
    total = total + a * b
print(total)  # 10 + 40 + 90 = 140

# zip truncates to the shorter: the longer one's tail is never visited.
total = 0
for a, b in zip([1, 2, 3, 4, 5], [10, 20]):
    total = total + a * b
print(total)  # 10 + 40 = 50

# zip where the FIRST is shorter -- the end is the min, whichever side.
total = 0
for a, b in zip([1, 2], [10, 20, 30, 40]):
    total = total + a * b
print(total)  # 10 + 40 = 50

# A single-target `for pair in enumerate(xs)`: the element IS the tuple, so
# the pre-scan refuses the rewrite and the materialised list serves.
for pair in enumerate("xy"):
    print(pair[0], pair[1])

# `list(enumerate(xs))`: the result is consumed by `list`, not by a loop.
print(list(enumerate([5, 6])))

# zip of a list and a tuple.
print(list(zip([1, 2], (3, 4))))

# An empty source: the loop runs zero times either way.
for i, x in enumerate([]):
    print("unreachable", i, x)
for a, b in zip([], [1, 2]):
    print("unreachable", a, b)

# The index variable stays an int across the loop: arithmetic on it.
out = []
for i, x in enumerate([9, 8, 7]):
    out.append(i * i + x)
print(out)  # [9, 9, 11]

# The loop variable is a fresh binding each iteration, not the source's cell:
# rebinding it inside the body must not corrupt the next element.
seen = []
for i, x in enumerate([1, 2, 3]):
    x = x * 100
    seen.append(x)
print(seen)  # [100, 200, 300]

# Nested: an enumerate loop inside another enumerate loop.
grid = []
for i, row in enumerate([[1, 2], [3, 4]]):
    for j, cell in enumerate(row):
        grid.append(i * 10 + j + cell)
print(grid)  # [1, 3, 13, 15]

# zip inside a generator body: the pre-scan refuses generators (a resume
# re-enters the body without the block that built the call), so this is the
# materialising path -- and it must be exactly right.
def pairs(xs, ys):
    for a, b in zip(xs, ys):
        yield a + b

print(list(pairs([1, 2, 3], [10, 20, 30])))  # [11, 22, 33]

def indexed(xs):
    for i, x in enumerate(xs):
        yield i * x

print(list(indexed([2, 3, 4])))  # [0, 3, 8]

# The same loop inside a plain function, twice in one function: two sites, two
# rewrites, no interference.
def twice(xs, ys):
    total = 0
    for i, x in enumerate(xs):
        total = total + i + x
    for a, b in zip(ys, xs):
        total = total + a * b
    return total

print(twice([1, 2], [3, 4]))  # 4 + (3*1 + 4*2) = 15
