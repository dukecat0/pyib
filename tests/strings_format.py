# Runtime %-formatting and str.format() with a single substitution.

n = 42
name = "box"

# %s with a runtime value (numbers are converted with str()).
print("n is %s" % n)
print("%s items" % (n * 2))
print("%s!" % name)

# str.format() with a single {} placeholder.
print("value {}".format(n))
print("{} rocks".format(name))
print("total = {} units".format(n + 8))

# Formatting inside a loop.
for i in range(3):
    print("row %s" % i)
    print("cell {}".format(i * i))

print("end")
