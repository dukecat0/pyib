# float32 through the compiler: the scalar class and its aliases, dtype
# strings, promotion with Python scalars and other dtypes, single-precision
# arithmetic, the dense kernels and reductions, a matmul large enough to reach
# BLAS (small integers, so any summation order is exact), and printing at the
# float32 notation cutoffs.
import numpy as np

a = np.array([0.1, 0.2, 1.0 / 3.0, -2.5], dtype=np.float32)
b = np.array([1.5, -0.25, 3.0, 7.0], dtype="float32")
print(a, b)
print(a.dtype, a.dtype.name, a.dtype.itemsize, a.dtype.char, a.dtype.kind, np.dtype("f4"), np.dtype(np.single))
print(np.float32 == np.single, np.dtype("float32") == np.float32)

# Single-precision arithmetic, rounded at each step.
print(a + b, a - b, a * b, a / b)
print(a * 2.0, a + 1, a ** 2, a // 0.07, -a, abs(a), abs(np.array([-3, 2])))
print((a * 2.0).dtype, (a + 1).dtype, (a + np.ones(4)).dtype)
print((a + np.array([1, 2, 3, 4], dtype=np.int8)).dtype, (a + np.array([1, 2, 3, 4], dtype=np.float16)).dtype)
print((a + np.arange(4)).dtype)

# Unary ufuncs: libm's float functions, as numpy's float32 loops.
x = np.array([0.5, 1.25, 2.0, 3.5], dtype=np.float32)
print(np.exp(x), np.log(x), np.sqrt(x), np.tan(x), np.log10(x), np.floor(x * 3), np.square(x))

# Scalars.
s = a[2]
print(s, a[0], float(s), s.item(), s * 3, np.float32(16777216.0), np.float32(999999.0), np.float32(1e-5))

# Reductions, whole-array and along axes.
m = np.arange(24.0).astype(np.float32).reshape(4, 6) / np.float32(7)
print(np.sum(m), np.mean(m), np.max(m), np.min(m))
print(np.sum(m, axis=0), np.mean(m, axis=1), np.max(m, axis=1), np.sum(m, axis=1, keepdims=True))
print(np.sum(m, dtype=np.float64), np.mean(m.astype(np.float64)))

# Matmul: small, and large enough for BLAS, on exact integer values.
small = np.arange(12.0).astype(np.float32).reshape(3, 4)
print(np.matmul(small, small.T), (small @ small.T).dtype)
counts = np.arange(64 * 64.0)
big = (counts - np.floor(counts / 7.0) * 7.0).astype(np.float32).reshape(64, 64)
product = big @ big
print(product.dtype, np.sum(product), product[3, 5], product[63, 0])

# Casts and joins.
print(a.astype(np.float64), a.astype(np.float16), np.array([1.5, 2.5]).astype(np.float32))
print(np.concatenate([a, b]), np.stack([a, b]).shape, np.concatenate([a, np.ones(2)]).dtype)

# Printing at the cutoffs: 1e6 and 1e-4 in float32, and shortest digits.
print(np.array([999999.0], dtype=np.float32), np.array([1e6], dtype=np.float32))
print(np.array([1e-4], dtype=np.float32), np.array([1e-5, 1.0], dtype=np.float32))
print(np.array([16777217.0, 3.4028235e38], dtype=np.float32), np.array([0.015625], dtype=np.float32))
