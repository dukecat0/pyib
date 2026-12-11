# An instance method called through a class, `Base.method(self, ...)`: the
# spelling of a base call before `super()`, and common in older code and in
# torch-style `nn.Module.__init__(self)`.


class Module:
    def __init__(self, name):
        self.name = name
        self.children = []

    def add(self, child, *, front=False):
        if front:
            self.children.insert(0, child)
        else:
            self.children.append(child)
        return len(self.children)

    def describe(self, indent=0):
        return " " * indent + self.name

    def __repr__(self):
        return "Module(" + self.name + ")"


class Linear(Module):
    def __init__(self, name, width):
        Module.__init__(self, name)
        self.width = width

    def describe(self, indent=0):
        return Module.describe(self, indent) + "[" + str(self.width) + "]"


class Scaled(Linear):
    def __init__(self, name, width, scale):
        Linear.__init__(self, name, width=width)
        self.scale = scale

    def describe(self, indent=0):
        # Through the grandparent, and through a class that only inherits it.
        return Linear.describe(self, indent=indent) + "*" + str(self.scale)

    def __repr__(self):
        return "Scaled<" + Module.__repr__(self) + ">"


root = Module("root")
layer = Linear("fc", 4)
scaled = Scaled("head", 2, 3)
print(Module.add(root, layer), Module.add(root, scaled, front=True))
print([child.name for child in root.children])
print(layer.describe(), scaled.describe(2))
print(repr(scaled), Module.__repr__(layer))
# `Scaled.add` is inherited from Module.
print(Scaled.add(scaled, Module("leaf")), scaled.children[0].name)
# Any receiver binds, as CPython's plain function does.
print(Linear.describe(scaled), Module.describe(scaled, 1))


class Vector:
    def __init__(self, x, y):
        self.x = x
        self.y = y

    def __add__(self, other):
        return Vector(self.x + other.x, self.y + other.y)

    def __eq__(self, other):
        return self.x == other.x and self.y == other.y

    def norm2(self):
        return self.x * self.x + self.y * self.y


class Point(Vector):
    def __add__(self, other):
        moved = Vector.__add__(self, other)
        return Point(moved.x, moved.y)


def total(points):
    acc = Point(0, 0)
    for p in points:
        acc = Point.__add__(acc, p)
    return Vector.norm2(acc)


print(Vector.__eq__(Point(1, 2), Vector(1, 2)), total([Point(i, 1) for i in range(4)]))
checksum = 0
for i in range(200):
    item = Scaled("s" + str(i % 3), i, 2)
    checksum += len(Linear.describe(item)) + Vector.norm2(Point(i % 5, 1))
print(checksum)
