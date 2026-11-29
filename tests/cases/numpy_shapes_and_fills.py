"""np.full/full_like/zeros_like/ones_like, np.triu, transpose with axes,
swapaxes, np.split, np.std and the var/std methods, and Ellipsis/newaxis
indexing -- the array plumbing attention and layer-norm code leans on."""
import numpy as np

print(np.full((2, 3), 7.0))
b = np.full(4, 2, dtype=np.int64)
print(b, b.dtype)
print(np.full(3, True), np.full((2,), 1.5, np.float32).dtype)
print(np.full((2, 2), fill_value=3))
x = np.arange(6).reshape(2, 3)
print(np.full_like(x, 9), np.full_like(x, 0.5).dtype, np.full_like(x, 0.5, dtype=np.float64))
print(np.zeros_like(x), np.ones_like(x.astype(np.float32)).dtype, np.zeros_like([1.0, 2.0]))

m = np.ones((4, 4))
print(np.triu(m))
print(np.triu(m, k=1))
print(np.triu(m, -1)[3])
print(np.triu([1, 2, 3]))

t = np.arange(24.0).reshape(2, 3, 4)
print(np.transpose(t).shape, np.transpose(t, (0, 2, 1)).shape, t.transpose(1, 0, 2).shape)
print(t.transpose((2, 0, 1)).shape, t.transpose(-1, 0, 1).shape, t.transpose().shape)
print(np.swapaxes(t, 0, 2).shape, t.swapaxes(1, -1).shape)
view = t.transpose(0, 2, 1)
view[0, 0, 1] = -5.0
print(t[0, 1, 0], np.transpose([[1, 2], [3, 4]]))

pieces = np.split(np.arange(6), 3)
print(pieces, len(pieces))
print(np.split(np.arange(10), [2, 5, 20]))
halves = np.split(t, 2, axis=-1)
print([p.shape for p in halves], halves[1][0, 0])
q, k, v = np.split(np.arange(12.0).reshape(2, 6), 3, axis=1)
print(q, k, v)

data = np.array([[1.0, 2.0, 4.0], [3.0, 5.0, 9.0]])
print(np.std(data), np.std(data, axis=1), np.std(data, axis=0, ddof=1))
print(data.var(axis=-1, keepdims=True), data.std(axis=-1, keepdims=True))
mean = data.mean(axis=-1, keepdims=True)
normed = (data - mean) / np.sqrt(data.var(axis=-1, keepdims=True) + 1e-5)
print(np.round(normed, 6))

print(t[..., :2].shape, t[..., 1].shape, t[0, ...].shape, t[..., 0, :].shape)
print(t[:, None, :, :].shape, t[..., None].shape, t[None, ...].shape, t[:, :, None, 1:3].shape)
print(t[..., -1])
print(t[1, ..., 2])
mask = np.ones((2, 4))[:, None, None, :]
print(mask.shape, mask.strides[1])
part = t[..., :2]
part[0, 0, 0] = 99.0
print(t[0, 0, 0], ...)
