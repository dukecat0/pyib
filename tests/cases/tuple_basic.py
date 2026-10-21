t = (1, 2, 3)
print(t)
print(t[0])
print(t[2])
print(len(t))

p = (t[0] + 10, t[1] * 2)
print(p)

a, b = p
print(a)
print(b)

a, b = b, a
print(a)
print(b)

single = (7,)
print(single)

empty = ()
print(empty)
print(len(empty))

total = 0
for x in (4, 5, 6):
    total += x
print(total)

lst = list(t)
print(lst)
tup = tuple([9, 8, 7])
print(tup)


def make_pair(x, y):
    return (x + 1, y + 1)


q = make_pair(10, 20)
print(q)
x, y = q
print(x + y)
