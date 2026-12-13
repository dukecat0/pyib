# np.tanh, np.maximum/np.minimum, np.argmax/np.argmin, np.where, np.tril and
# np.var against NumPy, across float64, float32 and int64, axes, keepdims,
# ddof and NaN. float32 tanh values are not printed: NumPy's own SIMD kernel
# can differ from pyib's by one ulp (DESIGN.md#numpy); its dtype is.
import numpy as np

a = np.array([[1.0, -2.0, 3.5], [0.5, 4.0, -1.0]])
f = np.array([[1.0, -2.0, 3.5], [0.5, 4.0, -1.0]], dtype=np.float32)
i = np.array([[3, 1, 4], [1, 5, 9]])
print(np.tanh(a))
print(np.tanh(f).dtype, np.tanh(i).dtype)
print(np.maximum(a, 0.0), np.minimum(a, 1.0))
print(np.maximum(f, 0.0).dtype, np.maximum(i, 2), np.minimum(i, i.T[0:2, 0:1]))
print(np.maximum(np.array([float("nan"), 1.0]), np.array([0.0, float("nan")])))
print(np.argmax(a), np.argmin(a), np.argmax(a, axis=0), np.argmax(a, axis=1), np.argmin(i, axis=-1))
print(np.argmax(np.array([1.0, float("nan"), 3.0])), np.argmax(i, axis=1, keepdims=True))
print(int(np.argmax(f)) + 1)
print(np.where(a > 0, a, 0.0), np.where(i > 2, i, -1), np.where(f > 0, f, 0.0).dtype)
print(np.tril(a), np.tril(i, -1), np.tril(np.ones((3, 3)), 1), np.tril(np.array([1, 2, 3])))
print(np.var(a), np.var(a, axis=0), np.var(a, axis=1, keepdims=True), np.var(i), np.var(f), np.var(f, axis=1))
print(np.var(a, ddof=1), np.var(np.arange(10)))
