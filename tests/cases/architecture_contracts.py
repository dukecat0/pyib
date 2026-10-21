"""Observable operator and retained-reference regressions from the handoff."""
import re

match = re.search("a+", "a" + str(1))
for i in range(8):
    junk = str(i)
print(match.group())

def make_match(i):
    return re.search("(?P<letter>a+)", "a" + str(i))

matches = [make_match(2)]
pattern = re.compile("a" + "+")
matches.append(pattern.search("a" + str(3)))
for i in range(20):
    discarded = re.search("b" + "+", "b" + str(i))
print(matches[0].group("letter"), matches[1].group())

a = [1]
b = a
a += [2]
print(a, b)
a += a
print(a, b)
c = a + [3]
print(a, c)
box = [a]
calls = 0
def index():
    global calls
    calls += 1
    return 0
box[index()] += (4,)
print(a, calls)

class Box:
    def __init__(self):
        self.value = [5]
obj = Box()
alias = obj.value
obj.value += [6]
print(alias, obj.value)

def mixed_aliases():
    left = [1]
    alias = left
    left += ["x"]
    return alias[1] + "y"
print(mixed_aliases())

def escaped_inplace():
    a = []
    a += [[7]]
    return a
retained = escaped_inplace()
for i in range(5):
    junk = [i]
print(retained)
s = {1, 2}
alias = s
s |= {3}
s &= {2, 3, 4}
s -= {2}
s ^= {3, 5}
print(sorted(s), sorted(alias), s is alias)
frozen = frozenset([1, 2])
frozen_alias = frozen
frozen |= {3}
frozen &= {2, 3}
frozen -= {2}
frozen ^= {3, 5}
print(sorted(frozen), sorted(frozen_alias), frozen is frozen_alias)

class InPlace:
    def __init__(self, n):
        self.n = n
    def __iadd__(self, other):
        self.n = self.n + other
        return self
class Ordinary:
    def __init__(self, n):
        self.n = n
    def __add__(self, other):
        return Ordinary(self.n + other)
v = InPlace(1)
alias = v
v += 2
print(v.n, alias.n, v is alias)
v = Ordinary(1)
alias = v
v += 2
print(v.n, alias.n, v is alias)

compare_calls = 0
class Bomb:
    def __eq__(self, other):
        global compare_calls
        compare_calls += 1
        raise ValueError("boom")
x = Bomb()
y = Bomb()
try:
    z = x == y
    print("unreachable")
except ValueError:
    print("caught")
try:
    z = [[x]] == [[y]]
    print("unreachable")
except ValueError:
    print("nested caught")
try:
    z = [x, x].count(y)
    print("unreachable")
except ValueError:
    print("count caught")
try:
    z = {"x": [x]} == {"x": [y]}
    print("unreachable")
except ValueError:
    print("dict caught")
print("done", compare_calls)
