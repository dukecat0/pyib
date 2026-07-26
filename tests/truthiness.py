# Truthiness is emptiness, not the payload.
#
# Every non-number carries an *id* in its payload, so testing the payload
# against 0.0 made a value truthy exactly when its id was nonzero. Empty
# strings were the case that mattered -- `if not path.strip():` is how a
# library asks whether an environment variable was set.


def check(label, value):
    # Called with every tag, so the parameter stays tagged and this exercises
    # the runtime dispatch rather than the compile-time one.
    if value:
        print(label, "truthy")
    else:
        print(label, "falsy")


# The first container allocated gets id 0, so `[]` and `{}` used to test
# correctly for entirely the wrong reason. These are deliberately not first.
first_list = [1]
empty_list = []
first_dict = {"a": 1}
empty_dict = {}

check("empty list", empty_list)
check("nonempty list", first_list)
check("empty dict", empty_dict)
check("nonempty dict", first_dict)
check("empty string", "")
check("nonempty string", "x")
check("zero", 0)
check("nonzero", 3)
check("none", None)

# The same values with the tag known at compile time.
if empty_list:
    print("known empty list truthy")
else:
    print("known empty list falsy")
if empty_dict:
    print("known empty dict truthy")
else:
    print("known empty dict falsy")
if "":
    print("known empty string truthy")
else:
    print("known empty string falsy")

# Strings built on the heap rather than interned, so the length has to come
# from the string table.
blank = "ab".replace("ab", "")
padded = "   "
check("emptied string", blank)
check("stripped to empty", padded.strip())
check("stripped nonempty", " x ".strip())

# The shape from platformdirs' unix.py, six times over.
import os

configured = os.environ.get("PYIB_TRUTHINESS_UNSET", "")
if not configured.strip():
    configured = "fallback"
print(configured)

# `not` has to agree with `if`, since they share one helper.
print(not "", not "x", not empty_list, not first_list)
print(not empty_dict, not first_dict, not 0, not 3, not None)

# An instance with object id 0 is still truthy: there is no emptiness to test.
class Thing:
    def __init__(self):
        self.x = 1


check("first instance", Thing())

# `while` goes through the same test.
items = [1, 2, 3]
drained = 0
while items:
    items.pop()
    drained = drained + 1
print("drained", drained, len(items))

# Tuples too.
check("empty tuple", ())
check("nonempty tuple", (1,))

# `bool()` is the same helper, so it cannot disagree with `if`.
print(bool(""), bool("x"), bool(empty_list), bool(first_list))
print(bool(empty_dict), bool(first_dict), bool(0), bool(3), bool(None))
print(bool(Thing()), bool(()), bool((1,)), bool(blank))
