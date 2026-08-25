"""random module — basic API checks that are deterministic across pyib and CPython.

The seeded sequence is NOT compared: pyib uses xorshift64, CPython uses
Mersenne Twister, so exact values differ.  What is compared is that the
functions exist, respect ranges, and produce plausible types.  The test
prints only fixed strings so the differential harness can compare stdout.
"""
import random

# seed with int, no-arg, and string — all should not crash
random.seed(0)
random.seed(123)
random.seed("hello")
random.seed()

# random() in [0,1)
random.seed(0)
r = random.random()
assert 0.0 <= r < 1.0
r2 = random.random()
assert 0.0 <= r2 < 1.0

# uniform
u = random.uniform(1.0, 2.0)
assert 1.0 <= u < 2.0

# randint inclusive
v = random.randint(1, 10)
assert 1 <= v <= 10
v = random.randint(1, 10)
assert 1 <= v <= 10

# randrange
v = random.randrange(10)
assert 0 <= v < 10
v = random.randrange(2, 10, 2)
assert v in (2, 4, 6, 8)

# choice
c = random.choice([1, 2, 3])
assert c in [1, 2, 3]
c = random.choice([1, 2, 3])
assert c in [1, 2, 3]

# shuffle — check that it permutes in place
lst = [1, 2, 3, 4, 5]
orig_sorted = sorted(lst)
random.shuffle(lst)
assert sorted(lst) == orig_sorted
assert len(lst) == 5

# sample
s = random.sample([1, 2, 3, 4, 5], 3)
assert len(s) == 3
assert s[0] in [1, 2, 3, 4, 5]
assert s[1] in [1, 2, 3, 4, 5]
assert s[2] in [1, 2, 3, 4, 5]

# getrandbits
b = random.getrandbits(4)
assert 0 <= b < 16
b = random.getrandbits(8)
assert 0 <= b < 256

random.seed(0)
assert 0.0 <= random.random() < 1.0

print("ok")
