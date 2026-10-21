d = {1: 10, 2: 20, 3: 30}

for k in d:
    print(k)

total = 0
for k in d:
    total = total + d[k]
print(total)

names = {"a": 1, "b": 2, "c": 3}
for name in names:
    print(names[name])

# Iterating an empty dict yields nothing.
empty = {}
count = 0
for _ in empty:
    count = count + 1
print(count)

# Mutating values (not keys) during a fresh loop keeps insertion order.
for k in d:
    d[k] = d[k] + 1
for k in d:
    print(d[k])

# A dict alongside a list in the same program, so both iteration paths
# (list-backed and dict-backed) are live in the same binary.
xs = [1, 2, 3]
for x in xs:
    print(x)
for k in d:
    print(k)
