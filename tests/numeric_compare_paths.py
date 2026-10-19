# Ordering comparisons that must not reach `pyib_value_cmp`, and the one that
# must not reach `hypot`.
#
# Two separate rewrites, both about the same loop condition -- `while abs(z) <= 2`
# in `tests/.codon/mandelbrot_adapted.py`. DESIGN.md#performance finding 12.
#
#   * A comparison whose operands the *lattice* proves numeric is an `fcmp`.
#     The emitter's value stack goes through memory, so a tag that was a
#     constant when it was pushed is a `load` by the time the comparison reads
#     it; the lattice tag survives that and is now handed down. `Tag::Number` --
#     what `abs()` returns, "a number, not known which" -- is the case that
#     motivated it and the one this file is mostly about.
#
#   * `abs(z)` against a non-negative constant compares *squares*, so no square
#     root is taken. Sound because squaring is monotone on non-negatives; the
#     cases below are the ones where that could fail and does not.
#
# Every answer here is CPython's, which is the only thing that makes the two
# rewrites checkable: a wrong predicate flips a bool rather than crashing.

z = 3 + 4j
print(abs(z))
print(abs(z) <= 5, abs(z) < 5, abs(z) >= 5, abs(z) > 5)
print(abs(z) <= 4.9, abs(z) > 4.9)

# The threshold on the left, which flips the predicate.
print(5 >= abs(z), 5 > abs(z), 4.9 < abs(z), 0 > abs(z))

# Zero, where <= and < differ and the square is exact.
w = 0j
print(abs(w) <= 0, abs(w) < 0, abs(w) >= 0)

# An operand whose square overflows to infinity. The magnitude is far above any
# threshold either way, so both spellings answer the same.
big = 1e200 + 1e200j
print(abs(big) <= 2, abs(big) > 2)

# An operand whose square underflows to zero. The threshold is positive, so
# both spellings still say "below it".
tiny = 1e-200 + 0j
print(abs(tiny) <= 2, abs(tiny) < 1)

# `abs` feeding something that is *not* a comparison, which must keep the real
# magnitude rather than a square.
print(abs(z) * 2, abs(z) + 1)
magnitude = abs(z)
print(magnitude, magnitude <= 5)

# `abs` on numbers rather than complexes -- `Number` again, and the comparison
# has to stay exact for ints.
print(abs(-7) <= 7, abs(-7) < 7, abs(7.5) <= 7.5)
print(abs(-7) + 1, abs(-7.5) * 2)

# The mandelbrot loop itself, small enough to print.
def escapes(c, limit):
    z = 0j
    n = 0
    while abs(z) <= 2 and n < limit:
        z = z ** 2 + c
        n = n + 1
    return n

print(escapes(0j, 20), escapes(2 + 2j, 20), escapes(-1 + 0j, 20))
print(escapes(0.3 + 0.5j, 20), escapes(-0.75 + 0.1j, 20))

# A `Number`-tagged value from a function whose returns join int and float,
# ordered against both an int and a float.
def maybe_fractional(flag):
    if flag:
        return 3
    return 3.5

print(maybe_fractional(1) < 4, maybe_fractional(0) < 4)
print(maybe_fractional(1) <= 3, maybe_fractional(0) <= 3.5)
print(4 > maybe_fractional(0), 3 >= maybe_fractional(1))
