"""Same float64 matrix products through NumPy, native AOT and archive/bitcode JIT."""
import numpy as np

a = np.arange(65536.0).reshape(256, 256)
b = np.ones((256, 256))
for i in range(8):
    result = a @ b
print(int(result.sum()))
