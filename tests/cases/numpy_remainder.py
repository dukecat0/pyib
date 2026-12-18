"""`%`, np.remainder and np.mod on arrays: Python's modulo (the result takes
the divisor's sign), across int64, float64, float32 and bool, with scalars on
either side, broadcasting, strided views and in place."""
import numpy as np

a = np.arange(-6, 7)
print(a % 4, a % -4, a.dtype)
print(7 % np.array([3, -3, 5]), np.remainder(a, 3), np.mod(a, -5))
f = np.array([-7.5, -2.0, -0.0, 0.0, 1.25, 7.5])
print(f % 2.0, f % -2.0, np.remainder(f, 0.75))
print(np.array([5.5], dtype=np.float32) % 2, (np.array([5.5], dtype=np.float32) % 2).dtype)
print(np.array([True, False]) % np.array([True, True]))
g = np.arange(12).reshape(3, 4)
print(g % np.array([1, 2, 3, 4]), g[:, ::2] % 3, g.T % 5)
w = np.arange(10.0)
w %= 3
print(w)
x = (np.arange(2 * 4 * 8, dtype=np.float64).reshape(2, 4, 8) % 5) * 0.1
print(x[1, 2])
print(np.arange(10) % 3 == 0)
