"""isinstance with collections classes (OrderedDict, defaultdict, Counter) as
the second argument, alone or in a tuple, including an OrderedDict subclass
instance."""
from collections import Counter, OrderedDict, defaultdict


class Out(OrderedDict):
    pass


kinds = [OrderedDict, defaultdict, Counter, dict]
values = [OrderedDict([("a", 1)]), defaultdict(int), Counter("ab"), {"a": 1}, Out(b=2), [1]]
for v in values:
    print([isinstance(v, k) for k in kinds], type(v) is OrderedDict)
d = defaultdict(list)
d["x"].append(1)
print(dict(d), isinstance(d, (Counter, defaultdict)))
