# Star unpacking (UNPACK_EX): the starred target collects whatever the fixed
# ones leave behind, so its length is only known at runtime.
values = [1, 2, 3, 4, 5]

first, *rest = values
print(first)
print(rest)

*init, last = values
print(init)
print(last)

head, *middle, tail = values
print(head)
print(middle)
print(tail)

# Two fixed targets on each side.
a, b, *mid, y, z = values
print(a)
print(b)
print(mid)
print(y)
print(z)

# The star can come out empty when the fixed targets use everything up.
p, *empty, q = [1, 2]
print(p)
print(empty)
print(q)

only, *nothing = [7]
print(only)
print(nothing)

# Tuples unpack the same way, and the star target is always a list.
t = (10, 20, 30)
x, *others = t
print(x)
print(others)
print(others == [20, 30])

# Mixed element types.
mixed = ["a", 2, None, True]
name, *tail2 = mixed
print(name)
print(tail2)

# Unpacking a computed sequence, in a loop, and inside a function.
def split(seq):
    head, *rest = seq
    return head, rest


h, r = split([9, 8, 7])
print(h)
print(r)


def middle_of(seq):
    _, *mid, _ = seq
    return mid


print(middle_of([1, 2, 3, 4]))
print(middle_of([1, 2]))

rows = [[1, 2, 3], [4, 5, 6]]
for row in rows:
    lead, *others2 = row
    print(lead)
    print(others2)

# The starred list is a real list: it supports the list operations.
_, *nums = [0, 5, 6, 7]
nums.append(8)
print(nums)
print(len(nums))
print(sum(nums))
nums.sort()
print(nums[0])
print(nums[-1])
