# Dict and set comprehensions.
#
# `MAP_ADD` and `SET_ADD` are what a comprehension writes with, and neither had
# a lowering. `SET_ADD` needed one, because a set is its own container. `MAP_ADD`
# did not: it *is* `d[k] = v`, so it lowers to `SetSubscript` and reaches the
# dict store that already exists -- the lattice knows the container is a dict
# because `BUILD_MAP` built it.


def index_by_length(words):
    return {word: len(word) for word in words}


def evens(limit):
    return {n for n in range(limit) if n % 2 == 0}


print({k: k * 2 for k in range(4)})
print({n: n * n for n in [1, 2, 3] if n != 2})
print(index_by_length(["a", "bb", "ccc"]))
print(sorted(evens(9)))
print(sorted({x % 3 for x in range(7)}))
print(len({k: k for k in range(5)}), {k: k for k in range(5)}[3])

# A comprehension over a comprehension, and one that folds duplicates away.
print(sorted({value for value in {1: "a", 2: "b"}}))
print(sorted({n // 2 for n in range(6)}))
