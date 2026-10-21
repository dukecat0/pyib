# `s[i]` is a container read like `xs[i]`, and the two are told apart by the
# receiver's tag -- at compile time where it is known, at runtime where it is
# not. Getting that wrong read the list tables with a string id.

s = "0123456789"

# Constant, variable, and computed indices.
print(s[0])
print(s[5])
print(s[9])
i = 5
print(s[i])
print(s[i - 5])
print(s[i + 4])
print(s[len(s) - 1])

# Negative indices count back from the end.
print(s[-1])
print(s[-10])
print(s[-i])
print("abc"[-2])

# The index arriving from elsewhere: a list method, a string method, a builtin.
xs = [1, 2, 3]
print(s[xs.index(2)])
print(s[s.index("7")])
print(s[s.count("4")])
print(s[abs(-3)])

# A receiver whose type is only known at runtime.
def at(seq, n):
    return seq[n]


print(at("banana", 2))
print(at([10, 20, 30], 2))
print(at("banana", -1))
print(at([10, 20, 30], -1))
print(at("banana", 0))

# Strings and lists side by side in one container.
box = ["hello", [7, 8, 9]]
print(box[0][1])
print(box[1][1])
print(box[0][-1])

# Composing with the rest of the language.
print("hello"[1])
print(s[2] + s[3])
print(len(s[0]))
print(s[0] == "0")
print(s[1].upper())
print("mississippi"[4].upper())

total = ""
for n in range(3):
    total = total + s[n]
print(total)

# Out of range raises IndexError with CPython's wording.
try:
    print(s[99])
except IndexError as e:
    print(e)

try:
    print(s[-99])
except IndexError as e:
    print(e)

try:
    print(at("ab", 5))
except IndexError as e:
    print(e)

try:
    print(""[0])
except IndexError as e:
    print(e)
