class Accumulator:
    def __init__(self, base):
        self.base = base

    def add(self, x):
        self.base = self.base + x
        return self.base

    def scale_add(self, factor, x):
        return self.base * factor + x

acc = Accumulator(10)
f = acc.add
print(f(5))
print(f(3))
print(acc.base)

g = acc.scale_add
print(g(2, 1))

def apply(fn, val):
    return fn(val)

print(apply(acc.add, 2))
print(list(map(acc.add, [1, 2, 3])))
