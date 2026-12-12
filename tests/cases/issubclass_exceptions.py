"""`issubclass` on exception classes: builtin ones, user subclasses, and
`type(e)` of a caught exception, against single classes and tuples that mix
exception and ordinary classes.
"""


class MyError(ValueError):
    pass


class Deeper(MyError):
    pass


class Plain:
    pass


def classify(error):
    kind = type(error)
    return (
        kind.__name__,
        issubclass(kind, Exception),
        issubclass(kind, LookupError),
        issubclass(kind, (KeyError, ValueError)),
        issubclass(kind, (int, Plain)),
        issubclass(kind, MyError),
    )


for thunk in (lambda: [][1], lambda: {}["k"], lambda: int("x"), lambda: 1 // 0):
    try:
        thunk()
    except Exception as error:
        print(classify(error))
for error in (MyError("a"), Deeper("b")):
    try:
        raise error
    except ValueError as caught:
        print(classify(caught))
print(issubclass(KeyError, LookupError), issubclass(LookupError, KeyError))
print(issubclass(Deeper, ValueError), issubclass(ValueError, Deeper))
print(issubclass(KeyError, int), issubclass(int, KeyError), issubclass(Plain, Exception))
print(issubclass(UnboundLocalError, NameError), issubclass(NameError, UnboundLocalError))
print(issubclass(bool, (KeyError, int)))
