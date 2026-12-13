# Basic list operations at module level: append/pop, growth past the first
# capacities, item assignment, count/index/sort/reverse, and nested lists.
# Each section keeps its own names so no global changes type between them.

# append and pop
stack = []
stack.append(1)
stack.append(2)
stack.append(3)
print(stack)
last = stack.pop()
print(last)
print(stack)
stack.append(7)
stack.append(8)
print(stack)

# Growth across the 32-element boundary.
grown = []
for n in range(45):
    grown.append(n)
print(len(grown))
print(grown[0])
print(grown[31])
print(grown[32])
print(grown[44])
print(sum(grown))

# Reading and assigning elements.
nums = [10, 20, 30, 40]
print(nums[0])
print(nums[2])
nums[1] = 99
nums[3] = nums[0] + nums[1]
for num in nums:
    print(num)

# count, index, sort, reverse, reversed.
values = [4, 1, 3, 1, 2]
print(values.count(1))
print(values.index(3))
values.sort()
print(values)
values.reverse()
print(values)
print(list(reversed(values)))

# Nested lists.
grid = [
    [1, 2],
    [3, 4],
    [5, 6],
]
print(grid[0][1])
print(grid[2][0])
row_sums = []
for row in grid:
    row_sums.append(row[0] + row[1])
for s in row_sums:
    print(s)
