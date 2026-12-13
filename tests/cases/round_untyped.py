"""round() of values whose type is only known at run time: ints, floats and
bools from a dict, and CPython's TypeError for the rest."""
import math

scores = {"a": math.log(3), "b": 2, "c": True, "d": 2.5, "e": 3.5}
for k in scores:
    v = scores[k]
    print(k, round(v), round(v, 2), type(round(v)).__name__)
items = [1.25, "x", None]
for it in items:
    try:
        print(round(it, 1))
    except TypeError as e:
        print("TypeError", e)
