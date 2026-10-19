"""Contractions large enough to exercise the optional BLAS path in AOT/JIT."""
import numpy as np

a = np.arange(1024.0).reshape(32, 32)
b = np.arange(1024.0).reshape(32, 32) / 8
for x, y in [(a, b), (a.T, b), (a, b.T), (a.T, b.T)]:
    c = x @ y
    print(c.shape, c.strides, c.dtype, c.sum(), c[0][0], c[-1][-1])

# Both core strides exceed one: the adapter must pack this view.
interleaved = np.arange(2048.0).reshape(32, 64).T[::2]
c = interleaved @ b
print(c.shape, c.sum(), c[0][0], c[31][31])

v = np.arange(32.0)
print((a @ v).sum(), (v @ b).sum())
long_vector = np.arange(1024.0)[::2]
print(long_vector @ long_vector)

# Common non-C batch order and broadcasting, while preserving result strides.
x = np.arange(3072.0).reshape(32, 32, 3).T
y = np.arange(1024.0).reshape(1, 32, 32)
c = x @ y
print(c.shape, c.strides, c.sum())
x = np.ones((2, 1, 8, 16))
y = np.ones((1, 3, 16, 8))
c = x @ y
print(c.shape, c.strides, c.sum())

# Destination writes must wait until every contraction has read its inputs.
x = np.arange(1024.0).reshape(32, 32)
print(np.matmul(x, x.T, out=x.T) is x.T, x.sum(), x[0][0], x[31][31])
x = np.arange(1024.0).reshape(32, 32)
print(np.matmul(x, x, out=x) is x, x.sum())
out = np.zeros((64, 32))[::2]
print(np.matmul(a, b, out=out) is out, out.sum())
print(np.matmul(np.arange(1024).reshape(32, 32), b, dtype=np.float64).sum())

print((np.zeros((8, 0)) @ np.zeros((0, 8))).sum())
print((np.zeros((0, 8)) @ np.ones((8, 8))).shape)
