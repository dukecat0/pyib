import numpy as np
x = np.arange(24.0).reshape(2, 3, 4)
print(x, x.shape, x.ndim, x.size)
print(x.T, x.T.shape)
print(x[1], x[1, 2], x[1, 2, 3], x[1, 2, 3].dtype)
x[1, 2, 3] = 99.0
print(x)
print(np.sin(x), np.square(x), np.isfinite(x))
print(np.ones((2, 1, 4)) + np.arange(3).reshape(1, 3, 1))
print(np.zeros((2, 0, 4)).shape, np.zeros((2, 0, 4)))
print(x.reshape(-1, 4), x.T.reshape(4, 6))
print(np.ones((1,)*8).shape, np.ones((1,)*8))

print(x.strides, x.T.strides, x.itemsize)
print(np.array([[[1, 2], [3, 4]], [[5, 6], [7, 8]]]))
print(np.array([[], []]).shape)
y = np.arange(24).reshape(2, 3, 4)
y[0, 1, 2] = np.int64(42)
y[1][0][1] = np.int8(17)
print(y, y[0, 1, 2].dtype, y[1][0][1].dtype)
print(any([np.bool_(False), np.bool_(True)]), all([np.bool_(False)]))
print(np.ones((1,)*64).shape)
print(np.zeros((2, 0, 4)).strides)
wide = np.array([4611686018427387904]) + 1
print(wide[0], np.equal(wide, wide - 1), wide > wide - 1)
a = np.zeros((1, 1, 1), dtype=np.int64)
a[0, 0, 0] = wide[0]
print(a)
wide = np.array([4611686018427387904]).reshape(1, 1, 1) + 1
print(wide + np.ones((2, 3, 4), dtype=np.int64))
base = np.arange(48)
view = base[::2].reshape(2, 3, 4)
print(view.strides)
view[1, 2, 3] = 77
print(base[-2], view[1, 2, 3])
copy = view.T.reshape(4, 6)
copy[0, 0] = 99
print(view[0, 0, 0], copy[0, 0])
print(np.arange(0).reshape(2, 0, 4).strides)
print(np.zeros((2, 0, 4)).reshape(2, 0, 4).strides)
print(np.zeros((2, 0, 4)).reshape(0, 8).strides)

def alternate(array):
    for i in range(200):
        array = -array
    return array
print(alternate(np.arange(24).reshape(2, 3, 4)))
print(-np.int8(3), -np.float16(0.5))

def indexed(array):
    item = array[0]
    for i in range(200):
        item = array[0]
    return item
print(indexed(np.array([42])).dtype, indexed(np.array([42])))
