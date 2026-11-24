# Slicing a value the compiler cannot type: a heterogeneous list holds a list,
# a tuple and a string, so the loop variable's type is only known at run time.
# The string used to go through the list machinery and come back as whatever
# list row its id happened to name.
xs = [1, 2, 3, 4]
t = (5, 6, 7)
s = "hello"
items = [xs, t, s]
for item in items:
    print(item[1:3])

for item in items:
    print(item[:])
    print(item[1:])
    print(item[:-1])
    print(item[::2])
    print(item[::-1])
    print(item[-2:])
    print(item[5:])


def middle(seq):
    return seq[1:-1]


for item in [s, "héllo wörld", "", "ab", xs, t]:
    print(middle(item))

# Characters, not bytes, and a result that is a real string.
mixed = ["naïve café", [10, 20, 30]]
for item in mixed:
    part = item[2:6]
    print(part, len(part))

words = []
for item in ["alpha", "beta", ("x", "y", "z")]:
    words.append(item[0:2])
print(words)

# The sliced strings are fresh values; make a few so a collection runs.
total = 0
for i in range(2000):
    for item in [s, xs, "abcdefgh" + str(i)]:
        total += len(item[1:5])
print(total)
