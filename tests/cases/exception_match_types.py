# An `except` clause whose expression is not an exception class raises
# TypeError when the clause is reached -- in place of the exception being
# handled, so the handler around the `try` sees the TypeError. pyib used to
# treat it as a clause that never matches and let the ValueError through.
try:
    try:
        raise ValueError("x")
    except 42:
        print("matched 42")
except TypeError as error:
    print("TypeError:", error)
except ValueError:
    print("ValueError escaped")

# Every element of a tuple is checked, even after one that matches.
try:
    try:
        raise ValueError("y")
    except (ValueError, "nope"):
        print("matched tuple")
except TypeError as error:
    print("TypeError:", error)

# A clause that is never reached is never checked.
try:
    print("no exception")
except 42:
    print("unreachable")

# Ordinary clauses are unaffected.
try:
    raise KeyError("k")
except (IndexError, KeyError) as error:
    print("caught KeyError", error)

try:
    try:
        raise IndexError("i")
    except ValueError:
        print("wrong clause")
    except IndexError:
        print("caught IndexError")
except TypeError:
    print("unexpected TypeError")


def handle(kind):
    try:
        if kind:
            raise ValueError("v")
        return "quiet"
    except "ValueError":
        return "matched string"


try:
    print(handle(False))
    print(handle(True))
except TypeError as error:
    print("TypeError:", error)
