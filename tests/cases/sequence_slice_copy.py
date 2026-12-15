"""Step-1 slices copy their range in one go; strided and reversed slices
walk it. Both must agree with CPython on bounds clamping, negative indices,
empty and inverted ranges, and the result's type for lists, tuples and
bytes. A slice is a new sequence: changing it never shows in the source."""

xs = list(range(10))
for a, b in [(0, 10), (3, 7), (-3, None), (None, -3), (5, 2), (8, 100),
             (-100, 3), (10, 10), (None, None), (4, 5), (-1, None)]:
    print(a, b, xs[a:b], tuple(xs)[a:b], bytes(xs)[a:b])

for a, b, step in [(None, None, 2), (None, None, -1), (8, 2, -2), (1, 9, 3),
                   (-1, -8, -3), (2, 2, 1), (0, 10, 1)]:
    print(a, b, step, xs[a:b:step], tuple(xs)[a:b:step])

# A copy, not a view.
part = xs[2:5]
part[0] = 99
part.append(7)
print(xs[:6], part)

# Mixed element kinds keep their tags through the copy.
mixed = [1, "two", 3.0, None, [4], (5,), True]
print(mixed[1:6], mixed[-3:], type(tuple(mixed)[1:3]).__name__)

# Repeated sliding windows, the shape a bounded history takes.
window = []
for i in range(2000):
    window.append(i * i)
    if len(window) > 64:
        window = window[1:]
print(len(window), window[0], window[-1], sum(window[10:20]))

# Slicing an empty sequence, and slicing into an empty result then growing it.
empty = []
print(empty[0:5], empty[-1:], ()[1:2])
grown = xs[7:3]
grown.extend([1, 2])
print(grown)

# Bounds that are None at run time mean "omitted", for reads and for stores.
def cut(seq, a, b):
    return seq[a:b]


print(cut(xs, None, 3), cut(xs, -2, None), cut((1, 2, 3), None, None))
store = list(range(6))
lo, hi = 4, None
store[lo:hi] = ["x"]
print(store)
store[None:2] = []
print(store)
