import _weakref

class Box:
    def __init__(self, v):
        self.v = v

b = Box(42)
w = _weakref.ref(b)
print(w() is b)
print(w().v)
print(w == _weakref.ref(b))

def make_dead():
    temp = Box(99)
    return _weakref.ref(temp)

dead = make_dead()
# Allocate enough objects so GC runs under both normal and stress mode
for _ in range(5000):
    _ = Box(1)
print(dead() is None)
