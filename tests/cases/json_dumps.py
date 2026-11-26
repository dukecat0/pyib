# json.dumps: indent, sort_keys, ensure_ascii, separators, number forms and
# CPython's TypeErrors.
import json
def attempt(name, thunk):
    try:
        print(name, thunk())
    except TypeError as error:
        print(name, "TypeError", error)
doc = {"b": [1, 2.5, None, True, False], "a": {"x": "y\n\"q\"", "n": -0.0}, 3: "int key", "e": [], "f": {}}
attempt("plain", lambda: json.dumps(doc))
attempt("indent", lambda: json.dumps({"b": 1, "a": [1, {"c": 2}]}, indent=2, sort_keys=True))
attempt("sorted", lambda: json.dumps({"b": 1, "a": 2, "c": [3]}, sort_keys=True))
attempt("unicode", lambda: json.dumps(["héllo", "中", "😀"]))
attempt("unicode raw", lambda: json.dumps(["héllo", "中"], ensure_ascii=False))
attempt("separators", lambda: json.dumps({"a": [1, 2]}, separators=(",", ":")))
attempt("floats", lambda: json.dumps([1.0, 1e20, 1e-7, 0.1, float("nan"), float("inf"), 1180591620717411303424]))
attempt("tuple", lambda: json.dumps((1, "a")))
attempt("bad", lambda: json.dumps({"s": {1, 2}}))
attempt("bad key", lambda: json.dumps({(1, 2): 3}))
attempt("indent0", lambda: json.dumps([1, [2]], indent=0))
roundtrip = json.loads(json.dumps(doc, sort_keys=False))
print(roundtrip["a"], roundtrip["3"])
