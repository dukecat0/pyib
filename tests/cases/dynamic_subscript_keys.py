"""Slice objects and keys built at run time: `t[1:, 0]` on an instance hands
`__getitem__` the tuple and slice objects CPython builds, and a key that
arrives in a variable -- `self.data[key]` -- indexes a list, a string or an
ndarray the way the same index written in place does."""

import numpy as np

class T:
    def __init__(self, data):
        self.data = data
    def __getitem__(self, key):
        return T(self.data[key])
    def show(self):
        print(self.data)

class L:
    def __init__(self, items):
        self.items = items
    def __getitem__(self, key):
        print("key", key)
        return self.items[key]

class S:
    def __init__(self, text):
        self.text = text
    def __getitem__(self, key):
        return self.text[key]

def wrappers():
    a = T(np.arange(12.0).reshape(3, 4))
    a[1].show()
    a[1, 2].show()
    a[:, 0].show()
    a[0:2].show()
    a[::2].show()
    a[1:, 1:3].show()
    a[0, ::2].show()
    a[None, 0].show()
    l = L([10, 20, 30, 40, 50])
    print(l[1:3])
    print(l[::-1])
    print(l[2])
    print(l[:])
    s = S("hello world")
    print(s[0:5], s[6:], s[::-1], s[4])

class K:
    def __getitem__(self, key):
        return key

class Plain:
    pass

class W:
    def __init__(self, inner):
        self.inner = inner
    def __getitem__(self, key):
        return self.inner[key]

def pick(arr, key):
    return arr[key]

def keys():
    k = K()
    print(k[1:2])
    print(k[::3])
    print(k[1, 2:])
    print(k[:, None])
    key = k[0:2, 1]
    print(key)
    a = np.arange(12).reshape(3, 4)
    print(pick(a, key))
    print(pick(a, k[1:]))
    print(pick(a, (1, 2)))
    print(pick([1, 2, 3, 4], k[1:3]))
    print(pick("abcdef", k[::2]))
    w = W(W(a))
    print(w[1:, 2])
    p = Plain()
    try:
        p[1:2]
    except TypeError:
        print("TypeError slice")
    try:
        p[1, 2:]
    except TypeError:
        print("TypeError tuple")
    total = 0
    for i in range(200):
        s = k[i:i + 1]
        total += pick(np.arange(300), s)[0]
    print(total)

wrappers()
keys()
