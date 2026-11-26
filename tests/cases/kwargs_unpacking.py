# f(**mapping) and f(*args, **mapping): run-time keyword binding against the
# callee's signature, **kwargs collection, super().__init__(**kwargs), cls(**d).
def attempt(name, thunk):
    try:
        print(name, repr(thunk()))
    except TypeError as error:
        print(name, "TypeError", error)

def f(a, b=2, *, c=3):
    return (a, b, c)

def g(a, **rest):
    return (a, sorted(rest.items()))

class B:
    def __init__(self, **kwargs):
        self.x = kwargs.get("x", 0)
        self.extra = sorted(kwargs)

class C(B):
    def __init__(self, y=1, **kwargs):
        self.y = y
        super().__init__(**kwargs)

    @classmethod
    def from_dict(cls, d, **kw):
        merged = dict(d)
        merged.update(kw)
        return cls(**merged)

    def scaled(self, factor=1, **opts):
        return self.y * factor, sorted(opts)

opts = {"b": 5, "c": 6}
attempt("f star", lambda: f(1, **opts))
attempt("f only", lambda: f(**{"a": 9}))
attempt("f missing", lambda: f(**{"b": 1}))
attempt("f unexpected", lambda: f(1, **{"z": 1}))
attempt("f twice", lambda: f(1, **{"a": 2}))
attempt("g rest", lambda: g(**{"a": 1, "q": 2, "r": 3}))
attempt("g mixed", lambda: g(0, k=1, **{"q": 2}))
c = C(y=2, x=3, extra_flag=True)
print(c.x, c.y, c.extra)
d = C.from_dict({"y": 7}, x=8)
print(d.x, d.y, type(d).__name__)
print(c.scaled(**{"factor": 3, "verbose": True}))
merged = {**opts, "d": 1, **{"c": 0}}
print(merged)
