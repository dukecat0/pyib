# Inline `//` and `%` on two small ints run in i64 without the BigInt helper.
# This pins where that arm must agree with Python and where it must hand off:
# every sign combination, bool operands, the 2**53-1 edge on either side,
# BigInt operands, float operands, augmented forms, and ZeroDivisionError.

def show(a, b):
    print(a, b, a // b, a % b)

values = [-7, -6, -1, 0, 1, 6, 7]
divisors = [-3, -2, -1, 1, 2, 3, 7]
for a in values:
    for b in divisors:
        show(a, b)

# Booleans are ints; the result prints as an int, not a bool.
print(True // 1, True % 2, False // 3, 7 // True, 7 % True)

# The canonical small-integer edge and one past it, which is a BigInt.
edge = 9007199254740991
show(edge, 2)
show(-edge, 2)
show(edge, -edge)
show(edge, edge - 1)
show(edge + 1, 3)
show(-(edge + 1), 3)
show(7, edge + 1)
show(-7, edge + 1)
show(edge * edge, 1000003)
show(-(edge * edge), -1000003)

# A float on either side keeps float floor semantics.
show(7.5, 2)
show(-7.5, 2)
show(7, -2.5)

# Augmented assignment takes the same path.
x = 100
x //= 7
y = -100
y %= 7
print(x, y)

# A loop the specializer cannot make native: a value read back from a dict.
counts = {}
seed = 1
total = 0
for _ in range(2000):
    seed = (seed * 1103 + 12345) % 32768
    key = seed % 251
    counts[key] = counts.get(key, 0) + 1
    total = total + (seed // 7) % 13 - key % -5
print(len(counts), total, seed)

# A zero divisor still raises, on both arms.
for a, b in [(5, 0), (-5, 0), (edge + 1, 0), (5, False)]:
    try:
        print(a // b)
    except ZeroDivisionError as error:
        print("ZeroDivisionError", error)
    try:
        print(a % b)
    except ZeroDivisionError as error:
        print("ZeroDivisionError", error)
