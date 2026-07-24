nums = [10, 20, 30, 40]

# Negative loads on a list.
print(nums[-1])
print(nums[-2])
print(nums[-4])

# Negative store, then read back both ways.
nums[-1] = 99
print(nums[3])
print(nums[-1])

# Mixed positive/negative in one expression.
print(nums[-1] + nums[0])

# Negative indexing on a tuple (shares list storage).
point = (1, 2, 3)
print(point[-1])
print(point[-3])

# Negative index driven by a computed value.
i = 1
print(nums[-i])

# Iterate to confirm the store landed in the right slot.
for n in nums:
    print(n)
