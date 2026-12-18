"""np.expand_dims, np.squeeze and ndarray.squeeze (views), np.broadcast_to,
and np.isclose/np.allclose with NumPy's tolerance rule and weak scalars."""
import numpy as np
a = np.arange(6.0).reshape(2, 3)
e = np.expand_dims(a, 0)
print(e.shape, np.expand_dims(a, -1).shape, np.expand_dims(a, (0, 2)).shape, np.expand_dims(a, axis=1).shape)
e[0, 1, 2] = 50.0
print(a[1, 2])
s = np.squeeze(np.zeros((1, 3, 1)))
print(s.shape, np.squeeze(np.zeros((1, 3, 1)), axis=0).shape, np.squeeze(np.zeros((1, 3, 1)), axis=(0, 2)).shape)
print(np.zeros((1, 3, 1)).squeeze().shape, np.ones((2, 1)).squeeze(1), np.ones((2, 1)).squeeze(axis=-1).shape)
print(np.squeeze([[5]]), np.squeeze(np.array([[1, 2]])))
b = np.broadcast_to(np.array([1, 2, 3]), (2, 3))
print(b, b.shape, b.dtype)
print(np.broadcast_to(np.arange(2.0).reshape(2, 1), (3, 2, 4)).sum(), np.broadcast_to(5, (2,)))
print(np.allclose(np.ones(3), np.ones(3) + 1e-9), np.allclose([1.0, 2.0], [1.0, 2.1]))
print(np.allclose(1.0, 1.0 + 1e-6), np.allclose(np.ones(3), 1.0), np.allclose([1e10, 1e-7], [1.00001e10, 1e-8]))
print(np.allclose([np.nan], [np.nan]), np.allclose([np.nan], [np.nan], equal_nan=True), np.allclose([np.inf], [np.inf]))
print(np.allclose([1.0, 2.0], [1.0, 2.01], atol=0.1), np.allclose([1.0], [1.05], 0.1), np.allclose([1.0], [1.05], rtol=0.0, atol=0.01))
print(np.isclose([1.0, 2.0, np.nan], [1.0, 2.5, np.nan]), np.isclose(1.0, 1.0), np.isclose(np.arange(3), 1))
f = np.array([1.0, 1.0001], dtype=np.float32)
print(np.isclose(f, np.float32(1.0)), np.allclose(f, 1.0, rtol=1e-4), np.isclose(f, 1.0, rtol=1e-4))
print(type(np.allclose([1.0], [1.0])).__name__)


def squeeze_any(x):
    # An untyped receiver: the method is found at run time.
    return x.squeeze()


print(squeeze_any(np.zeros((1, 4))).shape)
v = np.squeeze(a.reshape(1, 6))
v[0] = -1.0
print(a[0, 0])
