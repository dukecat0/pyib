# `numpy`, rebuilt rather than linked.
#
# Named `numpy_arrays.py` and not `numpy.py` for a reason worth knowing before
# renaming it back: a script's own directory is `sys.path[0]`, so a
# `tests/numpy.py` shadows the real numpy for every program run out of this
# directory -- including itself. `import numpy` inside it raises
# "partially initialized module 'numpy' has no attribute 'zeros'", and the
# `fuzz_numpy_*` harnesses next door fail the same way.
#
# A C extension needs CPython's object model -- a refcounted `PyObject *`, type
# slots, a GIL -- and pyib has none of it, so runtime/arrays.c is numpy's array
# built again on pyib's own table. What is here is exact; what is missing is a
# named compile error rather than an approximation. DESIGN.md, *Arrays*, has the
# scope.
#
# Two rules govern what is printed, from DESIGN.md#standard-library. Nothing that differs between
# the two runs, and nothing whose formatting pyib does not match. The second one
# bites here in a way it does nowhere else: an array *element* is a pyib number,
# and pyib has one number type, so `print(a[0])` would be `1.0` under CPython and
# `1` under pyib. Whole arrays are printed -- array formatting is numpy's own and
# is the thing most worth testing -- and scalars are never printed.

import numpy as np

# --- construction, and the dtype each infers ----------------------------------

print(np.zeros(3))
print(np.ones(4))
print(np.arange(5))
print(np.arange(5.0))
print(np.arange(2, 8))
print(np.arange(0, 10, 3))
print(np.linspace(0.0, 1.0, 5))
print(np.array([1, 2, 3]))
print(np.array([1.0, 2.5]))
print(np.array([]))

# The dtype comes from the *static* tag of the argument, not from its value:
# nothing at runtime tells these two apart, both payloads are the double 5.
# `np.arange(5)` is int64 and prints `[0 1 2 3 4]`; `np.arange(5.0)` is float64
# and prints `[0. 1. 2. 3. 4.]`.
print(np.arange(1, 4))
print(np.arange(1.0, 4.0))

# --- formatting, which is the part that is hard to be right about -------------
#
# numpy picks one notation, one precision and one column width for the whole
# array, not per element, and every one of those choices is visible here.

print(np.array([1.0, 22.5, 333.0]))     # a shared width, right-aligned
print(np.array([-1.0, 2.0, -3.5]))      # a sign widens every element
print(np.array([100000.0]))             # a bare trailing point
print(np.array([1 / 3, 2 / 3]))         # precision 8
print(np.array([0.1 + 0.2]))            # `[0.3]`, not 0.30000000000000004
print(np.array([0.0001]))               # positional
print(np.array([0.00001]))              # exponential: below 1e-4
print(np.array([123456789.0]))          # exponential: at or above 1e8
print(np.array([0.001, 2.0]))           # exponential: a ratio above 1000
print(np.array([123.456, 100000000.0]))  # one shared precision, not two
print(np.arange(30.0))                  # wraps at 75 columns
print(np.array([1, 22, 333]))           # integers align too
print(np.array([-1, 22]))

# --- arithmetic ---------------------------------------------------------------

