"""Array joins: existing/new axes, promotion, layout, casts, out and aliases."""
import numpy as np
from numpy import concatenate as join

for kind in [np.bool_, np.int8, np.int64, np.float16, np.float64]:
    a = np.array([1, 0, 2, 3, 4, 5], dtype=kind).reshape(2, 3)
    for axis in [0, 1, -1, -2]:
        result = join((a, a), axis=axis)
        print(result, result.shape, result.dtype, result.strides)
    for axis in [0, 1, 2, -1, -3]:
        result = np.stack([a, a], axis=axis)
        print(result, result.shape, result.dtype, result.strides)
    print(np.concatenate([a.T, a], axis=None))
    print(np.stack([a.T, a.T], axis=1).strides)
    print(np.concatenate((a.T, a.T), axis=1).strides)
    print(np.concatenate([a], dtype=np.float64, casting='safe'))

print(np.stack([1, 2, 3]), np.stack([np.float16(0.5), np.float16(1)]))
print(np.concatenate([np.array(2), [3, 4]], axis=None))
print(np.concat(([1, 2], [3])))
print(np.stack(([1, 2], [3, 4]), axis=-1))
print(np.concatenate([np.zeros((2, 0, 3)), np.ones((2, 1, 3))], axis=1))
print(np.stack([np.zeros((2, 0, 3)), np.zeros((2, 0, 3))], axis=-1).strides)
print(np.concatenate([np.array([1], dtype=np.int8), np.array([2], dtype=np.float16)]).dtype)
print(np.concatenate([np.array([1], dtype=np.int64), np.array([2], dtype=np.float16)]).dtype)
print(np.concatenate(([1.7, -2.7], [3.1]), dtype=np.int8, casting='unsafe'))
print(np.stack([np.arange(3), np.arange(3)], dtype=np.int64, casting='no'))
print(np.stack(np.arange(6).reshape(2, 3), axis=1))
print(np.concatenate(np.arange(6).reshape(2, 3)))
print(np.stack(np.arange(3)))

out = np.zeros((3, 4)).T
print(np.stack([np.arange(3), np.arange(3) + 10, np.arange(3) + 20, np.arange(3) + 30], out=out) is out)
print(out, out.strides)
x = np.arange(6)
print(np.concatenate([x[3:], x[:3]], out=x) is x, x)
y = np.arange(6).reshape(2, 3)
print(np.stack([y[1], y[0]], out=y) is y, y)
wide = np.array([4611686018427387904]) + 1
print(np.concatenate([wide, wide]), np.stack([wide[0], wide[0]]))
copy = np.concatenate([wide])
copy[0] = 0
print(wide, copy)
result = np.zeros((2, 3))
for i in range(100):
    result = np.stack([result[1], result[0]])
print(result)
print(np.concatenate([np.ones((1,)*64), np.ones((1,)*64)], axis=-1).shape)

print(np.stack(([1, 2], [3, 4]), axis=True))
print(np.concatenate([np.zeros((2, 0)), np.zeros((2, 0))], axis=1))
print(np.concatenate([np.zeros((0, 3)), np.zeros((0, 3))], axis=0).strides)
special = np.array([float('nan'), float('inf'), -float('inf'), -0.0])
print(np.concatenate([special, special], dtype=np.bool_, casting='unsafe'))
print(np.stack([special, special], dtype=np.float16, casting='same_kind'))
