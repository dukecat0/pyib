d = {1: 10, 2: 20, 3: 30}

for k in d.keys():
    print(k)

for v in d.values():
    print(v)

print(sum(d.values()))
print(len(d.keys()))
print(len(d.values()))
print(len(d.items()))

for k, v in d.items():
    print(k)
    print(v)

print(list(d.keys()))
print(list(d.values()))

# get(): present, missing (None), and missing-with-default.
print(d.get(2))
print(d.get(99))
print(d.get(99, -1))
print(d.get(1, -1))

names = {"a": 1, "b": 2}
print(names.get("a"))
print(names.get("z"))
print(names.get("z", 0))

# An empty dict's views are all empty.
empty = {}
print(list(empty.keys()))
print(list(empty.values()))
print(list(empty.items()))
