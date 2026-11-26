# collections: defaultdict (builtin-type, class and function factories), Counter
# and OrderedDict -- misses, reprs, methods and type().
from collections import defaultdict, Counter, OrderedDict
import collections

groups = defaultdict(list)
for word in ["apple", "avocado", "banana", "blueberry", "cherry"]:
    groups[word[0]].append(word)
print(groups)
print(dict(groups), len(groups), groups["a"], "z" in groups)

counts = defaultdict(int)
for ch in "mississippi":
    counts[ch] += 1
print(counts, sorted(counts.items()))

sets = defaultdict(set)
sets["x"].add(1)
sets["x"].add(1)
print(sets)

def zero():
    return 0

class Box:
    def __init__(self):
        self.items = []
    def __repr__(self):
        return "Box(" + str(self.items) + ")"

boxes = defaultdict(Box)
boxes["k"].items.append(3)
print(boxes["k"], len(boxes))
fn = defaultdict(zero)
fn["q"] += 5
print(fn["q"], fn["r"], len(fn))

c = Counter("abracadabra")
print(c)
print(c.most_common(2), c["a"], c["zzz"], len(c))
c.update("aaz")
print(c.most_common(3), c.total())
c.subtract({"a": 10})
print(c["a"], sorted(c.elements()))
words = Counter(["x", "y", "x"])
print(words, words == Counter({"x": 2, "y": 1}))
print(Counter(), Counter({"b": 2, "a": 2}))

od = OrderedDict()
od["one"] = 1
od["two"] = 2
od["three"] = 3
od.move_to_end("one")
print(od, list(od))
od.move_to_end("three", last=False)
print(list(od.keys()))
print(od.popitem(), od.popitem(last=False), od)
print(OrderedDict(), OrderedDict([("a", 1)]))

print(type(groups).__name__, type(c).__name__, type(od).__name__, type({}).__name__)
print(type(c), isinstance(c, dict))
plain = {"k": 1}
try:
    plain["missing"]
except KeyError as error:
    print("KeyError", error)
nd = defaultdict(None)
try:
    nd["missing"]
except KeyError as error:
    print("KeyError", error)
print(collections.Counter("aab").most_common(1))
print({"a": 1, "b": 2}.popitem())

tree = defaultdict(lambda: defaultdict(int))
tree["a"]["x"] += 1
tree["a"]["y"] += 2
tree["b"]["x"] += 3
print({k: dict(v) for k, v in tree.items()})
def tally(words):
    c = Counter()
    for w in words:
        c[w] += 1
    return c
print(tally(["a", "b", "a"]).most_common())
vocab = Counter()
for line in ["the cat", "the dog", "a cat"]:
    vocab.update(line.split())
print(sorted(vocab.items()), vocab.most_common(1))
pairs = defaultdict(list, {"k": [1]})
pairs["k"].append(2)
print(pairs)
