import _weakref


class Box:
    def __init__(self, v):
        self.v = v


fired = []


def on_dead(r):
    fired.append(r() is None)


b = Box(10)
r1 = _weakref.ref(b)
r2 = _weakref.ref(b)
print(_weakref.getweakrefcount(b))
print(len(_weakref.getweakrefs(b)))
print(_weakref.getweakrefs(b)[0] is r1)

def make_with_cb():
    temp = Box(77)
    return _weakref.ref(temp, on_dead)


dc = make_with_cb()
for _ in range(5000):
    _ = Box(1)
print(dc() is None)
print(fired)
print(dc.__callback__ is on_dead)
