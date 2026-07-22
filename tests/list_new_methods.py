# insert
a = [1, 2, 3]
a.insert(0, 10)
print(a)
a.insert(2, 20)
print(a)
a.insert(len(a), 30)
print(a)

# pop(index)
b = [10, 20, 30, 40, 50]
p = b.pop(0)
print(p)
print(b)
p = b.pop(2)
print(p)
print(b)

# remove
c = [1, 2, 3, 2, 4]
c.remove(2)
print(c)
c.remove(4)
print(c)

# clear
d = [1, 2, 3]
d.clear()
print(d)
print(len(d))

# extend
e = [1, 2]
e.extend([3, 4, 5])
print(e)
e.extend([6])
print(e)
f = []
f.extend([10, 20])
print(f)
