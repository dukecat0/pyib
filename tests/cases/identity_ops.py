x = None
y = 0
print(x is None)
print(x is not None)
print(y is None)
print(y is not None)

# `is None` branches on the tag, so the number 0 must not be mistaken for None.
if x is None:
    print("x is none")
else:
    print("x is not none")

if y is None:
    print("y is none")
else:
    print("y is not none")

# Booleans.
t = True
f = False
print(t is True)
print(t is False)
print(f is False)
print(t is not False)

# Identity is not equality: a runtime-built string is a different object than
# the equal constant, exactly as in CPython (which only interns literals).
a = "abc"
b = "ab" + "c"
print(a == b)
print(a is b)
print(a is a)

# Guarding a possibly-None result.
def lookup(key):
    if key == "a":
        return "alpha"
    return None


found = lookup("a")
missing = lookup("z")
print(found is None)
print(missing is None)
print(found is not None)

if missing is None:
    print("missing")
else:
    print("present")

# `is not None` as a loop guard.
count = 0
for i in range(4):
    value = lookup("a") if i % 2 == 0 else None
    if value is not None:
        count = count + 1
print(count)

# `is` on containers is identity, which is *not* what `==` tests: two distinct
# lists with equal elements are equal but not identical. (See
# tests/cases/container_equality.py for the equality side.)
p = [1, 2]
q = [1, 2]
r = p
print(p == q)
print(p is q)
print(p is r)
