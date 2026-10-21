# A function returning different types on different paths. This is the shape
# most real library code has (`str | None`), and it used to miscompile: the
# caller took the tag from static inference, which collapsed to TAG_NUMBER and
# printed the raw payload.
def maybe_name(flag):
    if flag:
        return "yes"
    return None


print(maybe_name(True))
print(maybe_name(False))
print(maybe_name(True) == "yes")
print(maybe_name(False) == None)
print(maybe_name(False) == "yes")


# Three-way: string, number, None.
def classify(n):
    if n < 0:
        return "negative"
    if n == 0:
        return None
    return n


print(classify(-1))
print(classify(0))
print(classify(5))


# The value flows into a local, then gets used.
def lookup(key):
    if key == "a":
        return "alpha"
    return None


found = lookup("a")
missing = lookup("z")
print(found)
print(missing)
print(found == "alpha")
print(missing == None)

# Truthiness of a possibly-None result.
if lookup("a"):
    print("a found")
else:
    print("a missing")

if lookup("z"):
    print("z found")
else:
    print("z missing")


# Mixed returns feeding another call.
def wrap(key):
    inner = lookup(key)
    if inner == None:
        return "default"
    return inner


print(wrap("a"))
print(wrap("z"))


# A container on one path, None on the other.
def items(flag):
    if flag:
        return [1, 2, 3]
    return None


print(items(True))
print(items(False))
print(len(items(True)))


# Bool and number from the same function.
def parity(n):
    if n == 0:
        return True
    return n % 2


print(parity(0))
print(parity(3))
print(parity(4))


# A function whose returns all agree still works (the static-tag fast path).
def always_string(n):
    if n > 0:
        return "positive"
    return "other"


print(always_string(1))
print(always_string(-1))
print(always_string(1) == "positive")


# Returning a string built at runtime, mixed with None.
def build(n):
    if n < 0:
        return None
    return "n" + str(n)


print(build(2))
print(build(-1))
print(build(2) == "n2")

# Recursion with a mixed return type.
def countdown(n):
    if n <= 0:
        return None
    return n


print(countdown(3))
print(countdown(0))

# Implicit None from falling off the end, alongside an explicit return.
def maybe_early(flag):
    if flag:
        return "early"


print(maybe_early(True))
print(maybe_early(False))
