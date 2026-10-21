# A range that crossed an edge before its loop, so its bounds are not in the
# same block as the `GetIter`.
#
# The IR names all three bounds on `MakeRange`, but only while the value that
# reaches the loop is the same IR value that built them. A range bound to a
# local and iterated later crosses a block; one held in a global or passed to a
# function arrives as a different value entirely. Before the range table, such
# a range was refused outright -- or, once a payload carried only a stop bound,
# iterated from zero with a step of one. Every case below is one that would
# catch a lost start or step.


def bound_local(n):
    nums = range(2, n, 3)
    total = 0
    for k in nums:
        total = total + k
    return total


def bound_global():
    total = 0
    for k in nums:
        total = total + k
    return total


def through_param(items):
    total = 0
    for k in items:
        total = total + k
    return total


def through_phi(flag):
    nums = range(1, 5) if flag else range(2, 8, 2)
    total = 0
    for k in nums:
        total = total + k
    return total


nums = range(2, 10, 3)

print(bound_local(10))
print(bound_local(4))
print(bound_global())
print(through_param(range(3, 9, 2)))
print(through_param(nums))
print(through_phi(True))
print(through_phi(False))

# A shadowed name never silences the loop's bounds.
sum = range(0, 5)
total = 0
for i in sum:
    total = total + i
print(total)