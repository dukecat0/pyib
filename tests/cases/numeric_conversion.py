# `int(s)` and `float(s)` parse the string's bytes. They used to truncate the
# payload as a float, and a string's payload is its table id, so `int("42")`
# gave back whichever id that literal happened to occupy.
#
# Whole floats are printed through comparisons rather than directly: pyib has
# one number type, so `print(float("42"))` gives `42` where CPython gives
# `42.0`. That is the separate float-repr limitation, not this one.

# int() of a string
print(int("3"))
print(int("42"))
print(int("-7"))
print(int("+5"))
print(int("0"))
print(int("007"))
print(int("  42  "))
print(int("\t8\n"))
print(int("1000000"))

# float() of a string
print(float("3.5"))
print(float("-0.25"))
print(float("  2.5  "))
print(float("1e3") == 1000)
print(float("42") == 42)
print(float("-1.5e-2") == -0.015)
print(float(".5"))

# Numbers convert as they always did.
print(int(7.9))
print(int(-7.9))
print(int(3))
print(int(True))
print(int(False))
print(float(2.5))
print(float(3) == 3)

# A receiver whose type is only known at runtime.
def to_i(v):
    return int(v)


def to_f(v):
    return float(v)


print(to_i("15"))
print(to_i(15.7))
print(to_i(-2))
print(to_f("1.5"))
print(to_f(2) == 2)

# Out of a container.
box = ["21", 4.7]
print(int(box[0]))
print(int(box[1]))

# Composed with the rest.
print(int("20") + int("22"))
print(float("1.25") * 2)
print(int(str(99)))
print(int("12") == 12)
print(int("-3") < 0)

digits = "5"
print(int(digits) * int(digits))

total = 0
for part in "1,2,3".split(","):
    total = total + int(part)
print(total)

# Malformed input raises ValueError with CPython's wording.
try:
    print(int("3a"))
except ValueError as e:
    print(e)

try:
    print(int(""))
except ValueError as e:
    print(e)

try:
    print(int("3.5"))
except ValueError as e:
    print(e)

try:
    print(int("   "))
except ValueError as e:
    print(e)

try:
    print(int("abc"))
except ValueError as e:
    print(e)

try:
    print(float("abc"))
except ValueError as e:
    print(e)

try:
    print(float(""))
except ValueError as e:
    print(e)

try:
    print(float("1.2.3"))
except ValueError as e:
    print(e)

# ...including through a parameter.
try:
    print(to_i("nope"))
except ValueError as e:
    print(e)

try:
    print(to_f("nope"))
except ValueError as e:
    print(e)

# A caught failure does not stop the rest.
print(int("100"))

# An int plus a float is a float.
whole = 10
half = 3.5
print(whole + half)
