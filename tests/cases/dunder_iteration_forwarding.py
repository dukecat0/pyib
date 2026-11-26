# __iter__/__getitem__ on user classes, iter(), and f(*args, **kwargs)
# forwarding with CPython's binding TypeErrors.
class L:
    def __init__(self, xs):
        self.xs = list(xs)
    def __iter__(self):
        return iter(self.xs)
    def __len__(self):
        return len(self.xs)
    def __getitem__(self, i):
        return self.xs[i]

class G:
    def __iter__(self):
        yield 10
        yield 20

l = L(x * 2 for x in range(3))
print([x for x in l], len(l), l[1], l[-1], list(l), sum(l), sorted(G()), list(iter([3, 4])))
for v in G():
    print(v)
for i, v in enumerate(l):
    print(i, v)

class Module:
    def __call__(self, *args, **kwargs):
        return self.forward(*args, **kwargs)

class Add(Module):
    def forward(self, x, y=1, *rest, scale=1, **extra):
        return (x + y) * scale, rest, sorted(extra)

a = Add()
print(a(1), a(1, 2), a(1, 2, 3, 4), a(5, scale=2), a(x=1, y=3, z=0))
def attempt(name, thunk):
    try:
        print(name, thunk())
    except TypeError as error:
        print(name, "TypeError", error)
class Strict(Module):
    def forward(self, x):
        return x
s = Strict()
attempt("too many", lambda: s(1, 2))
attempt("missing", lambda: s())
attempt("dup", lambda: s(1, x=2))
args = (7,)
print(s(*args), s(**{"x": 8}))
