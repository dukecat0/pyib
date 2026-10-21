# Sequence repetition: what works and what is refused.
#
# `list * int` and `tuple * int` are repetition, which pyib does not build.
# The guard must refuse them at compile time when the tag is known, and trap at
# runtime when it is not. String repetition *is* supported.
#
# This test covers the neighbours: the shapes that do work, so the refusal's
# boundaries are exercised.

# String repetition works.
print("ab" * 2)          # abab
print("x" * 0)           # (empty)
print("=" * 5)           # =====

s = "hi"
print(s * 3)             # hihihi

# A loop-built list is the recommended alternative.
xs = []
for i in range(3):
    xs.append(i)
print(xs)                # [0, 1, 2]

# A list literal is fine.
print([1, 2, 3])         # [1, 2, 3]

# Tuple literal and indexing work.
t = (10, 20)
print(t[0])              # 10
print(len(t))            # 2
