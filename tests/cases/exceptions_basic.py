# Basic try/except: bare handler, typed handlers, and clause selection.

# Bare except catches a ZeroDivisionError from the try body.
try:
    x = 10 // 0
    print(x)
except:
    print(1)

# Typed except: the first non-matching clause is skipped, the second matches.
try:
    y = 100 // 0
except ValueError:
    print(2)
except ZeroDivisionError:
    print(3)

# A handler that is never triggered leaves the try body's result intact.
try:
    z = 42 // 2
except ZeroDivisionError:
    z = -1
print(z)

# Base-class handlers catch their subclasses.
try:
    w = 7 // 0
except ArithmeticError:
    print(4)

# A tuple of classes matches when the exception is any of them.
try:
    v = 9 // 0
except (ValueError, ZeroDivisionError):
    print(5)

print("end")
