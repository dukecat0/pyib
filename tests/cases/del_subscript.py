"""`del c[k]` on lists (index and step-less slice), dicts, a class with
`__delitem__`, a dict subclass, and the TypeErrors; `__setitem__` defined by
a class, overridden in a dict subclass, and missing."""
xs = [0, 1, 2, 3, 4, 5]
del xs[0]
del xs[-1]
print(xs)
del xs[1:3]
print(xs)
ys = list(range(10))
del ys[:2]
del ys[5:]
print(ys)
d = {"a": 1, "b": 2, "c": 3}
del d["a"]
print(d, len(d), "a" in d)
for k in list(d):
    if d[k] > 2:
        del d[k]
print(d)
try:
    del d["zz"]
except KeyError as e:
    print("KeyError", e)
try:
    del xs[10]
except IndexError as e:
    print("IndexError", e)
try:
    t = (1, 2)
    del t[0]
except TypeError as e:
    print("TypeError", e)


class Store:
    def __init__(self):
        self.items = {}

    def __setitem__(self, k, v):
        self.items[k] = v

    def __delitem__(self, k):
        print("deleting", k)
        del self.items[k]


s = Store()
s["x"] = 1
s["y"] = 2
del s["x"]
print(s.items)


class Reg(dict):
    pass


r = Reg(a=1, b=2)
del r["a"]
print(r)


def drop(container, key):
    del container[key]
    return container


print(drop({"k": 1, "j": 2}, "k"), drop([1, 2, 3], 1))
nested = {"a": {"b": 1, "c": 2}}
del nested["a"]["b"]
print(nested)


class Lower(dict):
    def __setitem__(self, k, v):
        super().__setitem__(k.lower(), v)


class Nothing:
    pass


low = Lower()
low["AB"] = 1
low["Cd"] = 2
del low["ab"]
print(low, len(low))
try:
    n = Nothing()
    n[0] = 1
except TypeError as e:
    print("TypeError", e)
try:
    del Nothing()[0]
except TypeError as e:
    print("TypeError", e)
