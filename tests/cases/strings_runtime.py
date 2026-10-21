# Runtime strings: str() of computed values, concatenation, and f-strings.

# str() of numbers and booleans.
n = 42
print(str(n))
print(str(n * 2))
print(str(-7))
print(str(3.5))
print(str(True))
print(str(False))
print(str("already a string"))

# Runtime concatenation with str().
print("value = " + str(n))
print(str(n) + " and " + str(n + 1))

# f-strings with computed values.
print(f"n={n}")
print(f"{n} doubled is {n * 2}")
name = "widget"
print(f"{name}: {n}")
print(f"sum = {3 + 4}, product = {3 * 4}")

# Building a string across loop iterations.
joined = ""
for i in range(5):
    joined = joined + str(i)
print(joined)

# len() of a runtime string.
built = "abc" + str(n)
print(len(built))
print(built)

print("end")
