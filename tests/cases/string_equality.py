# Strings built at runtime have different table ids than the equal constant,
# so these all failed under the old id-based comparison.
a = "hello"
b = "hel" + "lo"
print(a == b)
print(a != b)

name = "wor"
c = name + "ld"
print(c == "world")
print(c == "worlds")
print("world" == c)

n = 4
d = str(n)
print(d == "4")
print(d == "5")

e = f"item{n}"
print(e == "item4")
print(e == "item5")

# Length differences must short-circuit before the byte compare.
print("abc" == "ab")
print("ab" == "abc")
print("" == "")
print("" == "a")

# Equal-length, differing content.
print("abc" == "abd")
print("cat" == "cat")

# Case sensitivity.
print("Hello" == "hello")

# Mixed tags are never equal.
print("1" == 1)
print(1 == "1")
print("" == 0)

# Numbers and bools still compare across tags, as in CPython.
print(True == 1)
print(False == 0)
print(True == 2)

# Membership uses the same equality, so a runtime string finds a constant.
words = ["alpha", "beta", "gamma"]
target = "be" + "ta"
print(target in words)
print(("gam" + "ma") in words)
print(("del" + "ta") in words)
print(words.index(target))
print(words.count("alpha"))

# Dict keys likewise.
scores = {"alpha": 1, "beta": 2}
key = "al" + "pha"
print(key in scores)
print(scores[key])
print(("ze" + "ta") in scores)

# Equality inside a loop, where the string is rebuilt each iteration.
found = 0
for i in range(3):
    built = "item" + str(i)
    if built == "item1":
        found = found + 1
print(found)


# Across a function boundary.
def label(i):
    return "n" + str(i)


print(label(2) == "n2")
print(label(2) == "n3")

# Ordering is lexicographic, not by table id. These constants are interned in
# an order that is the reverse of their sort order, so an id compare gets them
# backwards.
z = "zebra"
m = "mango"
ap = "apple"
print(z < ap)
print(ap < z)
print(m < z)
print(z > m)
print(ap <= ap)
print(ap >= ap)

# A prefix sorts before the longer string.
print("ab" < "abc")
print("abc" < "ab")
print("" < "a")

# Ordering a runtime-built string against a constant.
built = "ap" + "ple"
print(built < z)
print(built > z)
print(built <= "apple")

# Sorting a list of strings uses the same ordering.
names = ["pear", "apple", "orange"]
names.sort()
print(names)
print(min(names))
print(max(names))
