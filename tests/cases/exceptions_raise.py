# Explicit raise, exception binding, re-raise, and propagation across calls.

# raise a bare class, caught by a matching handler.
try:
    raise ValueError
except ValueError:
    print(1)

# raise with an argument and bind the exception with `as`.
try:
    raise RuntimeError("boom")
except Exception as e:
    print(2)

# An exception raised in a callee propagates to the caller's handler.
def risky(n):
    return 100 // n

def run(n):
    try:
        return risky(n)
    except ZeroDivisionError:
        return -1

print(run(5))
print(run(0))
print(run(4))

# A handler that re-raises passes the exception to an outer handler.
def logged(n):
    try:
        return 5 // n
    except ZeroDivisionError:
        print(3)
        raise

try:
    print(logged(0))
except ZeroDivisionError:
    print(4)

print("end")
