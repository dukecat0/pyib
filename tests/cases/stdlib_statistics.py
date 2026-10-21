# The `statistics` module against CPython.
#
# The runtime computes on exact rationals like CPython's Fraction-based
# module does, so the differential suite can ask for the cases where naive
# double arithmetic would diverge -- mean of three-tenths is the canonical
# one -- and not just for values where every rounding path agrees.
#
# Error paths stay out: CPython raises StatisticsError with a traceback on
# stderr, which can never match a trap's one line, so empty-data refusals
# are asserted in tests/unguarded_errors.py instead.

import statistics

# Mean: int data returning an integral result is an *int*, per CPython --
# `_convert` keeps whole Fractions as ints.
print(statistics.mean([1, 2, 3]))
print(statistics.mean([1, 2, 3, 4]))
print(statistics.mean([-3, -2, -1, 0, 1]))

# The exactness case: naive summation gives 0.20000000000000004 here.
print(statistics.mean([0.1, 0.2, 0.3]))

# Float data keeps float even when whole.
print(statistics.mean([1.0, 2.0, 3.0]))

# Mixed int/float, and bools counting as numbers.
print(statistics.mean([1, 2.5, 3]))
print(statistics.mean([True, True, False]))

# fmean: sum first, then divide -- two roundings, unlike mean's one.
print(statistics.fmean([0.1, 0.2, 0.3]))
print(statistics.fmean([1, 2, 3]))

# Median family: odd passes the element through with its own type, even
# averages exactly and is always a float.
print(statistics.median([4, 1, 3, 2]))
print(statistics.median([1.5, 2.5]))
print(statistics.median_low([1, 2, 3, 4]), statistics.median_high([1, 2, 3, 4]))
print(statistics.median_low([7]), statistics.median_high([7]))
print(statistics.median([-5.5, -1.5, -2.5]))

# Mode: ties go to the first seen, strings work, lists do not (CPython's
# Counter raises TypeError on unhashable elements; pyib refuses by name --
# asserted in tests/unguarded_errors.py, since stderr can never match a
# traceback).
print(statistics.mode([1, 2, 2, 3]))
print(statistics.mode([1, 2, 3, 2, 1]))
print(statistics.mode(["b", "a", "b"]))

# Variance and pvariance over the textbook sample.
data = [2, 4, 4, 4, 5, 5, 7, 9]
print(statistics.variance(data))
print(statistics.pvariance(data))

# All-int data with an exact answer is an int, per CPython.
print(statistics.variance([1, 2, 3]))
print(statistics.pvariance([1, 2, 3]))

# Floats exercise the exact-rational path where doubles would drift.
floats = [0.1, 0.2, 0.3, 0.4]
print(statistics.variance(floats))
print(statistics.pvariance(floats))
print(statistics.mean(floats))

# stdev/pstdev are always floats, even over ints.
print(statistics.stdev([1, 2, 3, 4, 5]))
print(statistics.pstdev([1, 2, 3, 4, 5]))
print(statistics.stdev(data))
print(statistics.pstdev([1, 3]))
print(statistics.pstdev(floats))

# Larger data through range-built lists.
big = [i * i - 7 * i + 3 for i in range(50)]
print(statistics.mean(big))
print(statistics.median(big), statistics.median_low(big), statistics.median_high(big))
print(statistics.pvariance(big))
