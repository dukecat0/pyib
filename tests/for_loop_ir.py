# `for` loops whose iterable arrives as a parameter, so the loop body lowers to
# the IR even though the module body (which builds the lists) does not.
#
# The IR path compiles these as a counted loop with the iterator's state in
# three slots and the element bound as the loop block's last parameter. Nothing
# else in tests/ reaches that code: the loops there are either inside programs
# that also define generators, or over literals whose BUILD_LIST refuses first.


def total(xs):
    t = 0
    for x in xs:
        t = t + x
    return t


def longest(words):
    best = ""
    for w in words:
        if len(w) > len(best):
            best = w
    return best


def count_chars(s):
    n = 0
    for c in s:
        n = n + 1
    return n


def joined(s):
    out = ""
    for c in s:
        out = out + c
    return out


def nested(rows):
    seen = 0
    for row in rows:
        for cell in row:
            seen = seen + cell
    return seen


def early(xs, stop):
    found = -1
    for x in xs:
        if x == stop:
            found = x
    return found


numbers = [1, 2, 3, 4, 5]
print(total(numbers))
print(total([]))
print(total([7]))

print(longest(["a", "bbb", "cc"]))
print(longest([]))

print(count_chars("hello"))
print(count_chars(""))
print(joined("abc"))

print(nested([[1, 2], [3], []]))
print(nested([]))

print(early([4, 5, 6], 5))
print(early([4, 5, 6], 9))

# The loop variable survives the loop, as in CPython.
def leaks(xs):
    last = 0
    for last in xs:
        pass
    return last


print(leaks([1, 2, 3]))

# Iterating a dict walks its keys.
def keys_of(d):
    out = ""
    for k in d:
        out = out + k
    return out


print(keys_of({"a": 1, "b": 2}))
