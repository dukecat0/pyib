# Strings as sequences: conversions over a string, and slices of one.
#
# Two bugs, one family. A string's payload indexes the *string* table, so any
# emitter that read it as a list id was reading the wrong table -- `list("abc")`
# trapped with "internal error" while `"abcdef"[1:3]` read whatever sat at row 0
# of the list table, which is a segfault or a wrong answer depending on what a
# stranger wrote there.
#
# The fix routes both through conversion at emission: every builtin that walks
# a sequence materialises a settled string into a fresh list first (`list`,
# `tuple`, `set`, `sorted`, `min`, `max`, `any`, `all`, `enumerate`, `zip`,
# `reversed`), and a slice of a settled string goes to `pyib_str_slice`, which
# answers in characters -- CPython's unit for a string slice.

# --- conversions -------------------------------------------------------------

print(list("abc"))
print(tuple("ab"))
print(sorted("cba"))
print(sorted(set("cba")))
print(set("aabbc") == {"a", "b", "c"})
print(list(""))

# min/max walk the same list of characters and give back a character.
print(min("abc"), max("abc"))
print(min("cba"), max("cba"))

# reversed builds a list of characters; enumerate pairs them with indexes.
print(list(reversed("ab")))
pairs = []
for pair in enumerate("xy"):
    pairs.append(pair)
print(pairs)

# A string built at runtime rather than a constant, so the payload names a row
# the string table handed out mid-run rather than an interned constant.
built = "gen" + "eric"
print(list(built))
print(built[1:3])

# Through a parameter, where the lattice has no answer: the runtime dispatch
# materialises whatever arrives.
def as_list(value):
    return list(value)

print(as_list("ok"), as_list([1, 2]))

# --- slices ------------------------------------------------------------------

s = "abcdef"

# Constant, variable and omitted bounds.
print(s[1:3])
end = 5
print(s[:2], s[2:end], s[3:])
print(s[:], s[::1])

# Negative step, and the defaults that go with it.
print(s[::-1])
print(s[4:1:-1])
print(s[::-2])

# Out-of-range bounds clamp; they do not raise.
print(s[1:100], s[-2:], s[-100:3], s[10:])
print(s[3:3], s[5:1])

# Bounds computed at runtime, not folded constants.
for i in range(3):
    print(s[i:i + 2])

# Inside a function, so the result crosses a frame boundary and the region
# that tracks it releases the right thing -- a fresh heap string now, when
# this used to be whatever row 0 of the list table held.
def tail_of(text, start):
    return text[start:]

print(tail_of(s, 2), tail_of("runtime", 3))

# Slicing inside a loop inside a function allocates per iteration; each slice
# dies before the next, which is what the region tracking is for.
def heads(text):
    out = ""
    for i in range(1, len(text) + 1):
        out = text[:i]
    return out

print(heads(s))

# Characters, not bytes: three letters plus é is four characters and five
# bytes, so byte-based slicing would cut the é apart.
u = "café"
print(u[1:3], u[3], u[::-1], len(u))
print(u[2:], "naïve"[::2])
