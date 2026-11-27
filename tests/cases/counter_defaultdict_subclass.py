"""Counter and defaultdict subclasses: counting constructors, missing keys
(0, or a stored default), update/most_common, super().__init__(list) and a
subclass called with its factory, repr with the class name, isinstance."""
from collections import Counter, defaultdict


class Vocab(Counter):
    def top(self, n):
        return [w for w, _ in self.most_common(n)]


class TokenCounts(Counter):
    def __init__(self, text, min_count=1):
        super().__init__(text.split())
        self.min_count = min_count

    def kept(self):
        return sorted(w for w, c in self.items() if c >= self.min_count)


class Groups(defaultdict):
    def __init__(self):
        super().__init__(list)

    def add(self, key, value):
        self[key].append(value)


class Totals(defaultdict):
    pass


v = Vocab("a b a c a b".split())
print(v, v.top(2), v["a"], v["zzz"], len(v), isinstance(v, Counter), isinstance(v, dict))
v.update(["c", "c", "d"])
print(v.most_common(), repr(Vocab()))
t = TokenCounts("x y x z x y", min_count=2)
print(t.kept(), t["x"], t.min_count, type(t).__name__)
g = Groups()
g.add("even", 2)
g.add("odd", 1)
g.add("even", 4)
g["empty"]
print(sorted(g.items()), len(g), isinstance(g, defaultdict))
tot = Totals(int)
for w in "aab":
    tot[w] += 1
print(dict(tot), tot["q"], sorted(tot))
