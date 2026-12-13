# Arrays where the compiler cannot type them, reaching `sum`, `str` and a
# container's repr. Each used to take a scalar path and print a descriptor id:
# `sum([a[0], a[1]])` was 4294967301.0, `str(v)` on an untyped array value
# 4294967300.0, and a list of arrays showed `[[0 1], [2 3]]` (str) where numpy
# shows `[array([0, 1]), array([2, 3])]` (repr).
import numpy as np

a = np.array([1.0, 2.0, 3.5])
print(sum([a[0], a[1], a[2]]))
print(sum([1, a[0], 2.5]))
g = np.arange(6).reshape(2, 3)
print(sum([g[0], g[1]]))
print(sum([2, g[1]]))
print(sum([1, 2, 3]), sum([1.5, 2]), sum([]))


def pick(which):
    out = []
    out.append(np.array([7.0, 8.0]))
    out.append(np.array([2.5])[0])
    out.append(np.arange(4).reshape(2, 2))
    out.append(3 + 4j)
    out.append(12)
    return out[which]


for which in range(5):
    print(str(pick(which)))

print([g[0], g[1]])
print([np.array([1.5, -2.0, 0.25]), np.array([True, False])])
print((np.arange(4).reshape(2, 2), np.zeros(0)))
print({"m": np.zeros((2, 0)), "v": np.ones(3, dtype=np.int8)})
print([np.array([1.0, 2.0], dtype=np.float32), np.array([0.5], dtype=np.float16)])
print([np.arange(24).reshape(2, 3, 4)])
print([np.arange(40.0)])
print([np.arange(30).astype(np.int8)])
print([np.arange(25.0) * 1e-9])
print([np.arange(2000)])
print([np.arange(2000.0).reshape(40, 50)])
print([np.arange(20).reshape(4, 5) * 1000000])
print(repr(np.arange(3)), repr(g))
