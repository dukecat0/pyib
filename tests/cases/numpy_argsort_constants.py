# np.argsort (stable), np.nan/inf/pi/e, and a NumPy integer scalar as an index.
import numpy as np
a = np.array([3.0, 1.0, np.nan, 2.0, 1.0])
print(np.argsort(a), np.argsort(a, kind="stable"))
m = np.array([[3, 1, 2], [9, 7, 8]])
print(np.argsort(m), np.argsort(m, axis=0), np.argsort(m, axis=None))
print(np.nan, np.inf, -np.inf, np.pi, np.e, np.isnan(np.nan), np.isinf(np.inf))
x = np.array([0.5, np.nan])
print(np.where(np.isnan(x), 0.0, x))
logits = np.array([0.1, 2.0, -1.0, 3.0])
top = np.argsort(logits)[-2:]
print(top, logits[top[-1]])
masked = np.where(logits < 1.0, -np.inf, logits)
print(masked)
