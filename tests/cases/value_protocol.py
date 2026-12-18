# The dynamic value protocol (DESIGN.md#dynamic-value-protocol): operations on
# kinds without an emitted fast path, settled and untyped, raise CPython's
# errors or compute CPython's answer instead of reading the value as a list.


class Thing:
    pass


def attempt(name, thunk):
    try:
        print(name, repr(thunk()))
    except TypeError as error:
        print(name, "TypeError", error)
    except IndexError as error:
        print(name, "IndexError", error)
    except KeyError:
        print(name, "KeyError")
    except ValueError as error:
        print(name, "ValueError", error)


r = range(2, 20, 3)
b = "xy".encode()
mixed = [r, b, None, 4, {1, 2}, Thing(), {"k": 1}, "ab", 0]
ur, ub, unone, uint, uset, uobj, udict, ustr = mixed[0], mixed[1], mixed[2], mixed[3], mixed[4], mixed[5], mixed[6], mixed[7]

attempt("range index", lambda: r[2])
attempt("range negative", lambda: r[-1])
attempt("range out", lambda: r[10])
attempt("range slice", lambda: r[1:4])
attempt("range reverse", lambda: r[::-2])
attempt("untyped range index", lambda: ur[2])
attempt("untyped range slice", lambda: ur[1:])
attempt("bytes add", lambda: b + b)
attempt("bytes mul", lambda: b * 3)
attempt("bytes rmul", lambda: 2 * b)
attempt("untyped bytes add", lambda: ub + ub)
attempt("bytes add int", lambda: b + 1)
attempt("bytes in str", lambda: "x" in b)
attempt("bytes in int", lambda: 120 in b)
attempt("str in int", lambda: 1 in "ab")
attempt("untyped str in int", lambda: 1 in ustr)
attempt("none index", lambda: unone[0])
attempt("int index", lambda: uint[0])
attempt("set index", lambda: uset[0])
attempt("object index", lambda: uobj[0])
attempt("object slice", lambda: uobj[0:1])
attempt("dict slice", lambda: udict[0:1])
attempt("none len", lambda: len(unone))
attempt("object len", lambda: len(uobj))
attempt("object iter", lambda: [x for x in uobj])
attempt("int in", lambda: 1 in uint)
attempt("str sum", lambda: sum(ustr))
attempt("min empty", lambda: min([]))
