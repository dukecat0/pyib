# `np.linspace` rounds `i * step` and `+ start` separately, as numpy does. The
# runtime's loop was contracted into a fused multiply-add wherever the target
# has FMA -- an executable built with -march=native -- so the midpoint of
# linspace(-30, 30, 4001) printed -1.1102230246251565e-15 instead of 0.0 there,
# while --jit agreed with numpy. Full-precision floats catch a single ulp.
import numpy as np

a = np.linspace(-30.0, 30.0, 4001)
print(float(a[2000]), float(a[1]), float(a[3999]))
print([float(a[i]) for i in range(0, 4001, 97)])
print([float(v) for v in np.linspace(0.0, 1.0, 11)])
print([float(v) for v in np.linspace(-1.7, 2.3, 9)])
print([float(v) for v in np.linspace(1e-310, 2e-310, 5)])
print([float(v) for v in np.linspace(0.0, 5e-324, 3)])
print(np.linspace(2.0, 3.0, 1), np.linspace(2.0, 3.0, 0))
