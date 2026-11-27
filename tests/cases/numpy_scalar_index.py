"""Indexing a NumPy scalar raises IndexError; assigning into one, TypeError."""
import numpy as np

a = np.array([1.5, 2.0, 3.0])
s = a[0]
for f in [lambda: s[0], lambda: s[1:], lambda: a.sum()[0], lambda: np.float64(2.0)[0]]:
    try:
        print(f())
    except IndexError as e:
        print("IndexError", e)
try:
    s[0] = 1
except TypeError as e:
    print("TypeError", e)
m = np.array([[1, 2], [3, 4]])
print(m[0][1], m[1, 0], m[0][1:], m.sum())
try:
    print(m[0][1][0])
except IndexError as e:
    print("IndexError", e)
try:
    print(m[0, 1][0])
except IndexError as e:
    print("IndexError", e)
