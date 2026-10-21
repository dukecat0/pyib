"""Binary ufuncs share promotion, broadcasting, masks and output handling."""
import numpy as np

for kind in [np.float16, np.float64, np.int8, np.int64]:
    a = np.array([1, 2, 3], dtype=kind)
    b = np.array([2, 1, 2], dtype=kind)
    print(np.add(a, b), np.subtract(a, b), np.multiply(a, b))
    print(np.divide(a, b), np.floor_divide(a, b), np.power(a, b))
    print(np.equal(a, b), np.not_equal(a, b), np.less(a, b))
    print(np.less_equal(a, b), np.greater(a, b), np.greater_equal(a, b))
    print(np.add(a, 2).dtype, np.add(a, 0.5).dtype, np.add(2, a))

print(np.add(True, True), np.multiply(np.array([True, False]), True))
print(np.add(np.float16(0.5), np.float16(0.25)), np.add(1, 2), np.true_divide(1, 2))
a = np.arange(6.0).reshape(2, 1, 3)
b = np.array([10.0, 20.0]).reshape(1, 2, 1)
out = np.ones((2, 2, 3))
mask = np.array([True, False, True])
print(np.add(a, b, out=out, where=mask) is out, out)
print(np.add(a, b, out=(out,), where=False) is out, out)
x = np.arange(6.0)
print(np.add(x[:-1], 10, out=x[1:]), x)
print(np.add(np.array(2), np.array(3)).shape)

for kind in [np.float16, np.float64]:
    values = np.array([1.0, -1.0, 0.0, -0.0, 0.3, -0.3], dtype=kind)
    divisor = np.array([0.1], dtype=kind)
    print(np.floor_divide(values, divisor), np.floor_divide(values, -divisor))
print(np.power(np.array([-2, -1, 0, 1, 2]), 1000000))
