import numpy as np

# Basic indexing with a slice and at least one other axis: w[:, a:b], a[i, j:k],
# a[s, t, u]. Every result is a view, so writes through it reach the base.
w = np.arange(24.0).reshape(4, 6)
print(w[:, 2:4], w[:, 2:4].shape, w[:, 2:4].strides)
print(w[1, 2:5], w[1, 2:5].shape)
print(w[1:3, ::2], w[1:3, ::2].strides)
print(w[:, 4], w[:, -1], w[-2:, -3:])
print(w[::2, 1::3], w[:, :], w[:2, :].shape)
print(w[0:10, 5:100], w[3:1, :].shape, w[:, 7:9].shape, w[:, 7:9])
print(w[-100:2, -2:])

# Bounds from variables, including None through a variable.
lo = 1
hi = 4
stride = 2
nothing = None
print(w[:, lo:hi], w[lo, lo:hi:stride], w[nothing:hi, lo:nothing])
print(w[:, True:3])


def head(matrix, h, width):
    # The GPT-2 shape: one head's columns of a fused projection.
    return matrix[:, h * width:(h + 1) * width]


fused = np.arange(48.0).reshape(4, 12)
for h in range(3):
    print(h, head(fused, h, 4))
print(np.concatenate([head(fused, h, 4) for h in range(3)], axis=1))

# Views share the buffer.
cols = w[:, 1:3]
w[0, 1] = 100.0
print(cols[0])
print((cols * 2.0).sum(), np.matmul(np.ones((2, 4)), w[:, 1:3]), cols.T)
print(np.array(cols), np.array(cols).strides)

# Three dimensions and dropped axes.
x = np.arange(60).reshape(3, 4, 5)
print(x[1, 1:3], x[:, 2, ::2], x[0:2, :, 4], x[:, 1:3, 1:4].shape)
print(x[2, ::3, 1:], x[:, :, 3:].sum(), x[1:, 0, :2])
print(x[-1, -2:, -1], x[::2, ::2, ::2])

# Other dtypes keep theirs.
b = np.array([[True, False, True], [False, True, False]])
print(b[:, 1:], b[1, :2], b[:, 1:].dtype)
f = np.array(np.arange(12.0), dtype=np.float16).reshape(3, 4)
print(f[:, ::3], f[1, 1:3].dtype)
i8 = np.array(np.arange(12), dtype=np.int8).reshape(3, 4)
print(i8[1:, 2], i8[:, 1:2].dtype)

# Empty extents.
e = np.zeros((2, 0, 3))
print(e[:, :, 1:].shape, e[1, :, :2].shape, e[:, :, 1:])
