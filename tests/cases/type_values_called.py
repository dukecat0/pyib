"""Builtin and collections types called through a value: `for k in (list,
set, dict): k(...)`, `type(x)(items)` (in a function too), a defaultdict or
Counter held in a variable."""
from collections import defaultdict

kinds = [list, tuple, set, str, int, float, dict]
for k in kinds:
    print(k.__name__, k())
conv = [int, float, str]
print([c("3") for c in conv])
seq = (1, 2, 2)
print(type(seq)(x * 2 for x in seq), type([1])("ab"))
factory = defaultdict
d = factory(list)
d["a"].append(1)
print(dict(d))
from collections import Counter, OrderedDict

makers = [list, set, dict, Counter, OrderedDict]
pairs = [("a", 1), ("b", 2)]
for m in makers:
    print(m.__name__, sorted(m(pairs)) if m is set else m(pairs))
print(type({"x": 1})({"y": 2}), type([0])(range(3)), type({1})([2, 2, 3]))
counter = Counter
print(counter("hello").most_common(2), counter({"k": 3}))
empty = [m() for m in makers]
print(empty)


def rebuild(container, items):
    return type(container)(items)


print(rebuild([], (4, 5)), rebuild((), [6]), rebuild("", 7))

def make(n):
    def add(x):
        return x + n
    return add


def run():
    print(make(2)(3), len(str(10)), abs(min(-3, 4)), sorted(set([3, 1]))[0])
    print(int(float("2.5")), list(map(str, range(2))))


run()
