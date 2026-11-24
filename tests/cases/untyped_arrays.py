# Values the compiler cannot type, which are arrays at run time: elements of a
# list returned through one of two helpers, and values of a dict passed in as a
# parameter. Operators, `@`, and the array attributes must dispatch on the
# runtime tag -- the same containers also hold plain numbers and an instance
# with a `shape` attribute, which must keep taking their own paths.
import numpy as np


class Box:
    def __init__(self, shape):
        self.shape = shape


def first():
    out = []
    out.append(np.arange(6.0).reshape(2, 3))
    out.append(np.array([1.5, -2.0, 0.25]))
    out.append(2.5)
    out.append(Box("box-shape"))
    out.append({1, 2, 3})
    return out


def second():
    out = []
    out.append(np.ones((2, 3)))
    out.append(np.array([3.0, 4.0, 5.0]))
    out.append(7)
    out.append(Box("other"))
    out.append({4, 5})
    return out


def pick(flag):
    if flag:
        return first()
    return second()


def use_dict(weights):
    m = weights["m"]
    v = weights["v"]
    print(m * 2.0)
    print(1.0 - v)
    print(m + v)
    print(m @ v)
    print(m.T)
    print(m.shape, v.shape, m.ndim, v.size, m.dtype)
    print(np.sum(m.T @ m))
    # Slicing branches on the runtime tag as well: an array slice is a view,
    # not a list row; and a slice with another axis needs no type at all.
    print(m[0:1], v[1:], v[::2], m[1:][0])
    print(m[:, 1:], m[1, :2], m[:, ::2].shape)


for flag in (True, False):
    values = pick(flag)
    m = values[0]
    v = values[1]
    s = values[2]
    box = values[3]
    print(m + v)
    print(v * s)
    print(s * 2)
    print(s + s)
    print(m.T.shape, v.shape)
    print(box.shape)
    print((m @ v) - 1.0)
    # Array methods dispatch on the runtime tag too; `copy` is also a set
    # method, so the set in the same container must still copy as a set.
    items = values[4]
    print(m.copy(), v.copy())
    print(items.copy())
    print(m.reshape(-1), m.sum(), v.max(), m.T.astype(np.float16))
    use_dict({"m": m, "v": v})
