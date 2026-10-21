# `sub in s` is a substring test -- the one case where `in` does not mean "is
# one of the items". CONTAINS_OP rejected a string container outright before.

s = "hello world"

# Single characters and longer needles.
print("h" in s)
print("d" in s)
print("z" in s)
print("world" in s)
print("wor" in s)
print("o w" in s)
print("dlrow" in s)
print("hello world" in s)
print("hello world!" in s)

# The empty needle is in everything, including the empty string.
print("" in s)
print("" in "")
print("x" in "")

# `not in` is the negation.
print("h" not in s)
print("z" not in s)
print("world" not in s)
print("" not in s)

# Overlapping and repeated needles.
print("aa" in "aaa")
print("aaa" in "aa")
print("ana" in "banana")
print("nan" in "banana")

# Operands built at runtime.
needle = "wo" + "r"
print(needle in s)
print("cd" in ("abc" + "def"))
print(s.upper().count("O") > 0)
print("LO" in s.upper())
print("lo" in "  hello  ".strip())

# A container whose type is only known at runtime.
def has(hay, pin):
    return pin in hay


print(has("banana", "nan"))
print(has("banana", "z"))
print(has([1, 2, 3], 2))
print(has([1, 2, 3], 9))
print(has(("a", "b"), "a"))
print(has({"a": 1, "b": 2}, "a"))
print(has({"a": 1, "b": 2}, "c"))
print(has("", ""))

# Out of a container, strings and lists side by side.
box = ["hello", [1, 2]]
print("ell" in box[0])
print(2 in box[1])
print("zz" in box[0])

# Composed with control flow and the rest of the language.
if "lo w" in s:
    print("found")
else:
    print("missing")

for word in ["hell", "zzz", "orl"]:
    print(word in s)

print(("o" in s) and ("w" in s))
print(("q" in s) or ("w" in s))
print(not ("q" in s))

hits = 0
for part in "a,b,a".split(","):
    if "a" in part:
        hits = hits + 1
print(hits)

# Agrees with the other substring operations.
print(("wor" in s) == (s.count("wor") > 0))
print(("zz" in s) == (s.count("zz") > 0))
