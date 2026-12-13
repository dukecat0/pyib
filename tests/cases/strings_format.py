# Runtime %-formatting and str.format() with several {} substitutions.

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

# Multiple placeholders substitute left to right.
print("{}-{}".format(n, name))
print("{} {} {}".format("a", "b", "c"))
print("a{}b{}c".format(1, 2))
print("{}{}{}{}".format("x", "y", "z", "w"))
print("{} {}".format(name, n))

# {{ and }} unescape to a single literal brace, as CPython's mini-language.
print("{{}}".format())
print("{{}}a{}".format(1))
print("{{{}}}".format(9))
print("{{{{}}}}".format())

# A template with no placeholder at all.
print("plain text".format())

# Formatting inside a loop.
for i in range(3):
    print("row %s" % i)
    print("cell {}".format(i * i))
    print("cell {}-{}".format(i, i * i))

print("end")

# The four ways to put a variable into a string.
language = "Python"
print(language + " is my favourite programming language.")
print(f"I code in {language}")
print("%s is very easy to learn." % (language))
print("I like the {} programming language.".format(language))
