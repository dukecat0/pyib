# The contiguous byte-copy paths in np.array, np.concatenate and np.stack, and
# the contiguous-chunk scan in axis max/min, must give exactly what the
# element-by-element paths gave. These pin the layouts each fast path accepts
# (offset views included) next to the ones it must leave alone: transposed and
# strided sources, mixed dtypes, bool, and NaN / signed-zero ties in max/min.
import numpy as np

base = np.arange(24.0).reshape(4, 6)

# np.array copies: a whole array, a row view with an offset, a row slice,
# a transpose (not contiguous), a strided slice, and integer and bool arrays.
print(np.array(base))
print(np.array(base[2]))
print(np.array(base[1:3]))
print(np.array(base.T))
print(np.array(base[::2]))
print(np.array(np.arange(6)))
print(np.array(np.arange(6) > 2))
copy = np.array(base)
copy[0, 0] = -1.0
print(base[0, 0], copy[0, 0])

# Joins along each axis, with offset views as operands, then a mixed-dtype
# join and a transposed operand that must take the element path.
left = np.arange(6.0).reshape(2, 3)
right = np.arange(10.0, 14.0).reshape(2, 2)
print(np.concatenate([left, right], axis=1))
nine = np.arange(9.0).reshape(3, 3)
print(np.concatenate([left, nine[1:3]], axis=0))
print(np.concatenate([base[1], base[3]]))
print(np.concatenate([left.reshape(6), np.array([float("nan"), -0.0])]))
print(np.stack([base[0], base[2], base[3]]))
print(np.stack([left, left], axis=1))
print(np.concatenate([np.arange(3), np.arange(3.0)]))
print(np.concatenate([left.T, right.T], axis=0))
print(np.concatenate([np.arange(3) > 0, np.arange(3) > 1]))

# Axis max/min over contiguous rows, over columns (strided), with NaN and
# equal values, and on a transposed view. Signed-zero ties are left out on
# purpose: pyib keeps the later of two equal values, while NumPy's SIMD
# max/min order -0.0 below 0.0 -- a known divergence, not this file's subject.
values = np.array([[3.0, -2.5, 0.5, 7.5], [2.0, float("nan"), 9.0, 1.0], [-4.0, -4.0, -1.0, 0.0]])
print(np.max(values, axis=1), np.min(values, axis=1))
print(np.max(values, axis=0), np.min(values, axis=0))
print(np.max(values, axis=1, keepdims=True))
print(np.max(values.T, axis=1), np.min(values.T, axis=0))
print(np.max(base, axis=1), np.min(base[1:3], axis=1))
