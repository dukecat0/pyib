# Operations the type matrix found refused or wrong: str.join of untyped values,
# str() of bytes/arrays/objects, sorted/tuple/any of non-iterables, `in` on
# ranges and arrays, and + / * on kinds that do not support them (TypeError,
# never a concatenation of payloads), with Counter + and -.
import numpy as np
from collections import Counter, defaultdict
def attempt(name, thunk):
    try:
        print(name, repr(thunk()))
    except TypeError as error:
        print(name, "TypeError", error)
class Thing:
    pass
attempt("sorted int", lambda: sorted(3))
attempt("sorted none", lambda: sorted(None))
attempt("sorted bytes", lambda: sorted(b"ba"))
attempt("sorted array", lambda: sorted(np.array([3.0, 1.0])))
attempt("sorted obj", lambda: sorted(Thing()))
attempt("any float", lambda: any(2.5))
attempt("enumerate bool", lambda: list(enumerate(True)))
attempt("tuple int", lambda: tuple(3))
attempt("tuple none", lambda: tuple(None))
attempt("tuple list", lambda: tuple([1, 2]))
attempt("tuple str", lambda: tuple("ab"))
attempt("tuple tuple", lambda: tuple((1, 2)))

containers = [range(1, 4), range(0, 10, 3), range(5, 0, -2), np.array([3.0, 1.0, 2.0]), np.array([[3, 1], [2, 4]])]
for c in containers:
    print([n in c for n in [1, "a", 2.0, 2.5, True, 9, 3]])
mixed = containers + [0]
for c in mixed[:5]:
    print([n in c for n in [1, "a", 2.0, 2.5, True, 9, 3]])
attempt("scalar", lambda: 1 in np.float64(1.5))
u = [np.float64(1.5), 0][0]
attempt("scalar untyped", lambda: 1 in u)
print(5 not in range(3), 2 not in np.arange(4))


attempt("none+none", lambda: None + None)
attempt("dict+dict", lambda: {"a": 1} + {"b": 2})
attempt("set+set", lambda: {1} + {2})
attempt("range+range", lambda: range(2) + range(2))
attempt("dict*2", lambda: {"a": 1} * 2)
attempt("set*2", lambda: {1} * 2)
attempt("none*2", lambda: None * 2)
attempt("counter+counter", lambda: Counter("aab") + Counter("bcc"))
attempt("counter-counter", lambda: Counter("aab") - Counter("abb"))
attempt("counter*2", lambda: Counter("a") * 2)
mixed = [None, {"a": 1}, Counter("ab"), 0]
attempt("u none", lambda: mixed[0] + mixed[0])
attempt("u dict", lambda: mixed[1] + mixed[1])
attempt("u counter", lambda: mixed[2] + mixed[2])
attempt("int+str", lambda: 1 + "a")
print(1 + 2, 2.5 * 2, "a" + "b", [1] * 2)
attempt("str+int", lambda: "a" + 1)
attempt("str+list", lambda: "a" + [1])
attempt("list+str", lambda: [1] + "a")
attempt("u str+int", lambda: [ "a", 0][0] + 1)
attempt("u int+str", lambda: [1, "x"][0] + "a")
attempt("u str+str", lambda: ["a", 0][0] + "b")
attempt("u list+int", lambda: [[1], 0][0] + 1)
s = ""
for part in ["x", "y", "z"]:
    s = s + part
print(s)

print(str(b"ab"), str(np.array([1.0, 2.0])), str(np.float64(1.5)), str(1 + 2j), str(Thing()).split(" at ")[0])
mixed = [b"x", np.array([[1, 2], [3, 4]]), 0]
print(str(mixed[0]), str(mixed[1]), f"{mixed[0]}")
print("-".join(["a", "b"]), "-".join("xy"), "-".join({"k": 1}))

attempt("ints", lambda: "-".join([3, 1, 2]))
attempt("mixed", lambda: "-".join(["a", 1]))
attempt("bytes", lambda: "-".join(b"ab"))
attempt("array", lambda: "-".join(np.array([1.0])))
attempt("dd", lambda: "-".join(defaultdict(list, {"k": [1]})))
attempt("ok", lambda: "-".join(("a", "b")))

t = Thing()
attempt("obj+obj", lambda: t + t)
attempt("obj*2", lambda: t * 2)
attempt("2*obj", lambda: 2 * t)
u = [t, 0][0]
attempt("u obj+obj", lambda: u + u)
attempt("len scalar", lambda: len(np.float64(1.5)))
attempt("len array", lambda: len(np.zeros((3, 2))))
v = [np.float64(1.5), 0][0]
attempt("u len scalar", lambda: len(v))
