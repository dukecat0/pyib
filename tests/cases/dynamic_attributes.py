# Attributes named at run time: setattr/getattr/hasattr, attributes kept in
# the instance $dict, __dict__ in insertion order, AttributeError, issubclass.
def attempt(name, thunk):
    try:
        print(name, repr(thunk()))
    except AttributeError as error:
        print(name, "AttributeError", error)
    except TypeError as error:
        print(name, "TypeError", error)

class Base:
    kind = "base"

    def __init__(self, **kwargs):
        self.size = kwargs.pop("size", 1)
        for key, value in kwargs.items():
            setattr(self, key, value)

    @property
    def double(self):
        return self.size * 2

class Child(Base):
    def __init__(self, depth=3, **kwargs):
        self.depth = depth
        super().__init__(**kwargs)
        self.after = True

c = Child(size=5, flag="on", ratio=0.5)
print(c.size, c.depth, c.flag, c.ratio, c.after)
print(getattr(c, "size"), getattr(c, "flag"), getattr(c, "missing", "dflt"), getattr(c, "kind"), getattr(c, "double", 0))
name = ["ratio", "size", "nope"]
print([getattr(c, n, None) for n in name], [hasattr(c, n) for n in name], hasattr(c, "double"))
setattr(c, "size", 9)
setattr(c, name[0], 0.25)
setattr(c, "brand_new", [1])
print(c.size, c.ratio, c.brand_new)
print(c.__dict__)
print(sorted(Child().__dict__))
attempt("missing", lambda: c.nope)
attempt("getattr missing", lambda: getattr(c, name[2]))
attempt("bad name", lambda: getattr(c, 3))

class A:
    pass
class B(A):
    pass
class C:
    pass
print(issubclass(B, A), issubclass(A, B), issubclass(B, (C, A)), issubclass(bool, int), issubclass(B, B))
k = type(B())
print(issubclass(k, A), isinstance(B(), A))
