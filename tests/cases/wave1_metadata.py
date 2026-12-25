class Empty:
    pass


class Documented:
    """A documented class."""

    def __init__(self, x):
        self.x = x


def plain():
    return 1


def documented(a, b):
    """Add two numbers."""
    return a + b


def make_adder(n):
    """Build an adder."""
    def add(x):
        """Add n to x."""
        return x + n
    return add


# Class metadata (user classes + builtin + exception)
print(Empty.__name__, Empty.__qualname__, Empty.__module__, Empty.__doc__)
print(Documented.__name__, Documented.__qualname__, Documented.__module__, repr(Documented.__doc__))
print(type(Documented(1)).__name__, type(Documented(1)).__qualname__, type(Documented(1)).__module__)
print(int.__name__, int.__qualname__, int.__module__)
print(str.__name__, str.__qualname__, str.__module__)
print(type(ValueError("x")).__name__, ValueError.__module__)

# Instance metadata (__module__, __doc__)
e = Empty()
d = Documented(5)
print(e.__module__, e.__doc__)
print(d.__module__, repr(d.__doc__))

# Function & closure metadata
f1 = plain
f2 = documented
f3 = make_adder(10)
print(f1.__name__, f1.__qualname__, f1.__module__, f1.__doc__)
print(f2.__name__, f2.__qualname__, f2.__module__, repr(f2.__doc__))
print(f3.__name__, f3.__qualname__, f3.__module__, repr(f3.__doc__))

# Dynamic getattr/hasattr
for attr in ("__name__", "__qualname__", "__module__", "__doc__"):
    print(attr, hasattr(Documented, attr), repr(getattr(Documented, attr)))
    print(attr, hasattr(f2, attr), repr(getattr(f2, attr)))
