"""`&`, `|`, `^`, `~` and their ufunc names on bool and integer arrays, the
logical_* ufuncs on any numeric array, and the boolean masks they make --
`(x > lo) & (x < hi)`, `~mask`, `mask |= other` -- as attention-mask and
filtering code combines them."""
import numpy as np

a = np.array([True, False, True, False])
b = np.array([True, True, False, False])
print(a & b, a | b, a ^ b, ~a, (a & b).dtype)
i = np.arange(-3, 6)
print(i & 3, i | 8, i ^ 5, ~i, 6 & i, i ^ -1)
print(np.bitwise_and(i, 6), np.bitwise_or(i, [1]), np.bitwise_xor(12, i), np.invert(i), np.bitwise_not(a))
small = np.array([1, -2, 127], dtype=np.int8)
print(~small, (small & 3).dtype)
x = np.linspace(0.0, 1.0, 9)
m = (x > 0.2) & (x < 0.8)
print(m, x[m], x[~m], x[(x < 0.1) | (x > 0.9)])
print(np.logical_and(x > 0.2, x < 0.6), np.logical_or(x < 0.1, x > 0.95))
print(np.logical_xor(i > 0, i % 2 == 0), np.logical_not(m), np.logical_not(i))
print(np.logical_and(i, [1]), np.logical_or(0.0, x))
mask = np.zeros(5, dtype=bool)
mask |= np.array([1, 0, 1, 0, 0]) > 0
mask &= np.arange(5) < 2
mask ^= np.array([False, False, False, False, True])
print(mask)
grid = np.arange(12).reshape(3, 4)
print((grid % 2 == 0) & (grid > 3), grid & np.array([1, 2, 4, 8]), (grid.T & 1).shape)
causal = ~np.triu(np.ones((4, 4), dtype=bool), k=1)
print(causal)
padding = np.array([1, 1, 1, 0]) == 1
print(causal & padding[None, :])
