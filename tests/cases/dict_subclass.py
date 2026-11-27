# dict subclasses (instances keep the dict in a hidden $base slot): item
# access and assignment, in, len, iteration, dict methods, repr, json.dumps,
# **unpacking, dict(), isinstance; __getattr__; class-level containers.
import json
class Enc(dict):
    def __init__(self, data=None, scale=1):
        super().__init__(data or {})
        self.scale = scale
    def total(self):
        return sum(self[k] for k in self) * self.scale

e = Enc({"a": 1, "b": 2}, scale=10)
print(e["a"], len(e), "a" in e, "z" in e, sorted(e), e.total(), isinstance(e, dict), isinstance(e, Enc))
e["c"] = 3
print(e, json.dumps(e), list(e.keys()), e.get("c"), e.get("q", 0), sorted(e.items()))
def f(a, b, c):
    return a + b + c
print(f(**e), dict(e), {**e, "d": 4})
for k in e:
    print(k, e[k])

class Lazy:
    def __init__(self):
        self.real = 1
    def __getattr__(self, name):
        if name.startswith("x_"):
            return name[2:] * 2
        raise AttributeError(name)

l = Lazy()
print(l.real, l.x_ab)
try:
    print(l.nope)
except AttributeError as error:
    print("AttributeError", error)

class Counts(dict):
    def bump(self, key):
        self[key] = self.get(key, 0) + 1
        return self

c = Counts()
c.bump("a").bump("a").bump("b")
print(c, len(c), c.pop("b"), c, isinstance(c, dict), type(c).__name__)
class Ordered(Counts):
    pass
o = Ordered({"z": 1})
o.bump("z")
print(o, list(o.items()), o.setdefault("y", 5), o)

class Tok:
    NAMES = ["bos", "eos"]
    TABLE = {"a": 1}
    PAIR = (1, 2)
    def __init__(self):
        self.extra = list(self.NAMES)
    def names(self):
        return [n.upper() for n in Tok.NAMES] + self.extra
class Sub(Tok):
    NAMES = ["pad"]
print(Tok().names(), Tok.TABLE["a"], Tok().PAIR, Sub().names(), Sub.NAMES)
