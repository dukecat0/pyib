# np.linspace and np.arange reproduce NumPy's values bit for bit.
#
# `start + i * step` is two roundings in NumPy. The runtime's C left it
# contractible, so once its bitcode was merged into an executable with constant
# arguments, LLVM folded the array with one rounding: 2,126 of the 4,001
# elements of `np.linspace(-30.0, 30.0, 4001)` differed, and
# `np.linspace(-1.0, 1.0, 10)[5]` was 0.11111111111111105, not
# 0.11111111111111116. Float `arange` also stepped by `step` where NumPy steps
# by `(start + step) - start`, in executables and the JIT alike. `repr` of each
# value makes a one-ulp difference visible.

import numpy as np

a = np.linspace(-30.0, 30.0, 4001)
print(len(a), repr(float(a[0])), repr(float(a[-1])))
print([repr(float(v)) for v in a[::97]])
print([repr(float(v)) for v in a[1990:2011]])
print(repr(float(a[201])), repr(float(a[3999])))
print([repr(float(v)) for v in np.linspace(0.0, 1.0, 7)])
print([repr(float(v)) for v in np.linspace(-1.0, 1.0, 10)])
print([repr(float(v)) for v in np.linspace(1e-3, 2.5, 13)])
print([repr(float(v)) for v in np.linspace(5.0, -5.0, 9)])
print([repr(float(v)) for v in np.linspace(0.1, 0.3, 3)])
print([repr(float(v)) for v in np.linspace(2.0, 2.0, 4)], len(np.linspace(0.0, 1.0, 1)))


def lin(start, stop, count):
    return np.linspace(start, stop, count)


print([repr(float(v)) for v in lin(-1.0, 1.0, 10)])

print([repr(float(v)) for v in np.arange(0.1, 2.0, 0.3)])
print([repr(float(v)) for v in np.arange(-1.0, 1.0, 0.7)])
print([repr(float(v)) for v in np.arange(0.0, 1.0, 0.1)])
print([repr(float(v)) for v in np.arange(1e-3, 0.05, 0.007)])
print([repr(float(v)) for v in np.arange(5.0, -5.0, -1.3)])
print([repr(float(v)) for v in np.arange(2.0, 2.1, 0.5)])
print(np.arange(0, 10, 3), np.arange(5), np.arange(-3, 3), np.arange(0.0, 0.0, 1.0))


def ar(start, stop, step):
    return np.arange(start, stop, step)


print([repr(float(v)) for v in ar(0.1, 2.0, 0.3)])
