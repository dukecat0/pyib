a = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9]

# full slice
b = a[:]
print(len(b))
for x in b:
    print(x)

# start only
b = a[3:]
print(len(b))
for x in b:
    print(x)

# stop only
b = a[:6]
print(len(b))
for x in b:
    print(x)

# both bounds
b = a[2:7]
print(len(b))
for x in b:
    print(x)

# positive step
b = a[1:9:2]
print(len(b))
for x in b:
    print(x)

# step > 1 with default bounds
b = a[::3]
print(len(b))
for x in b:
    print(x)

# negative step reverse
b = a[::-1]
print(len(b))
for x in b:
    print(x)

# negative step with bounds
b = a[7:2:-1]
print(len(b))
for x in b:
    print(x)

# negative step with start only
b = a[6::-1]
print(len(b))
for x in b:
    print(x)

# negative step with stop only
b = a[:4:-1]
print(len(b))
for x in b:
    print(x)

# negative indices
b = a[-5:-1]
print(len(b))
for x in b:
    print(x)

# negative start, no stop
b = a[-3:]
print(len(b))
for x in b:
    print(x)

# no start, negative stop
b = a[:-4]
print(len(b))
for x in b:
    print(x)

# negative step with negative indices
b = a[-2:-7:-1]
print(len(b))
for x in b:
    print(x)

# single element slice
b = a[4:5]
print(len(b))
for x in b:
    print(x)

# empty slice
b = a[5:2]
print(len(b))

# empty slice (out of range)
b = a[20:30]
print(len(b))

# step one past end
b = a[5:20]
print(len(b))
for x in b:
    print(x)

# slice assignment, equal length
a[1:3] = [9, 9]
for x in a:
    print(x)

# slice assignment, longer replacement: the tail shifts right
a[2:4] = [7, 8, 9, 10]
for x in a:
    print(x)

# slice assignment, shorter replacement: the tail shifts left
a[0:3] = [1]
for x in a:
    print(x)

# slice assignment, empty replacement: a delete
a[1:3] = []
for x in a:
    print(x)

# slice assignment at the ends
a[0:0] = [0]
a[len(a):len(a)] = [99]
for x in a:
    print(x)

# slice assignment with negative bounds and clamped ones
a = [1, 2, 3, 4, 5]
a[-2:] = [8, 8, 8]
a[-99:99] = [0]
for x in a:
    print(x)

# slice assignment from a tuple
a = [1, 2, 3, 4]
a[1:3] = (7, 7)
for x in a:
    print(x)

# slice assignment from the list itself
a = [1, 2, 3]
a[1:2] = a
for x in a:
    print(x)

# slice assignment in a function
def splice(xs, i, v):
    xs[i:i+1] = v
    return xs

print(splice([1, 2, 3], 1, [4, 5]))
