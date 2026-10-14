import numpy as np


def scaled_sum(a, factor, b):
    return a * factor + b


for dtype in [np.bool_, np.int8, np.int64, np.float16, np.float64]:
    a = np.array([1, 2, 3, 4], dtype=dtype)
    b = np.array([4, 3, 2, 1], dtype=dtype)
    result = scaled_sum(a, 2.0, b)
    print(result, result.dtype, result.shape)
    print(scaled_sum(a[::2], 2.0, b[::2]))
    print(scaled_sum(a.reshape(2, 2).T, 2.0, b.reshape(2, 2)))
    print(scaled_sum(a.reshape(2, 2), 2.0, b[:2]))
    print(scaled_sum(a[:0], 2.0, b[:0]))
    print(scaled_sum(np.array(1, dtype=dtype), 2.0, np.array(2, dtype=dtype)))

# Contracting into an FMA would change this result from zero to -2**-54.
a = np.array([0.9999999925494194])
b = np.array([-1.0])
print(scaled_sum(a, 1.0000000074505806, b))

# The intermediate is observable and must keep its own storage.
a = np.array([1.0, 2.0])
temporary = a * 2.0
result = temporary + a
temporary[0] = 7.0
print(result, temporary, a)


def mutate(a):
    a[0] = 9.0
    return a


a = np.array([1.0, 2.0])
print(a * 2.0 + mutate(a))

# Mutation and exception handling preserve eager evaluation.
a = np.array([1.0, 2.0])
try:
    print(a * 2.0 + a)
except ValueError:
    print("unexpected")

# Both input reads may alias, but the result is independently allocated.
a = np.arange(32768.0)
for i in range(10):
    result = a * 2.0 + a
print(result.sum(), a.sum())
