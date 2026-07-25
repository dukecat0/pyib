# Multi-argument print: space-separated on one line.
print(1, 2)
print("a", "b", 3)
print(1, 2, 3, 4, 5)
print()
print("solo")

# Mixed types across arguments.
print(3, [1, "s"], {"d": True}, (2, 3))
print(True, False, 1.5, -2.25)

# Nested containers render recursively rather than as raw ids.
print([[1, 2], [3]])
print([1, [2, [3, [4]]]])
print([[]])
print({"a": {"b": 1}})
print({"k": [1, 2]})

# Strings inside containers are quoted (repr), bare at top level (str).
print("hi")
print(["hi", True])
print(["a", "b", "c", "d"])
print({"key": "value"})
print([("a", 1), ("b", 2)])

# Const-folded literals containing strings.
print([True, False, "x", 5])

# Empty and single-element containers.
print([])
print(())
print((1,))
print(("only",))
print({})

# A '%' in the text must not be treated as a format specifier.
print("pct %d here")
print(["%s", "%%"])

# Containers built at runtime, not folded from constants.
nums = []
nums.append(1)
nums.append("two")
nums.append([3, 4])
print(nums)
print(nums, len(nums))

# Values printed from inside a loop.
for item in [[1, "a"], [2, "b"]]:
    print(item, "->", item[1])
