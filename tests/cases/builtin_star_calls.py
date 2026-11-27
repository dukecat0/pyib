"""print(*xs, sep=..., end=...) and zip(*rows): star calls to builtins with
a sequence known only at run time."""
rows = [[1, 2, 3], [4, 5, 6]]
print(*rows)
print(*rows[0], sep=", ")
print(*[], end="|\n")
print(*(x * x for x in range(4)), sep="-", end="!\n")
cols = list(zip(*rows))
print(cols)
names, ages = zip(*[("a", 1), ("b", 2)])
print(names, ages)
for a, b in zip(*[[1, 2], ["x", "y", "z"]]):
    print(a, b)
print(list(zip(*[])))


def transpose(m):
    return [list(c) for c in zip(*m)]


print(transpose([[1, 2], [3, 4], [5, 6]]))


def show(*parts):
    print(*parts, sep="/")


show("a", 1, None)
