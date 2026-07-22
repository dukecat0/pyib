# Membership testing with the `in` / `not in` operators for lists, tuples,
# and dicts (dicts test key membership).

nums = [1, 2, 3, 4, 5]
print(3 in nums)
print(6 in nums)
print(6 not in nums)
print(1 not in nums)

# Tuples share the list storage but carry their own tag.
coords = (10, 20, 30)
print(20 in coords)
print(25 in coords)
print(25 not in coords)

# Dict membership checks the keys, not the values.
ages = {1: 100, 2: 200, 3: 300}
print(2 in ages)
print(9 in ages)
print(9 not in ages)
print(200 in ages)  # 200 is a value, not a key -> False

# As a boolean condition.
if 4 in nums:
    print("found four")
if 99 not in nums:
    print("no ninety-nine")

# Accumulate over a loop to make sure results compose.
present = 0
for i in range(8):
    if i in nums:
        present += 1
print(present)

# Empty container.
empty = []
print(1 in empty)
print(1 not in empty)
