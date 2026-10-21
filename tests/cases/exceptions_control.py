# finally, else, nested handlers, and exceptions raised inside loops.

# finally runs on both the normal and the exceptional path.
def guarded(n):
    try:
        return 10 // n
    finally:
        print(1)

try:
    print(guarded(2))
    print(guarded(0))
except ZeroDivisionError:
    print(2)

# else runs only when the try body did not raise.
for n in [4, 0, 5]:
    try:
        r = 20 // n
    except ZeroDivisionError:
        print(3)
    else:
        print(r)

# The inner handler does not match, so the outer handler catches.
try:
    try:
        x = 1 // 0
    except ValueError:
        print(4)
except ZeroDivisionError:
    print(5)

# Exceptions raised repeatedly inside a loop are caught each iteration.
total = 0
for n in [5, 2, 0, 4, 0, 10]:
    try:
        total += 100 // n
    except ZeroDivisionError:
        total += 1
print(total)

print("end")
