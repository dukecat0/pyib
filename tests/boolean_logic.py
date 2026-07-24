def side(n):
    print(n)
    return n


# `and` / `or` return an operand, not a coerced bool.
print(3 and 5)
print(0 and 5)
print(3 or 5)
print(0 or 5)

# Booleans through the same operators.
print(True and False)
print(True or False)
print(False or True)

# `not` inverts truthiness and yields a bool.
print(not 0)
print(not 5)
print(not True)
print(not False)

# Bools participate in arithmetic as 0/1.
x = (2 < 3)
print(x + 1)

# Chained comparisons.
print(1 < 2 < 3)
print(1 < 2 > 3)
print(5 < 3 < 1)
print(3 <= 3 <= 3)
print(1 == 1 != 2)

# Short-circuit: the right operand must not be evaluated when the left decides.
print(side(0) and side(1))
print(side(7) or side(9))

# Boolean operators driving control flow.
a = 4
b = 0
if a and not b:
    print(100)
if a > 3 or b > 3:
    print(200)

# Combined into a while loop.
i = 0
while i < 5 and i != 3:
    print(i)
    i = i + 1
