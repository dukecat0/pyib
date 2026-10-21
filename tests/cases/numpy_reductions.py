"""Module and ndarray reductions, axes, dtype, output and retained dimensions."""
import numpy as np

for kind in [np.float16, np.float64, np.int8, np.int64, np.bool_]:
    a = np.array([1, 0, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11], dtype=kind).reshape(2, 2, 3)
    print(a.sum(), a.mean(), a.min(), a.max(), a.any(), a.all())
    print(a.sum().dtype, a.mean().dtype, a.min().dtype, a.any().dtype)
    print(np.sum(a, axis=0), a.sum(axis=1), np.sum(a, axis=-1))
    print(a.mean(axis=(0, 2), keepdims=True))
    print(np.min(a, axis=(0, 1)), a.max(axis=(), keepdims=True))
    print(np.any(a, axis=2, keepdims=True), a.all(axis=0))
    print(a.T.sum(axis=1), a.T.mean(axis=(1, 2)))
    print(np.sum(a, dtype=np.float64), a.mean(dtype=np.float16))
    out = np.zeros((2, 2))
    print(np.sum(a, axis=-1, out=out) is out, out)

print(np.sum([1, 2, 3]), np.mean([1, 2, 3]), np.min([1, 2, 3]))
print(np.array(3).sum(axis=0), np.array(3).sum(keepdims=True).shape)
print(np.zeros((2, 0, 3)).sum(axis=1))
print(np.zeros((2, 0, 3)).any(axis=1), np.zeros((2, 0, 3)).all(axis=1))
a = np.arange(6.0).reshape(2, 3)
print(a.sum(axis=0, out=a[0]), a)

x = np.array([0.1]*10, dtype=np.float16).reshape(2, 5)
print(x.sum(out=np.zeros(())), x.mean(out=np.zeros(())))
print(x.sum(axis=1, out=np.zeros(2)), x.mean(axis=1, out=np.zeros(2)))
print(np.array([1.7, 2.7]).mean(out=np.zeros((), dtype=np.int64)))
print(x.mean(dtype=np.float16), x.sum(dtype=np.int8))

for dtype in [np.bool_, np.int8, np.int64, np.float16, np.float64]:
    values = np.array([0.1, 0.2, 1.7, 2.7]).reshape(2, 2)
    print(values.sum(axis=1, dtype=dtype), values.mean(axis=1, dtype=dtype))
print(np.array([float('nan'), 0.0]).sum(dtype=np.bool_))
