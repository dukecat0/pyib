# Original list coordinates, negative bounds and clipping before integer casts.
values = ["é", 1, True, None, "é", [2, 3], 1.0]
needles = ["é", 1, True, None, [2, 3], "missing", 4]
bounds = [-1152921504606846976, -9, -2, -1, 0, 1, 3, 7, 9, 1152921504606846976, False, True]
for needle in needles:
    try:
        print(values.index(needle))
    except ValueError as error:
        print(error)
    for start in bounds:
        for end in bounds:
            try:
                print(values.index(needle, start, end))
            except ValueError as error:
                print(error)

# One function dispatches count/index on either strings or lists.
def bounded(value, needle, start, end):
    try:
        print(value.index(needle, start, end))
    except ValueError as error:
        print(error)
bounded([1, 2, 1, 2], 2, 2, 4)
bounded("é🙂é🙂", "🙂", 2, 4)
bounded([], 1, 0, 4)
bounded("", "missing", 0, 4)

# Stop on the first equality, and propagate exceptions without replacing them.
class Probe:
    def __init__(self, value):
        self.value = value
    def __eq__(self, other):
        print("compare", self.value)
        if self.value == 3:
            raise RuntimeError("equality failed")
        return self.value == other
items = [Probe(1), Probe(2), Probe(3)]
print(items.index(2))
try:
    print(items.index(7))
except RuntimeError as error:
    print(error)
print([items[2]].index(items[2]))

# Equality can mutate the list, reallocating the storage used by the scan.
class Append:
    def __init__(self, value, target):
        self.value = value
        self.target = target
    def __eq__(self, other):
        self.target.append(7)
        return False
changed = []
changed.append(Append(0, changed))
print(changed.index(7, 0, 100))

try:
    print([1, 2].index(1, None))
except TypeError:
    print("index bound None error")
try:
    print([1, 2].index(1, 0.0))
except TypeError:
    print("index bound float error")

# Tuples share the bounded search but retain their own missing-value message.
try:
    print((1, 2, 1).index(1, 2, 3))
    print((1, 2).index(3))
except ValueError as error:
    print(error)

try:
    bounded(4, 1, 0, 3)
except AttributeError:
    print("invalid index receiver")

# Missing-item messages use the value's repr, including repr failures.
class Missing:
    def __repr__(self):
        return "missing-value"
try:
    print([].index(Missing()))
except ValueError as error:
    print(error)
class BrokenRepr:
    def __repr__(self):
        raise RuntimeError("repr failed")
# 3.12 built the message from repr(); 3.15 no longer calls it.
try:
    print([].index(BrokenRepr()))
except (RuntimeError, ValueError) as error:
    print(error)
