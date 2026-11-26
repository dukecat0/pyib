# Iterating an ndarray that reaches a function as an untyped parameter.
#
# `show` is called with arrays and with a list, so its parameter has no
# compile-time type. The counted loop sized and indexed it as a list -- it read
# the array id as a list id -- so `for v in x` printed nothing or garbage,
# `[v for v in x]` gave `[0.0]` and `sum(x)` added table payloads. Now an
# array walks its leading axis (NumPy scalars, or rows of a deeper array), and
# `sum` adds ndarray elements with `+`. The arrays inside the lists print with
# their repr, `array([...])`.

import numpy as np


def show(x):
    for v in x:
        print(v)
    print([v for v in x])
    print(list(x), sum(x), len(x))


show(np.array([1.0, 2.0]))
show(np.array([[1, 2], [3, 4]]))
show(np.array([[[1.5], [2.5]], [[3.5], [4.5]]], dtype=np.float32))
show([5, 6])
print(repr(np.array([1.0, 2.0], dtype=np.float32)), [np.array([True, False])], {"w": np.zeros((2, 2))})

# `len` of an untyped array read it as a list row unless the program imported
# `pyib_capi`: a loop before it was enough to change the answer.


def length_after_loop(x):
    n = 0
    for i in range(3):
        n += i
    return len(x)


print(length_after_loop(np.array([[1, 2], [3, 4]])), length_after_loop([[1], [2]]))
print(length_after_loop(np.zeros((5, 2))))
