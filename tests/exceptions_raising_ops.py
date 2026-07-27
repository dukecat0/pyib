# Built-in operations that raise: a bad index, a missing key, popping an empty
# list, removing something that is not there.
values = [1, 2, 3]

try:
    print(values[7])
except IndexError as e:
    print("index:", e)

try:
    print(values[-9])
except IndexError as e:
    print("negative:", e)

# In range, including negatives, still works.
print(values[2], values[-1], values[0])

pair = (1, 2)
try:
    print(pair[5])
except IndexError as e:
    print("tuple:", e)

try:
    values[9] = 0
except IndexError as e:
    print("store:", e)

table = {"a": 1}
try:
    print(table["b"])
except KeyError as e:
    print("key:", e)

try:
    print(table[7])
except KeyError as e:
    print("numeric key:", e)

print(table["a"])

empty = []
try:
    empty.pop()
except IndexError as e:
    print("pop:", e)

try:
    values.remove(99)
except ValueError as e:
    print("remove:", e)

# LookupError catches both IndexError and KeyError.
try:
    print(values[100])
except LookupError as e:
    print("lookup:", e)

try:
    print(table["nope"])
except LookupError as e:
    print("lookup key:", e)

# Raising from inside a function propagates to the caller's handler.
def get(container, key):
    return container[key]


try:
    get(values, 42)
except IndexError as e:
    print("propagated:", e)

try:
    get(table, "zzz")
except KeyError as e:
    print("propagated key:", e)

# The index checks do not disturb a loop that stays in range.
total = 0
for i in range(len(values)):
    total = total + values[i]
print(total)
