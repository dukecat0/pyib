# A module-level `complex` is a global, and a global the whole program only
# ever stores a complex into is carried as *two* slots -- its real part in the
# value slot, its imaginary part in a second one -- rather than as a row id.
# DESIGN.md#complex-values, *the carrier*.
#
# Every read of such a name here is of its parts: `.real`, `.imag`, `abs()`, or
# more arithmetic. That is what qualifies it. A name with a reader that wants
# the whole complex -- a `print`, a division -- keeps the one-slot form, and the
# second half of this file is those.
#
# The numbers are whole on purpose. A complex orbit is chaotic, so a program
# that iterates one prints the compiler's rounding rather than its arithmetic;
# integers are exact in a double and stay exact through `*`, `+` and `-`.

# The carrier of a loop: read at the top of the body, written at the bottom,
# and needing no row on either side.
c = complex(1, -2)
z = 0j
n = 0
while abs(z) <= 2000.0 and n < 4:
    z = z ** 2 + c
    n += 1
print(n)
print(z.real)
print(z.imag)
print(abs(z))

# The same name written from a function and read from another: a store in one
# unit and a load in two more. The representation is the whole program's, so
# every one of them agrees about what the slots hold.
w = complex(1, 2)


def spin(k):
    global w
    w = w * complex(0, 1) + k


def spun():
    return w.real - w.imag


spin(1)
print(spun())
spin(2)
print(w.real)
print(w.imag)

# A carrier in a module-level loop that also allocates, so the collector runs
# while the carrier is live. Two slots hold no id, so the collector is handed
# nothing for this name -- there is no row behind it to mark.
acc = 0j
for i in range(200):
    acc = acc + complex(i, -i)
    junk = [i, i + 1, i + 2]
print(acc.real)
print(acc.imag)
print(len(junk))

# Names with a reader that wants the row keep the row, and must be exactly what
# CPython says. `p` is printed; `e` comes from a division, whose Smith algorithm
# is a branch rather than an expression and so is never on the parts path.
p = complex(2, -3)
print(p)
print(p * complex(0, 1))

d = complex(4, 2)
e = d / complex(1, 1)
print(e)
print(e.real)

# A carrier the loop only ever adds to, read once at the end as a whole. The
# reader decides, so this one is a row throughout.
m = 0j
for i in range(5):
    m = m + complex(1, 1)
print(m)
