# Each slice, copy, and literal below burns a fresh runtime id; this test
# pushes well past the old 256-entry table limit for both lists and dicts.
a = [1, 2, 3, 4]
total = 0
for i in range(1000):
    b = a[1:]
    b.append(i)
    total += b[0] + len(b)
print(total)

last = []
for i in range(300):
    last = [i, i + 1]
print(last)

copies = 0
for i in range(500):
    c = list(a)
    copies += c[3]
print(copies)

d_sum = 0
for i in range(600):
    d = {"x": i, "y": i * 2}
    d_sum += d["x"] + d["y"]
print(d_sum)
