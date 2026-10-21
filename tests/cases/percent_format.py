x = 3.14159
y = 42
name = "world"
print("%f" % x)
print("%.2f" % x)
print("%d" % y)
print("%i" % y)
print("%u" % y)
print("%s" % name)
print("%r" % name)
print("%c" % 65)
print("%s" % name)

print("%f, %f, %f" % (x, x, x))
print("%i %i\n%i\n" % (1, 2, 3))
print("%s: %d (%r)" % (name, y, name))
v = (x, y)
print("%s=%f" % v)
n = 7
print("%s scored %d (%.1f%%)" % (name, n, 88.25))

# a single-argument tuple is unpacked even for one placeholder
print("%s" % (name,))

# the argument side keeps a list whole: it is one argument, not a sequence.
# (`str()` of a *container* is a known refusal -- the case is left to that
# feature, not to this one.)

# zero-width and zero-precision forms
print("%.0f" % x)
print("%.f" % 2.71828)

# defaults formatting through user objects still agrees
def describe(value, precision=2):
    if precision == 3:
        return "%.3f" % value
    return "%.2f" % value

print(describe(x, 3))

# negative and zero
print("%d" % -5)
print("%f" % -0.0)
