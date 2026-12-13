"""Subclasses of list: the instance keeps its list in a hidden `$base` slot,
and list methods, indexing, slicing, iteration, len/bool/==, + and *, repr
and json all reach it unless the class overrides them. super() calls reach
list itself. A dict subclass in the same program keeps its own base."""
import json

class Stack(list):
    def push(self, x):
        self.append(x)

    def peek(self):
        return self[-1]


s = Stack()
s.push(1)
s.push(2)
s.append(3)
print(len(s), s.peek(), s[0], list(s), isinstance(s, list))
for v in s:
    print(v)
print(s)


class Named(list):
    def __init__(self, name, items):
        super().__init__(items)
        self.name = name

    def total(self):
        return sum(self)


n = Named("a", [1, 2, 3])
print(n.name, n.total(), len(n), n[1:], sorted(n, reverse=True))
n.extend([4])
print(n, 4 in n)



class Bag(list):
    def add(self, x):
        self.append(x)
        return self

    def __repr__(self):
        return "Bag(" + super().__repr__() + ")"


class Plain(list):
    pass


class Logged(list):
    def append(self, x):
        print("append", x)
        super().append(x)


b = Bag([3, 1, 2])
print(b, len(b), bool(b), str(b))
b.add(5).add(4)
b.sort()
print(b, b.pop(), b.index(2), b.count(1))
b.reverse()
print(list(b), sorted(b), max(b), min(b), sum(b))
p = Plain(["x", "y"])
print(p, repr(p), ", ".join(p), f"{p}")
print(p == ["x", "y"], isinstance(p, list), isinstance(p, Plain), type(p).__name__)
p[0] = "z"
print(p, p[-1], p[::-1])
p.pop(0)
print(p, len(p))
for i, v in enumerate(Plain([7, 8])):
    print(i, v)
e = Plain()
print(e, bool(e), len(e))
if not e:
    print("empty")
l = Logged()
l.append(1)
l.append(2)
print(l, json.dumps(Plain([1, 2])))
c = p.copy()
print(c, type(c).__name__)
p.extend(["a", "b"])
p.insert(0, "q")
p.remove("a")
print(p, list(reversed(p)), p + ["w"], p * 2)
p.clear()
print(p)

class Words(list):
    def longest_first(self):
        self.sort()
        self.reverse()
        return self


class Config(dict):
    def __getattr__(self, name):
        return self[name]


def total(xs):
    n = 0
    for x in xs:
        n += len(x)
    return n


w = Words(["bb", "a", "ccc"])
print(w.longest_first(), total(w), isinstance(w, list), isinstance(w, dict))
w.sort()
print(w, w == sorted(w))
c = Config(a=1, b=2)
print(c.a, c["b"], len(c), isinstance(c, dict), isinstance(c, list))
pair = [Words([1]), Words([2, 3])]
print([len(p) for p in pair], sum(len(p) for p in pair))
print(Words([1, 2]) == Words([1, 2]), Words([1]) != [1])


# += extends a list subclass in place and keeps its class.
class Extended(list):
    pass


p = Extended([1])
p += [2]
print(p, type(p).__name__)
q = p
q += Extended([3])
print(p, q is p, type(q).__name__)
xs = [0]
xs += p
print(xs)
