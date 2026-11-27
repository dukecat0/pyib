"""NumPy in-place arithmetic (aliases see it), integer-array advanced
indexing over a tuple, ndarray.argmax/argmin, and an int that may be a
bigint as an array operand."""
import numpy as np

w = np.zeros(3)
alias = w
for step in range(3):
    grad = np.ones(3) * (step + 1)
    w -= 0.1 * grad
print(w, alias is w, alias)
a = np.arange(6.0).reshape(2, 3)
a *= 2
a += np.array([1.0, 0.0, -1.0])
a /= 2
print(a)
b = np.arange(4)
b += 3
b *= b
print(b, b.dtype)
s = 2.0
s += np.array([1.0, 2.0])
print(s)
m = np.array([[0.1, 0.9, 0.0], [0.7, 0.2, 0.1], [0.3, 0.3, 0.4]])
print(m.argmax(), m.argmax(axis=1), m.argmin(axis=0), m.argmax(axis=-1).tolist())
print(m[np.arange(3), np.array([1, 0, 2])], m[[0, 2], [2, 0]], m[0, [1, 2]])
n = 3
print((np.ones(2) * 1.5) * (n + 1), (n * 2) + np.zeros(2))
