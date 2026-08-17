# A name defined twice in one scope.
#
# Python keeps the last definition, and both of these shapes reach the compiler
# as two code objects with the same qualname. That used to be two bugs at once:
# `infer_function_return_tags` alternated between the two answers and never
# terminated -- a silent spin with no output and no exit -- and past that both
# units claimed one LLVM function, so the module failed verification.
#
# `@property` with a matching `@x.setter` is the shape real code produces, which
# is why it showed up in 15 of 198 stdlib modules rather than in a corner.


class Twice:
    def value(self):
        return 1

    def value(self, extra):
        return extra + 10


class Held:
    """A getter on its own, which pyib reaches as a method on attribute access.

    The matching `@v.setter` is refused by name rather than compiled: it makes
    `v` a property *object* holding two functions, and pyib has none -- keeping
    the setter breaks every read, and keeping the getter loses every write.
    """

    def __init__(self):
        self._v = 7

    @property
    def v(self):
        return self._v


def helper():
    return "first"


def helper():
    return "second"


print(Twice().value(5))
print(Held().v, Held()._v)
print(helper())
