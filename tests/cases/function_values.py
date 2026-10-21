# Calling a function held as a value.
#
# Before this, `f = work; f()` was refused at compile time: a function is
# resolved by *name* at its call site, so binding one to a variable had no
# representation. A function value is now `TAG_FUNCTION` carrying a
# compile-time index, and a call on it switches over the program's functions.
# The generator collection work is recorded in DESIGN.md and DESIGN.md#memory.

def inc(x):
    return x + 1


def dbl(x):
    return x * 2


def apply(fn, x):
    # The parameter receives a function value and calls it.
    return fn(x)


def pick():
    # Returns a function, which the caller then calls.
    return dbl


def fact(n):
    if n <= 1:
        return 1
    return n * fact(n - 1)


# A function bound to a local and called.
f = inc
print(f(4))

# The same name rebound to a second function between calls.
f = dbl
print(f(4))

# Passed as an argument and called by the callee.
print(apply(inc, 10))
print(apply(dbl, 10))

# Returned from a function and called.
g = pick()
print(g(7))
print(pick()(7))

# Stored in a list and called out of it.
fns = [inc, dbl, inc]
print(fns[0](5))
print(fns[1](5))
print(fns[2](5))

# A recursive function reached indirectly.
r = fact
print(r(5))
