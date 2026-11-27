"""Keyword entries to the collections constructors: OrderedDict(a=1),
Counter(x=2), defaultdict(int, k=5), alone and after a positional source."""
from collections import Counter, OrderedDict, defaultdict

o = OrderedDict(a=1, b=2)
o2 = OrderedDict([("z", 0)], y=1)
c = Counter(x=2, y=1)
c.update("xx")
d = defaultdict(int, k=5)
d["n"] += 1
print(o, o2, c, dict(d), c.most_common(1))
