class Pair(tuple):
    pass

p = Pair([1, 2])
print(p[0], p[1], len(p))
a, b = p
print(a + b)
print(list(p))
e = Pair()
print(len(e))
