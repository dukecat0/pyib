import numpy as np

# Large payloads trigger ordinary collection even when descriptors are reused.
# Keep a slice and a view of a view alive through those collections.
base = np.ones(131072)
view = base[::2]
nested = view[1:]
base = None
view = None
for i in range(100):
    a = np.ones(131072) * 2.0
    b = a + 3.0
    if i % 17 == 0:
        retained = b[::2]
    print(i, b[0], nested[0], retained[0])
print(nested.sum(), retained.sum())
