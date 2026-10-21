"""Native dtype instances and callable scalar class values."""
import numpy as np
from numpy import float16 as Half

for kind in [np.float16, np.float64, np.int8, np.int64, np.bool_]:
    dtype = np.dtype(kind)
    print(kind, kind.__name__, kind.__module__, dtype, repr(dtype))
    print(dtype.name, dtype.kind, dtype.char, dtype.num, dtype.str)
    print(dtype.itemsize, dtype.alignment, dtype.byteorder, dtype.isnative, dtype.hasobject)
    print(dtype.type is kind, dtype == kind, dtype == dtype.name, kind == dtype.name)
    scalar = kind(1)
    print(scalar, repr(scalar), scalar.dtype, scalar.dtype == dtype, scalar.shape)
    print(np.array([1, 2, 3], dtype=kind), np.zeros(3, dtype=dtype), np.ones((), dtype=kind))
    print(np.array([1, 2]).astype(kind))
    print(kind(), dtype.type(2))

print(Half('0.5'), np.int8('3'), np.bool_(''), np.bool_('hello'))
print(np.dtype('f2') == np.dtype(Half), np.dtype(None), np.dtype('<f8'))
print(np.half is np.float16, np.byte is np.int8, np.int_ is np.int64, np.bool is np.bool_)
print(np.float16([1, 2]), np.int8(np.int64(128)))
x = Half(0.5)
print(Half(x) is x, x + 1.0, x.item())

def convert(kind, value):
    return kind(value)

print(convert(Half, 0.5), convert(np.int8, -3))

print(np.array([Half(0.5), Half(1)]).dtype)
print(np.array([[np.int8(1)], [np.int8(2)]]))
print(np.array([Half(1), 2]).dtype)
print(repr(Half(3).astype(np.int8)), repr(np.int64(3).astype(Half)))
wide = np.array([4611686018427387904]) + 1
print(np.array([wide[0]]))

def dtype_name(dtype):
    name = ''
    for i in range(200):
        name = dtype.name
    return name
print(dtype_name(np.dtype(np.float16)))
