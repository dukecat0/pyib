# `hasattr` and `getattr` on builtin values.
#
# The runtime looked only at instances, so `hasattr(3, "real")` was False and
# `getattr(s, name, None)` gave the default for an attribute `str` has. A
# builtin value now answers from its type's attribute table (`dir()` of the
# type, generated from CPython by runtime/gen_builtin_attrs.py), and a number's
# data attributes have values. A literal name a class defines answered `True`
# for every receiver, a number included; it is now the receiver's class that
# decides.

print(hasattr(3, "real"), hasattr(3, "nope"))
print(getattr("s", "nope", None))
print(hasattr([1], "append"), hasattr({}, "keys"), hasattr(1.5, "imag"))
name = "real"
print(getattr(3, name), getattr(True, name), getattr(2.5, "imag", None), getattr(7, "denominator", 0))
for n in ["upper", "split", "__len__", "zzz"]:
    print(n, hasattr("abc", n), hasattr(None, n), hasattr((1,), n))


def look(value, attribute):
    return getattr(value, attribute)


try:
    look(3, "nope")
except AttributeError as e:
    print("AttributeError:", e)


class A:
    def size(self):
        return 1


class B(A):
    LIMIT = 3

    def __init__(self):
        self.own = 1

    @property
    def area(self):
        return 2


class C:
    pass


b = B()
print(hasattr(A(), "size"), hasattr(3, "size"), hasattr("s", "size"))
print(hasattr(b, "size"), hasattr(b, "LIMIT"), hasattr(b, "area"), hasattr(b, "own"))
print(hasattr(C(), "size"), hasattr(C(), "LIMIT"), hasattr(A(), "own"), hasattr(1.5, "area"))


# A class with `__getattr__` still finds a method on the class first.
class Lazy:
    def __getattr__(self, name):
        return "lazy-" + name

    def size(self):
        return 1


class Plain:
    def size(self):
        return 2


print(hasattr(Lazy(), "size"), hasattr(Lazy(), "other"), hasattr(Plain(), "size"))
print(hasattr(3, "size"), hasattr("s", "upper"))
