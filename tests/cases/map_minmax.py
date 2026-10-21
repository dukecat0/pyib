# Two-argument `min`/`max` and `map(fn, xs)`.

def double(x):
    return x * 2

def classify(x):
    return x % 2 == 0

def add1(x):
    return x + 1

# Two-argument min/max over ints.
print(max(3, 7), min(3, 7))
print(max(7, 3), min(7, 3))
# Equal elements: the first argument wins, as CPython returns.
print(max(4, 4), min(4, 4))
# Mixed int/float: result is a float, matching CPython's type.
print(max(2, 2.5), min(2, 2.5))
print(max(2.5, 2), min(2.5, 2))
# Strings order lexicographically.
print(max("pear", "apple"), min("pear", "apple"))
# map over a list and a tuple, collected through sum.
print(sum(map(double, [1, 2, 3, 4])))
print(sum(map(add1, (10, 20, 30))))
# map with a predicate: the result is a list of bools.
print(list(map(classify, [1, 2, 3, 4])))
# map of two-arg max over pairs, the shape binary_trees exercises.
print(max(5, 5), min(5, 5))