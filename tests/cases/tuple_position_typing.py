"""Element shapes that travel through tuples, enumerate and zip, float
arithmetic on mixed int/float operands, and element types that have to be
given up at a join: each case is one the tag lattice now types more
precisely, run where a wrong guess would show."""


def eval_a(i, j):
    return 1.0 / ((i + j) * (i + j + 1) // 2 + i + 1)


def times_row(args):
    i, u = args
    total = 0.0
    for j, u_j in enumerate(u):
        total += eval_a(i, j) * u_j
    return total


def times(u):
    return [times_row((i, u)) for i in range(len(u))]


u = [1.0] * 4
for _ in range(3):
    v = times(u)
    u = times(v)
print([round(x, 9) for x in u])


def pairs(xs, ys):
    out = []
    for x, y in zip(xs, ys):
        out.append(x * 2 + y)
    return out


print(pairs([1, 2, 3], [0.5, 1.5, 2.5]))
print(pairs(["a", "b"], ["x", "y"]))


def mixed(n):
    a = 3
    b = a * 0.5
    c = n / 2
    return b + c, a - b, (a + 1) / (n + 1)


print(mixed(4), mixed(5))


def first(seq):
    return seq[0]


def picks(rows):
    total = 0
    for row in rows:
        total += first(row)
    return total


print(picks([[1, 2], [3, 4]]), picks([[1.5], [2.5]]))


def labelled(names):
    out = []
    for i, name in enumerate(names):
        out.append((i, name.upper(), [i] * 2))
    return out


for index, upper, rep in labelled(["x", "y"]):
    print(index + 1, upper.lower(), rep[0] + rep[1])


class Box:
    def __init__(self, value):
        self.value = value


def fill(n):
    slots = [None] * n
    for i in range(n):
        slots[i] = Box(i * i)
    return slots


print([b.value for b in fill(4)])


def swap_in(n):
    held = [0] * n
    for i in range(n):
        if i % 2:
            held[i] = str(i)
    return held


print(swap_in(4))


def rows_of(n):
    grid = [[0.0] * 2 for _ in range(n)]
    for i, row in enumerate(grid):
        row[0] = i / 2
        row[1] = row[0] * 3
    return grid


print(rows_of(3))
