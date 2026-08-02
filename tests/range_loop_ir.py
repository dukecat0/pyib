# `range` loops, including the forms that would expose a lost start or step.
#
# The emitter carries a range's start and step in a compile-time side channel
# and lets the runtime value hold only the stop bound, so anything that drops
# that channel silently falls back to `range(0, stop, 1)`. `range(2, 10)` would
# then iterate from zero and nobody would be told. The IR names all three
# bounds; these are the cases that would catch it if it ever stopped doing so.


def count_to(n):
    total = 0
    for i in range(n):
        total = total + i
    return total


def from_start(a, b):
    total = 0
    for i in range(a, b):
        total = total + i
    return total


def stepped(a, b, c):
    out = ""
    for i in range(a, b, c):
        out = out + str(i)
    return out


def backwards(a, b):
    out = ""
    for i in range(a, b, -1):
        out = out + str(i)
    return out


def nested(n):
    seen = 0
    for i in range(n):
        for j in range(i):
            seen = seen + 1
    return seen


print(count_to(0))
print(count_to(1))
print(count_to(5))

print(from_start(0, 5))
print(from_start(2, 5))
print(from_start(5, 5))
print(from_start(5, 2))

print(stepped(0, 10, 3))
print(stepped(2, 10, 3))
print(stepped(1, 2, 5))

print(backwards(5, 0))
print(backwards(3, 3))

print(nested(0))
print(nested(4))

# The loop variable survives, and an empty range leaves it untouched.
def leaks(n):
    last = -1
    for last in range(n):
        pass
    return last


print(leaks(0))
print(leaks(3))

# A range built from an expression rather than a literal.
def computed(n):
    total = 0
    for i in range(n + 1, n * 2):
        total = total + i
    return total


print(computed(3))
print(computed(1))
