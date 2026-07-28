# `count` and `index` are shared between `str` and `list`. A receiver whose tag
# is known to be a string takes the string path; everything else stays on the
# list path.

s = "0123456789"
print(s.count("7"))
print(s.count("x"))
print(s.index("7"))
print(s.index("0"))

# Several occurrences.
print("aXbXc".count("X"))
print("aXbXc".index("X"))
print("banana".count("a"))
print("banana".index("a"))

# Multi-character needles do not overlap, so "aa" fits twice in "aaaa" but only
# once in "aaa".
print("banana".count("na"))
print("banana".index("na"))
print("aaa".count("aa"))
print("aaaa".count("aa"))
print("abcabc".count("abc"))
print("abcabc".index("abc"))

# The needle is longer than the string, or matches at the very end.
print("ab".count("abcdef"))
print("hello".index("lo"))
print("hello".count("o"))

# The empty needle matches between every pair of characters, and once more past
# the end.
print("abc".count(""))
print("".count(""))
print("abc".index(""))
print("".count("a"))

# Receivers built at runtime, and results feeding other operations.
built = "a," + "b,c"
print(built.count(","))
print(built.index(","))
print("Hello".lower().count("l"))
print("a-b-c".replace("-", "").count("b"))
print(s.count("1") + s.count("2"))
print(s.index("5") + s.count("5"))

# A missing needle is a ValueError with CPython's wording.
try:
    print("hello".index("z"))
except ValueError as e:
    print(e)

try:
    print("".index("a"))
except ValueError as e:
    print(e)

try:
    print("ab".index("abcdef"))
except ValueError as e:
    print(e)

# The list path is unchanged: same two names, different receiver.
xs = [1, 2, 2, 3]
print(xs.count(2))
print(xs.index(2))
print(xs.count(9))
print("a,b,a".split(",").count("a"))
print("a,b,a".split(",").index("b"))

# A receiver whose type is not known until runtime -- a parameter, a container
# element, a return value. The same function serves both types.
def hits(thing, needle):
    return thing.count(needle)


def where(thing, needle):
    return thing.index(needle)


print(hits("banana", "a"))
print(hits([1, 2, 2, 3], 2))
print(hits("banana", "na"))
print(hits([], 1))
print(where("banana", "n"))
print(where([1, 2, 2, 3], 2))
print(where("banana", "banana"))

box = ["mississippi", [1, 2, 2]]
print(box[0].count("ss"))
print(box[1].count(2))
print(box[0].index("ss"))


def longest():
    return "aaaa"


print(hits(longest(), "aa"))
print(where(longest(), "a"))

# The ValueError still comes from a receiver of unknown type.
try:
    print(where("banana", "z"))
except ValueError as e:
    print(e)

# A count is a number, so it composes with the usual arithmetic and tests.
print("aXbXc".count("X") > 0)
print("aXbXc".count("z") > 0)
print("aXbXc".count("X") * 3)
if "banana".count("na") == 2:
    print("two")
