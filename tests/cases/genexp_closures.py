# Generator expressions that close over their scope (`self`, parameters,
# cells) in the bytecode frontend, where the cells ride a `.closure` parameter.
class M:
    def __init__(self):
        self.xs = [1, 2, 3]
        self.k = 2
    def total(self):
        return sum(x * 2 for x in self.xs if x > self.xs[0])
    def scaled(self, ys):
        return list(y * self.k for y in ys)
    def nested(self):
        return sum(sum(x * y for y in self.xs) for x in self.xs)
def g(xs, lo):
    best = max(x for x in xs if x > lo)
    return best, any(x == lo for x in xs), tuple(x - lo for x in xs)
def counter():
    n = 0
    def bump():
        nonlocal n
        n += 1
        return n
    return sum(bump() * k for k in range(3)), n
m = M()
print(m.total(), m.scaled([1, 2]), m.nested())
print(g([1, 5, 3], 2))
print(counter())
