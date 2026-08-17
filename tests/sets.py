# `set`, whose whole difficulty is that it has no order to copy.
#
# Every other container pyib has is insertion-ordered because CPython's is. A
# set's order is the one its hash table produces, so runtime/sets.c reproduces
# CPython's table -- PySet_MINSIZE, the linear-then-perturbed probe, the load
# factor -- and the sets printed unsorted below are the check on that. The rest
# print through `sorted` where the order is not the thing under test.


def dedupe(values):
    seen = set()
    kept = []
    for value in values:
        if value in seen:
            continue
        seen.add(value)
        kept.append(value)
    return kept


def common(left, right):
    return sorted(left & right)


# Literals, and the order they come out in.
print({1, 2, 3})
print({3, 1, 2})
# 8 lands in slot 0 and 1 in slot 1, so the small one prints second. This is the
# case that fails under any insertion-ordered implementation.
print({8, 1})
print({0, 8, 16})
print({10, 2, 7})
print({1, 2, 3, 4, 5})
print(set())

# Duplicates fold, and equal numbers of different types are one member.
print(len({1, 1, 2}), len({1, 1.0, True}), len({0, False}))

# Membership is the reason to reach for one.
letters = {"a", "b"}
print("a" in letters, "z" in letters, "z" not in letters)
print(2 in {1, 2, 3}, 9 in {1, 2, 3})

# Building one a member at a time.
built = set()
for value in [5, 3, 5, 1]:
    built.add(value)
print(sorted(built), len(built))

# `set(xs)` over a sequence, and a set comprehension.
print(sorted(set([4, 4, 2])), sorted(set((7, 7))))
print(sorted({value * 2 for value in range(4)}))

# Removal. `discard` is silent on a miss, `remove` is not -- and a removed slot
# has to stay walkable, which is what the third line checks.
holes = {0, 8, 16}
holes.discard(8)
holes.discard(99)
print(sorted(holes), 16 in holes, 8 in holes)
holes.add(8)
print(sorted(holes))
holes.remove(0)
print(sorted(holes))

# The operators.
left = {1, 2, 3}
right = {2, 3, 4}
print(sorted(left | right), sorted(left & right), sorted(left - right))
print(sorted(left ^ right))
print(common(left, right))
print(sorted(left.union(right)), sorted(left.intersection(right)))
print(sorted(left.difference(right)), sorted(left.symmetric_difference(right)))

# Equality ignores the table: two sets built in different orders are equal.
print({1, 8, 3} == {3, 1, 8}, {1, 2} == {1, 2, 3}, {1, 2} != {2, 1})
print({1, 2}.issubset({1, 2, 3}), {1, 2, 3}.issuperset({1, 2}))
print({1, 2, 3}.issubset({1, 2}))

# Copies are independent.
original = {1, 2}
copy = original.copy()
copy.add(3)
print(sorted(original), sorted(copy))

# Update, and clearing.
grown = {1}
grown.update({2, 3})
print(sorted(grown))
grown.clear()
print(len(grown), grown)

# Sets flow through the sequence builtins.
numbers = {3, 1, 2}
print(sorted(numbers), sum(numbers), min(numbers), max(numbers), len(numbers))
print(sorted(list(numbers)), any({0, 1}), all({0, 1}))

print(dedupe([1, 2, 1, 3, 2]))
