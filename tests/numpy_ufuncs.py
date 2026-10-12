"""NumPy ufunc names share coercion, dtype rules and view traversal."""
import numpy as np
from numpy import sin as sine

x = np.array([-1.75, -0.25, -0.0, 0.25, 1.75])
positive = np.array([0.25, 0.5, 1.0, 2.0, 10.0])
print(np.sin(x), np.cos(x), np.tan(x))
print(sine(x))
print(np.log(positive), np.log10(positive))
print(np.sqrt(positive), np.exp(x))
print(np.floor(x), np.ceil(x), np.square(x))
print(np.negative(x), np.positive(x), np.absolute(x), np.abs(x))
print(np.sin(x).dtype, np.floor(x).dtype, np.isfinite(x).dtype)

# Lists, tuples and parameters use the same array-like coercion.
print(np.sin([0, 1, 2]), np.square((1, -2, 3)))
print(np.cos([]), np.isfinite(()))


def square(value):
    return np.square(value)


print(square(x), square([1, -2, 3]), square((4, 5)))

# Integer kernels never convert the value through double.
integers = np.array([-5, -2, 0, 2, 5])
print(np.floor(integers), np.ceil(integers), np.square(integers))
print(np.floor(integers).dtype, np.negative(integers).dtype, np.square(integers).dtype)
wide = np.array([-9223372036854775808, 4611686018427387904])
print(np.negative(wide), np.absolute(wide), np.square(wide), np.floor(wide))

# bool-preserving operations and predicates have real bool buffers.
booleans = np.array([True, False, True])
print(booleans, booleans.dtype)
print(np.absolute(booleans), np.floor(booleans), np.ceil(booleans))
print(np.isfinite(booleans), np.isnan(booleans), np.isinf(booleans))
print(np.array([True, 2]).dtype, np.array([True, 2.5]).dtype)
special = np.array([float('nan'), float('inf'), -float('inf'), -0.0, 1.0])
print(np.isfinite(special), np.isnan(special), np.isinf(special))

# Strided and transposed descriptors use logical element order.
base = np.arange(1.0, 13.0)
view = base[1:10:2]
print(np.log(view), np.square(view), np.isfinite(view))
grid = base.reshape(3, 4).T
print(np.sin(grid), np.square(grid), np.floor(grid))
print(np.isfinite(grid), np.isfinite(grid).shape)
copied = np.square(view)
copied[0] = 999.0
print(view, copied, base)

# Repeated allocations exercise ownership and GC roots for shared inputs.
result = np.zeros(3)
for i in range(100):
    result = np.sin(result + 0.1)
print(result)
