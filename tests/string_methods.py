s = "Hello, World"

# startswith / endswith
print(s.startswith("Hello"))
print(s.startswith("World"))
print(s.endswith("World"))
print(s.endswith("Hello"))
print(s.startswith(""))
print(s.endswith(""))
# A prefix longer than the string is never a match.
print("ab".startswith("abcdef"))
print("ab".endswith("abcdef"))
print("".startswith("x"))

# Against a runtime-built argument.
built = "Hel" + "lo"
print(s.startswith(built))

# lower / upper
print(s.lower())
print(s.upper())
print("".lower())
print("123-abc_DEF".upper())
print("123-abc_DEF".lower())
print("MiXeD".lower().upper())

# strip / lstrip / rstrip
padded = "   spaced   "
print("[" + padded.strip() + "]")
print("[" + padded.lstrip() + "]")
print("[" + padded.rstrip() + "]")
print("[" + "".strip() + "]")
print("[" + "     ".strip() + "]")
print("[" + "no-padding".strip() + "]")
print("[" + "\t tabbed \n".strip() + "]")

# split
print("a,b,c".split(","))
print("a".split(","))
print("".split(","))
print("a,,b".split(","))
print(",a,".split(","))
print("a::b::c".split("::"))
print("aaa".split("a"))
print(len("a,b,c".split(",")))
print("a,b,c".split(",")[1])

# split with a runtime separator
sep = "," + ""
print("x,y".split(sep))

# join
print("-".join(["a", "b", "c"]))
print("".join(["a", "b", "c"]))
print("-".join(["only"]))
print("-".join([]))
print(", ".join(["one", "two"]))

# join over a split round-trips
print("/".join("a/b/c".split("/")))

# join with runtime-built elements
parts = []
for i in range(3):
    parts.append("n" + str(i))
print("+".join(parts))

# replace
print("a-b-c".replace("-", "+"))
print("aaa".replace("a", "bb"))
print("aaa".replace("aa", "b"))
print("hello".replace("l", ""))
print("hello".replace("z", "x"))
print("".replace("a", "b"))
print("abcabc".replace("abc", "X"))
print("aaaa".replace("aa", "a"))

# replace with runtime arguments
old = "b" + ""
print("abc".replace(old, "Z"))

# Chaining, and methods feeding other operations.
path = "  /usr/local/bin  "
print(path.strip().split("/"))
print(len(path.strip().split("/")))
print(path.strip().upper())
print("-".join(path.strip().split("/")))

# Results compare by content.
print("a,b".split(",")[0] == "a")
print("A".lower() == "a")
print("x".upper() == "X")
print(" y ".strip() == "y")

# Inside a function, with the receiver arriving as a parameter.
def initial(word):
    return word.upper().startswith("A")


print(initial("apple"))
print(initial("banana"))


def normalize(text, sep="-"):
    return sep.join(text.strip().lower().split(" "))


print(normalize("  Hello Big World  "))
print(normalize("  Hello Big World  ", "_"))
print(normalize(" One ", sep="."))
