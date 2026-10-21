"""Scalar/0-D ufuncs, masked output, promotion and overlapping views."""
import numpy as np

# Scalars retain their NumPy dtype and shape, and can return a Python scalar.
for value in [1, 1.0, True]:
    result = np.sin(value)
    print(result, repr(result), result.dtype, result.shape, result.ndim, result.size)
    print(result.item(), bool(result))
    print(np.square(value), np.square(value).dtype)
    print(np.isfinite(value), np.isnan(value), np.isinf(value))

zero = np.array(-1.25)
print(zero, repr(zero), zero.shape, zero.ndim, zero.size)
print(zero.item(), zero.T, zero.copy(), np.array(np.sin(1.0)))
print(np.sin(zero), np.sin(zero).shape)
print(np.ones(()), np.zeros(()).shape, np.ones((1, 1)))
print(np.array([2.5]).reshape(()), zero.reshape(1))

# Real buffers for the two promotions previously refused.
booleans = np.array([True, False, True])
print(np.sin(booleans), np.cos(booleans), np.tan(booleans), np.sqrt(booleans), np.exp(booleans))
print(np.sin(booleans).dtype, np.square(booleans), np.square(booleans).dtype)
half = np.array([0.0, 0.125, 0.5, 1.0, -2.5], dtype='float16')
small = np.array([-128, -5, 0, 5, 127], dtype='int8')
print(half, half.dtype, np.sin(half), np.square(half), np.floor(half))
print(small, np.negative(small), np.absolute(small), np.square(small))
print(np.square(small).dtype, np.sin(small).dtype)
print(half.astype('float64'), small.astype('int64'))
print(np.square(booleans) + np.square(booleans))
print(np.sin(booleans) + np.cos(booleans))

# Out returns the identical ndarray and leaves false-mask cells untouched.
x = np.array([0.25, 0.5, 1.0, 2.0])
out = np.ones(4)
returned = np.sin(x, out=out, where=[True, False, True, False])
print(returned is out, out)
print(np.cos(x, out), np.square(x, out=(out,)))
print(np.sin(x, out=None), np.sin(x, out=(None,)))
print(np.square([1, 2, 3, 4], out=out), out.dtype)
print(np.isfinite(x, out=out, where=False), out)
print(np.sin(1.0, out=np.zeros(3)))
scalar_out = np.zeros(())
print(np.sin(1.0, out=scalar_out) is scalar_out, scalar_out, repr(scalar_out))

# Masked-off domain errors do not execute. Mask broadcasting adds axes.
print(np.log([0.0, 1.0, 0.0, 2.0], out=out, where=[False, True, False, True]))
mask = np.array([True, False, True]).reshape(3, 1)
grid_out = np.zeros((3, 4))
print(np.sin(x, out=grid_out, where=mask), grid_out.shape)
print(np.cos(1.0, out=grid_out, where=mask))
print(np.sin(x, out=None, where=True), np.sin(x, out=None, where=1))

# Different views of the same owner must read all original input/mask cells.
base = np.arange(1.0, 7.0)
source = base[:5]
destination = base[1:]
print(np.square(source, out=destination) is destination, base)
base = np.arange(1.0, 7.0)
print(np.square(base[1:], out=base[:5]), base)
base = np.arange(1.0, 7.0)
print(np.negative(base[::2], out=base[1::2]), base)
grid = np.arange(1.0, 10.0).reshape(3, 3)
print(np.square(grid, out=grid.T), grid)
mask_base = np.array([True, False, True, False, True, False])
print(np.isfinite([1.0, 2.0, 3.0, 4.0, 5.0], out=mask_base[1:], where=mask_base[:5]), mask_base)

# Repeated out calls must preserve borrowed storage and reclaim temporaries.
output = np.zeros(3)
for i in range(100):
    np.sin(output + 0.1, out=output, where=[True, False, True])
print(output)

# Scalar extraction/indexing and weak Python scalar promotion.
print(float(np.sin(1.0)), int(np.square(2)), int(np.array(2.75)))
def numeric(value):
    return float(value), int(value)
print(numeric(np.array(2.75)), numeric(np.square(3)))
print(zero[()], repr(zero[()]), zero[()].dtype)
zero[()] = 3.5
print(zero, repr(zero), zero.shape)
print(np.sin(1.0) + 1.0, repr(np.sin(1.0) + 1.0))
print(half + 1.0, half + 1, 1.0 + half, np.square(booleans) + 1)
print(np.array([1000., 65504., 0.015625], dtype='float16'))
print(np.array(65504., dtype='float16'), repr(np.array(65504., dtype='float16')))
# Newly allocated masked-off cells are unspecified; only observe selected cells.
masked = np.sin([1.0, 2.0], out=None, where=[True, False])
print(masked[0], masked.shape)
print(np.sin(1.0, out=None, where=mask).shape)

print(np.sin([True]).item(), np.square([True]).item())
print(np.array([0.5, -0.25, 0.125], dtype='float16').sum())
print(np.array([0.5, -0.25, 0.125], dtype='float16').mean())