a = np.array([1.0, 2.0, 3.0])
b = np.array([10.0, 20.0, 30.0])
print(a + b)
print(b - a)
print(a * b)
print(b / a)
print(a ** 2)
print(a * 2)                            # a scalar broadcasts
print(2.0 + a)
print(np.arange(4) * 3)                 # int arithmetic stays int
print(np.arange(1, 6) // 2)             # floor division does too
print(np.arange(1, 4) / 2)              # true division leaves int behind

# --- comparison gives an array ------------------------------------------------
#
# The one place in the language where `==` is not a bool. It is also a different
# instruction from the arithmetic above, and before it was routed every line
# here printed a single `False`: the scalar path compared two table ids.

print(a == np.array([1.0, 0.0, 3.0]))
print(a != np.array([1.0, 0.0, 3.0]))
print(a < 2.5)
print(a <= 2.0)
print(a > 2.0)
print(a >= 2.0)
print(np.arange(4) == 2)

# --- ufuncs -------------------------------------------------------------------

print(np.sqrt(np.array([4.0, 9.0, 16.0])))
print(np.abs(np.array([-1.0, 2.0, -3.5])))
print(np.exp(np.array([0.0, 1.0])))

# --- reductions ---------------------------------------------------------------
#
# These are *printed* rather than compared, which the task that added them said
# not to do: pyib has one number type, so a scalar it prints as `6` is one numpy
# prints as `6.0`, and the advice was to write `print(a.sum() == 6.0)` instead.
# It turned out to be avoidable. numpy's answer follows the array's *dtype* --
# an int64 array sums to an int, a float64 array to a float -- and the dtype is
# readable at runtime, so the emitter tags the result from it. That makes the
# printed form the stronger test: it checks the tag as well as the arithmetic,
# and the equality form would pass either way.
#
# Kept out on purpose: `mean` and `min`/`max` of an *empty* array. numpy writes
# a RuntimeWarning to stderr for the first and raises for the second, this suite
# compares stderr, and reproducing numpy's warning machinery is not v0's job.
print(a.sum(), a.mean(), a.min(), a.max())
print(np.arange(4).sum(), np.arange(4).mean())
print(np.arange(1, 5).min(), np.arange(1, 5).max())
print(a.sum() == 6.0, np.arange(4).sum() == 6)

# A bool array is what a comparison gives, and its reductions are two different
# types in numpy: summing counts (an int), min/max answer a bool.
print((np.arange(4) > 1).sum(), (np.arange(4) > 1).max(), (np.arange(4) > 1).min())

# --- attributes ---------------------------------------------------------------
#
# `shape` is a *tuple*, including the trailing comma numpy prints for a 1-D one.
# `len` is the first axis and `size` is the element count: they agree for a 1-D
# array and differ for everything else, which is why the 2-D case is here.
print(a.shape, a.ndim, a.size, len(a))
print(a.dtype, np.arange(3).dtype, (a > 2.0).dtype)

grid = np.arange(6).reshape(2, 3)
print(grid)
print(grid.shape, grid.ndim, grid.size, len(grid))
print(grid.T)
print(grid.T.shape)
print(grid.sum(), grid.min(), grid.max())

# `reshape` back to one dimension, and a copy that is a copy rather than a view.
print(np.arange(6).reshape(6).shape)
print(a.copy())
print(a.copy().sum() == a.sum())

# --- indexing -----------------------------------------------------------------
#
# An element, and a negative index counting from the end. The element's type
# follows the dtype the same way a reduction's does, so an int64 array indexes
# to an int and a float64 one to a float.
counted = np.arange(5)
print(a[0], a[2], a[-1])
print(counted[0], counted[4], counted[-1], counted[-5])
print((counted > 2)[3], (counted > 2)[0])

# `grid[1]` is the same syntax and *not* the same type: on a 2-D array it is a
# row, which is a 1-D array. Nothing in the lattice can tell the two apart --
# `ndim` is a runtime fact -- so `grid[1][2]` reaches the emitter with a
# receiver whose type is only known at runtime, which is its own code path.
print(grid[0], grid[1])
print(grid[1][2], grid[-1][0])

# What a row does *not* do: reach a member. `grid[0].sum()` is a call on a
# receiver whose type only the runtime knows, and the lattice cannot settle it
# for the reason above, so it is a named refusal rather than a wrong answer.
# Bind it first and the same is true -- the local inherits the subscript's
# unsettled tag. A *slice* has none of this problem: `a[1:3]` is an array by
# construction, whatever the base's shape.
print(a[1:3].sum(), a[1:3].size, a[1:3].shape)

# --- slices are views ---------------------------------------------------------
#
# This is the property the escape rule exists for: a slice owns no buffer, it is
# a descriptor over the base's. Writing through it writes into the base, and the
# base outliving it is not optional.
window = a[1:3]
print(window)
window[0] = 99.0
print(a)
print(a[1] == window[0])

# The base modified through the *base* is visible through the view, which is the
# same aliasing seen from the other end.
a[2] = -5.0
print(window)

# A row of a 2-D array is a view too, so a write through it lands in the grid.
first = grid[0]
first[1] = 50
print(grid)

print(a[:2], a[2:], a[:], a[1:3])
print(counted[::2], counted[1:4:2], counted[-3:])
print(len(a[1:3]), a[1:3].size, a[1:3].sum())

# A view of a view names the *owner* rather than the intermediate, which is
# `array_new_view`'s rule -- so this is two descriptors over one buffer, not a
# chain, and writing through the inner one still reaches the original.
inner = counted[1:4][1:]
print(inner)
inner[0] = 42
print(counted)

# The shape the escape rule is really about: the base's binding is dropped and
# the view outlives it, across a loop long enough to reach a safepoint. Under
# `PYIB_GC_STRESS=1` -- which `run_compare.py` runs -- a base freed here would
# leave the view reading freed memory, and the collector marking
# base-through-view is what stops it.
kept = np.arange(6)[2:5]
scratch = 0
for i in range(200):
    scratch = scratch + i
print(kept, kept.sum(), scratch)

# --- the truth value of an array ----------------------------------------------
#
# `if a == b:` is the shape this is about, and it was the last silent wrong
# answer in the compiler: a comparison gives an *array*, an array of more than
# one element has no truth value, and pyib answered `true` for every one of them
# because nothing routed the tag. numpy raises, and the message is a constant --
# no index, no size -- so pyib raises the same words.
try:
    if a == a:
        print("unreachable")
except ValueError as e:
    print(str(e))

try:
    if grid:
        print("unreachable")
except ValueError as e:
    print(str(e))

try:
    if np.zeros(3)[1:1]:
        print("unreachable")
except ValueError as e:
    print(str(e))

# `any` and `all` are the two the error recommends, so they exist: a message
# that names a method the compiler refuses would be a worse answer than the one
# it replaced. Their disagreement on an *empty* array is numpy's rule and not a
# quirk -- `any` is a disjunction and `all` a conjunction.
print((a == a).all(), (a == a).any())
print((a > 1.5).all(), (a > 1.5).any())
print(np.zeros(3).any(), np.zeros(3).all())
print(np.zeros(0).any(), np.zeros(0).all())

# Exactly one element is the case numpy *does* answer, and it answers with the
# element's own truthiness.
if np.array([3.0]):
    print("one element, non-zero: true")
if np.array([0.0]):
    print("unreachable")
else:
    print("one element, zero: false")

# --- summarisation ------------------------------------------------------------
#
# Above 1,000 elements numpy stops printing the array and prints its corners,
# and it picks the notation, precision and width from the elements that survive
# rather than from the whole array -- so the giant hiding in the middle of the
# last case here changes nothing about the columns.
print(np.arange(1000).size, np.arange(1001).size)
print(np.arange(1001))
print(np.arange(1200))
print(np.linspace(0.0, 1.0, 1200))
print(np.arange(2000).reshape(2, 1000))
print(np.arange(3000).reshape(1000, 3))
