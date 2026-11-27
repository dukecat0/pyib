"""`dict.copy()` (shallow, keeping a Counter's or defaultdict's kind) and
`dict.clear()`; `copy()` on values whose type is only known at run time;
`dict.fromkeys`."""
from collections import Counter, defaultdict
d = {"a": 1}
e = d.copy()
e["b"] = 2
print(d, e)
e.clear()
print(e, len(e))
c = Counter("aab")
print(c.copy(), type(c.copy()).__name__)
dd = defaultdict(list)
dd["x"].append(1)
d2 = dd.copy()
d2["y"].append(2)
print(dict(dd), dict(d2), type(d2).__name__)
cfg = {"lr": 0.1, "layers": [1, 2]}
snapshot = cfg.copy()
snapshot["lr"] = 0.2
snapshot["layers"].append(3)
print(cfg, snapshot)


def reset(state):
    state.clear()
    state["fresh"] = True
    return state


print(reset({"x": 1, "y": 2}))
mixed = [[1, 2], {1, 2}, {"k": 1}]
print([type(m.copy()).__name__ for m in mixed])
keys = ["a", "b"]
d = dict.fromkeys(keys, 0)
e = dict.fromkeys("xy")
print(d, e)
