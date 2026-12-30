import math
import sys

ANSWER = 42
GREETING = "hi"


def read_globals():
    g = globals()
    return g["ANSWER"], g["GREETING"], g["__name__"], "ANSWER" in g


def main():
    print(read_globals())
    mods = sys.modules
    print("sys" in mods, "__main__" in mods, "math" in mods)
    s = mods["sys"]
    m = mods["math"]
    print(s.__name__, m.__name__, type(s).__name__)
    print(str(s).startswith("<module 'sys'"), s == mods["sys"], s == m)
    print(hasattr(s, "__name__"), hasattr(s, "no_such_attr"))
    print(math.sqrt(9.0))


main()
