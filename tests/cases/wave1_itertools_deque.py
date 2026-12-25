import itertools
from _collections import deque

# count
print(list(itertools.islice(itertools.count(10, 3), 4)))

# cycle
print(list(itertools.islice(itertools.cycle(["a", "b", "c"]), 7)))

# repeat
print(list(itertools.repeat(5, 3)))
print(list(itertools.islice(itertools.repeat("x"), 4)))

# chain & chain.from_iterable
print(list(itertools.chain([1, 2], [3], [4, 5])))
print(list(itertools.chain.from_iterable([[1, 2], [], [3, 4]])))

# compress
print(list(itertools.compress("abcdef", [1, 0, 1, 0, 0, 1])))

# dropwhile & takewhile
print(list(itertools.dropwhile(lambda x: x < 4, [1, 2, 5, 1, 6])))
print(list(itertools.takewhile(lambda x: x < 4, [1, 2, 5, 1, 6])))

# filterfalse
print(list(itertools.filterfalse(lambda x: x % 2 == 0, [1, 2, 3, 4, 5])))
print(list(itertools.filterfalse(None, [0, 1, "", "hi", False, True])))

# starmap
print(list(itertools.starmap(lambda a, b: a + b, [(1, 2), (3, 4), (5, 6)])))

# islice
print(list(itertools.islice(range(10), 2, 9, 2)))
print(list(itertools.islice(range(10), 4)))
print(list(itertools.islice(range(10), 1, None, 3)))

# accumulate
print(list(itertools.accumulate([1, 2, 3, 4])))
print(list(itertools.accumulate([1, 2, 3, 4], lambda a, b: a * b)))
print(list(itertools.accumulate([1, 2, 3], initial=10)))

# pairwise
print(list(itertools.pairwise([10, 20, 30, 40])))

# batched
print(list(itertools.batched([1, 2, 3, 4, 5], 2)))

# zip_longest
print(list(itertools.zip_longest([1, 2], ["a", "b", "c"], fillvalue=0)))

# product
print(list(itertools.product([1, 2], ["a", "b"])))
print(list(itertools.product([0, 1], repeat=2)))

# permutations
print(list(itertools.permutations([1, 2, 3], 2)))

# combinations & combinations_with_replacement
print(list(itertools.combinations([1, 2, 3, 4], 2)))
print(list(itertools.combinations_with_replacement([1, 2], 2)))

# groupby
groups = []
for k, g in itertools.groupby([1, 1, 2, 2, 2, 1]):
    groups.append((k, list(g)))
print(groups)

# tee
t1, t2 = itertools.tee(iter([1, 2, 3]), 2)
print(list(t1), list(t2))

# deque
d = deque([1, 2, 3])
d.append(4)
d.appendleft(0)
print(list(d), len(d), bool(d))
print(d.pop(), d.popleft(), list(d))
d.extend([4, 5])
d.extendleft([-1, -2])
print(list(d))
d.rotate(2)
print(list(d))
d.rotate(-2)
print(list(d))
print(d[0], d[-1])
d[0] = 99
print(d[0], 99 in d, 777 in d)
print(d.count(1), d.index(2))
d.insert(1, 50)
print(list(d))
d.remove(50)
print(list(d))
d.reverse()
print(list(d))
d2 = d.copy()
print(d == d2, d == deque([1]))
print(repr(d2))
d.clear()
print(len(d), bool(d))

# deque with maxlen
dm = deque([1, 2, 3, 4, 5], maxlen=3)
print(dm.maxlen, list(dm))
dm.append(6)
print(list(dm))
dm.appendleft(9)
print(list(dm))
