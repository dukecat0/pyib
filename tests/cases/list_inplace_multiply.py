"""`xs *= n` on lists (in place, aliases see it, n <= 0 empties) and on a
list subclass, which keeps its class."""
class P(list):
    pass


p = P([1, 2])
q = p
p *= 2
print(p, q is p, type(p).__name__)
p *= 0
print(p, type(p).__name__)
xs = [3]
xs *= 3
print(xs)
grid = [[0] * 2]
grid *= 2
print(grid, len(grid))


def widen(row, n):
    row *= n
    return row


print(widen(["a"], 3), widen([1, 2], -1))
