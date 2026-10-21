class Point:
    def __init__(self, x, y):
        self.x = x
        self.y = y

    def shifted(self, dx):
        return Point(self.x + dx, self.y - dx)

    def weight(self):
        return self.x * 3 + self.y


def main():
    # Attribute reads and method calls in a loop. Codon lays an instance out as
    # an LLVM struct and reaches a field with one offset; pyib reaches one
    # through a class id and an attrs dict, so this measures the object model
    # rather than the arithmetic.
    p = Point(1, 2)
    total = 0
    for i in range(400000):
        p = p.shifted(i % 7 - 3)
        total = total + p.weight()
    print(p.x, p.y, total)


main()
