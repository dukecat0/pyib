import numpy as np

for dtype in [np.bool_, np.int8, np.int64, np.float16, np.float64]:
    a = np.array([[1, 2, 3], [4, 5, 6]], dtype=dtype)
    b = np.array([[2, 1], [3, 2], [4, 3]], dtype=dtype)
    v = np.array([1, 2, 3], dtype=dtype)
    for result in [a @ b, a @ v, v @ b, v @ v, np.matmul(a, b), np.matmul(v, v)]:
        print(result, result.shape, result.dtype, result.strides)
    print(a.T @ a, a @ a.T)
    out = np.zeros((2, 2), dtype=dtype)
    print(np.matmul(a, b, out=out) is out, out)

print(np.matmul([[1, 2], [3, 4]], (2, 3)))
print([1, 2] @ np.array([[1, 2], [3, 4]]))
print(np.array([[1, 2], [3, 4]]) @ [1, 2])
x = np.arange(24).reshape(2, 3, 4)
y = np.arange(20).reshape(1, 4, 5)
print(x @ y, (x @ y).shape, (x @ y).strides)
print(x @ np.arange(4), np.arange(3) @ x)
print(np.ones((2, 1, 3, 4)) @ np.ones((1, 5, 4, 2)))
print(np.arange(24).reshape(6, 4)[::2] @ np.arange(8).reshape(4, 2))
print(np.zeros((2, 0), dtype=np.int8) @ np.zeros((0, 3), dtype=np.int8))
print(np.zeros((0, 2)) @ np.ones((2, 3)))
print(np.zeros(0) @ np.zeros(0))
print((np.ones((1,)*64) @ np.ones((1,)*64)).shape)

out = np.zeros((3, 2, 2))
print(np.matmul([[1, 2], [3, 4]], [[1, 0], [0, 1]], out=out) is out, out)
scalar_out = np.zeros((2, 3), dtype=np.int64)
print(np.matmul([1, 2], [3, 4], out=(scalar_out,)) is scalar_out, scalar_out)
print(np.matmul([1, 2], [3, 4], out=(None,)))
x = np.arange(4).reshape(2, 2)
print(np.matmul(x, x, out=x) is x, x)
x = np.arange(9).reshape(3, 3)
print(np.matmul(x, x.T, out=x.T) is x.T, x)
out = np.zeros((2, 4))[::2].T
print(np.matmul([[1], [2], [3], [4]], [2], out=out.reshape(4)) is out.reshape(4))
print(out)

small = np.array([100, 101, 102], dtype=np.int8)
wide_out = np.zeros((), dtype=np.int64)
print(np.matmul(small, small, out=wide_out) is wide_out, wide_out)
wide = np.array([4611686018427387904]) + 1
print(wide @ np.array([3]), wide @ wide)
for dtype in [np.bool_, np.int8, np.int64, np.float16, np.float64]:
    print(np.matmul([1.5, 2.5], [2.25, 3.25], dtype=dtype, casting='unsafe'))
print(np.matmul([1, 2], [3, 4], dtype='float16', out=np.zeros((), dtype=np.float64)))
result = np.array([[1, 0], [0, 1]])
for i in range(100):
    result = result @ np.array([[1, 0], [0, 1]])
print(result)

def product(a, b):
    return a @ b
print(product(np.array([1, 2]), np.array([3, 4])))

# Large float64 contractions reach the optional BLAS backend in AOT and JIT.
# Dyadic inputs make this independent of the backend's accumulation order.
a = np.arange(2048.0).reshape(2, 32, 32) / 8.0
b = np.ones((1, 32, 32)) / 4.0
result = a @ b
print(result.shape, result.strides, result.sum(), result[0][0][0])
print(np.matmul(a, b, out=a) is a, a.sum())
print((np.ones((33, 35)).T @ np.ones((33, 37))).sum())
print(np.ones(32768) @ np.ones(32768))
