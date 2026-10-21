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

# update(): merge, preserving insertion order -- new keys append, existing
# keys keep their position but take the new value.
base = {"a": 1, "b": 2}
extra = {"c": 3, "a": 10}
base.update(extra)
print(list(base.keys()))
print(list(base.values()))

# update() with an empty dict changes nothing.
base.update({})
print(list(base.keys()))
print(list(base.values()))

# setdefault(): present keys return the existing value; absent keys insert
# and return the default.
sd = {1: "one"}
print(sd.setdefault(1, "default"))
print(sd.setdefault(2, "two"))
print(sd.setdefault(3))
print(list(sd.keys()))
print(list(sd.values()))

# pop(): present keys are removed and returned; a missing key with a default
# returns the default; a missing key without one raises KeyError (trapped).
pd = {"x": 1, "y": 2, "z": 3}
print(pd.pop("y"))
print(pd.pop("nope", -1))
print(list(pd.keys()))
print(list(pd.values()))
print(pd.pop("x"))
print(pd.pop("z", -1))
print(len(pd))

# Pop from a one-element dict back to empty, then the empty dict still works.
last = {7: 70}
print(last.pop(7))
print(len(last))
last.setdefault(8, 80)
print(list(last.items()))
