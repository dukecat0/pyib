"""Calls whose arguments cannot bind raise CPython's TypeError when they run,
after the arguments are evaluated, with CPython's message: unexpected and
duplicated keywords, positional-only names passed by keyword, too many
positionals (with keyword-only ones counted), and missing positional and
keyword-only parameters. Functions, closures, methods over a typed and an
unsettled receiver, static methods and constructors."""


def f(a, b):
    return a + b


def g(a, b=2, *, c, d=4):
    return a + b + c + d


def posonly(a, /, b):
    return a + b


def star(a, *rest):
    return a, rest


def keywords(a, **extra):
    return a, extra


def four(a, b, c, d):
    return a


def side(value):
    print("evaluated", value)
    return value


class A:
    def __init__(self, x):
        self.x = x

    def m(self, y):
        return self.x + y

    @staticmethod
    def s(z):
        return z


class B:
    pass


class C(A):
    pass


class D:
    def m(self, y, z=1):
        return y + z


def outer():
    def inner(p):
        return p
    return inner


def attempt(label, thunk):
    try:
        print(label, thunk())
    except TypeError as error:
        print(label, "TypeError:", error)


attempt("f()", lambda: f())
attempt("f(1)", lambda: f(1))
attempt("f(1, 2, 3)", lambda: f(1, 2, 3))
attempt("f(1, c=2)", lambda: f(1, c=2))
attempt("f(1, a=2)", lambda: f(1, a=2))
attempt("f(1, 2)", lambda: f(1, 2))
attempt("four()", lambda: four())
attempt("four(1)", lambda: four(1))
attempt("four(1, 2)", lambda: four(1, 2))
attempt("g(1, c=3)", lambda: g(1, c=3))
attempt("g(1)", lambda: g(1))
attempt("g()", lambda: g())
attempt("g(1, 2, 3)", lambda: g(1, 2, 3))
attempt("g(1, 2, 3, c=1)", lambda: g(1, 2, 3, c=1))
attempt("g(1, 2, 3, 4, c=1, d=2)", lambda: g(1, 2, 3, 4, c=1, d=2))
attempt("g(1, x=1, c=2)", lambda: g(1, x=1, c=2))
attempt("posonly(1, 2)", lambda: posonly(1, 2))
attempt("posonly(a=1, b=2)", lambda: posonly(a=1, b=2))
attempt("posonly(1, 2, a=3)", lambda: posonly(1, 2, a=3))
attempt("star()", lambda: star())
attempt("star(1, 2, 3)", lambda: star(1, 2, 3))
attempt("star(1, b=2)", lambda: star(1, b=2))
attempt("keywords(1, b=2)", lambda: keywords(1, b=2))
attempt("keywords(1, 2)", lambda: keywords(1, 2))
attempt("keywords(1, a=2)", lambda: keywords(1, a=2))
attempt("A()", lambda: A())
attempt("A(1, 2)", lambda: A(1, 2))
attempt("A(x=1, y=2)", lambda: A(x=1, y=2))
attempt("C()", lambda: C())
attempt("B(1)", lambda: B(1))
attempt("B(x=1)", lambda: B(x=1))
attempt("A(1).m()", lambda: A(1).m())
attempt("A(1).m(1, 2)", lambda: A(1).m(1, 2))
attempt("A(1).m(1)", lambda: A(1).m(1))
attempt("A.s()", lambda: A.s())
attempt("A.s(1, 2)", lambda: A.s(1, 2))
attempt("outer()(1, 2)", lambda: outer()(1, 2))
attempt("outer()()", lambda: outer()())


def pick(i):
    return A(10) if i == 0 else D()


for i in range(2):
    receiver = pick(i)
    attempt("pick(%d).m(1, 2, 3)" % i, lambda: receiver.m(1, 2, 3))
    attempt("pick(%d).m(1)" % i, lambda: receiver.m(1))

attempt("f(side(1), side(2), side(3))", lambda: f(side(1), side(2), side(3)))
