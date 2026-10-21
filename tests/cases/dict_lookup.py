# Dict lookup probes a hash index rather than scanning, so these are the cases
# where the hash, the probe table and insertion order can disagree with `==`.

# Enough keys to push the probe table through several rebuilds.
squares = {}
i = 0
while i < 200:
    squares[i] = i * i
    i = i + 1

print(len(squares))
print(squares[0])
print(squares[7])
print(squares[199])
print(199 in squares)
print(200 in squares)
print(-1 in squares)

# Overwriting must update in place, not append.
squares[7] = -7
print(squares[7])
print(len(squares))

# Insertion order survives the rebuilds: the entry columns are what iteration
# walks, and the probe table is beside them rather than instead of them.
keys = list(squares.keys())
print(keys[0])
print(keys[1])
print(keys[199])
print(len(keys))

total = 0
for k in squares:
    total = total + k
print(total)

values_total = 0
for v in squares.values():
    values_total = values_total + v
print(values_total)

pairs = 0
for pair in squares.items():
    pairs = pairs + 1
print(pairs)


# String keys, including one rebuilt at runtime rather than interned. The two
# spellings are equal, so they have to hash alike and hit the same entry.
names = {"alpha": 1, "beta": 2, "gamma": 3}
print(names["alpha"])
print(names["gamma"])
print("beta" in names)
print("delta" in names)

built = "al" + "pha"
print(built in names)
print(names[built])
names[built] = 99
print(names["alpha"])
print(len(names))


# Bools and numbers are one equality class, so `True` and `1` are the same key.
mixed = {}
mixed[1] = "one"
print(mixed[True])
mixed[True] = "still one"
print(mixed[1])
print(len(mixed))

# Zero, and the sign of zero.
mixed[0] = "zero"
print(mixed[0])
print(mixed[-0.0])
print(len(mixed))


# Tuple keys are compared by content, so two separately built equal tuples are
# one key.
grid = {}
grid[(0, 0)] = "origin"
grid[(1, 2)] = "a"
grid[(2, 1)] = "b"
print(grid[(0, 0)])
print(grid[(1, 2)])
print(grid[(2, 1)])
print((1, 2) in grid)
print((2, 2) in grid)

x = 1
y = 2
print(grid[(x, y)])
grid[(x, y)] = "rebuilt"
print(grid[(1, 2)])
print(len(grid))

# A tuple holding a string, so hashing has to recurse into a heap value.
tagged = {}
tagged[("row", 1)] = 10
tagged[("row", 2)] = 20
print(tagged[("row", 1)])
print(tagged[("ro" + "w", 2)])
print(len(tagged))


# .get() on a miss stays a miss rather than reading whatever the probe stopped
# at.
print(names.get("alpha"))
print(names.get("nope"))
print(squares.get(3))
print(squares.get(1000))


# Dict equality walks one dict's keys through the other's lookup, so it depends
# on the probe path too.
left = {"a": 1, "b": 2}
right = {"b": 2, "a": 1}
different = {"a": 1, "b": 3}
print(left == right)
print(left == different)

big_a = {}
big_b = {}
j = 0
while j < 60:
    big_a[j] = j + 1
    big_b[59 - j] = 60 - j
    j = j + 1
print(big_a == big_b)
print(len(big_a))
