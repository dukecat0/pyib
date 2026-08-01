# sort() is a stable merge in the runtime now, not an emitted bubble sort, so
# these are the properties that distinguish the two.

# Stability. pyib's ordering calls `True` and `1` equal (and `False` and `0`),
# so an unstable sort is free to reorder them and the difference is visible.
# Whole floats are deliberately absent: they compare equal to their integers
# too, but printing one hits the separate single-number-type divergence, where
# `1.0` renders as `1`.
mixed = [3, True, 1, 2, False, 0]
mixed.sort()
print(mixed)

pairs = [2, 1, True, 0, False, 2]
pairs.sort()
print(pairs)

# Already sorted, reverse sorted, and all-equal inputs: the shapes a merge
# handles differently from a bubble.
ascending = [1, 2, 3, 4, 5]
ascending.sort()
print(ascending)

descending = [5, 4, 3, 2, 1]
descending.sort()
print(descending)

same = [7, 7, 7, 7]
same.sort()
print(same)

# Odd lengths and non-power-of-two lengths exercise the merge's tail handling,
# where a run is shorter than its partner.
for size in range(1, 12):
    values = []
    i = 0
    while i < size:
        values.append((size - i) * 7 % 13)
        i = i + 1
    values.sort()
    print(values)

empty = []
empty.sort()
print(empty)

single = [42]
single.sort()
print(single)

# Strings order by content, not by their table id -- and one built at runtime
# has a different id from the interned constant with the same text.
words = ["pear", "apple", "fig", "banana"]
words.sort()
print(words)

built = ["b" + "b", "aa", "cc"]
built.sort()
print(built)

# Negative and fractional values.
signed = [3, -1, 0, -10, 2.5, -2.5]
signed.sort()
print(signed)

# reverse() is a runtime call now too.
letters = ["a", "b", "c", "d"]
letters.reverse()
print(letters)

odd = [1, 2, 3]
odd.reverse()
print(odd)

nothing = []
nothing.reverse()
print(nothing)

one = [9]
one.reverse()
print(one)

# sort then reverse, and sorting a list that shares elements with another.
numbers = [5, 3, 9, 1]
numbers.sort()
numbers.reverse()
print(numbers)

# A larger list, so the merge runs several passes.
big = []
j = 0
while j < 64:
    big.append((j * 37) % 64)
    j = j + 1
big.sort()
print(big)
print(len(big))
