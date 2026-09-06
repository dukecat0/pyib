# Byte-level correctness for non-ASCII text.
#
# The string table used to record a *character* count for compile-time
# constants while every operation in the runtime read that field as a *byte*
# count, so anything that copied or compared a non-ASCII constant sheared the
# last character in half: f"café{n}" came out as "caf\xc37". The field is bytes
# now, and len() counts characters from them.
#
# Subscripting, iteration and case mapping were all listed here as byte-based
# and are not any more; what remains byte-based is the *representation*, so
# indexing a non-ASCII string is O(i) rather than O(1). fuzz_case.py sweeps
# every code point's case mapping against CPython; what is below are the shapes
# worth pinning in a fixed test.

n = 7
s = "café"

# len() is the one operation Python defines over characters.
print(s, len(s))
print(len("»"), len("aé"), len(""))

# Everything that copies bytes.
print(s + "!", len(s + "!"))
print(f"café{n}»", len(f"café{n}»"))
print("café%s»" % n)
print("[{}]".format(s))

# Everything that compares bytes.
print(s == "café", s == "cafe", s == "caf")
print("é" in s, "x" in s)
print(s.startswith("caf"), s.startswith("café"), s.endswith("é"))

# Splitting and rejoining has to round-trip.
parts = "a,é,b".split(",")
print(parts)
print("-".join(parts))
print("é".join(["1", "2"]))

# A multi-byte separator, and a multi-byte piece either side of it.
print("aé»bé»c".split("é»"))
print(s.replace("é", "e"))
print(s.strip("é"))

# Case mapping, including the two things a byte-wise implementation cannot do:
# map outside ASCII at all, and turn one code point into several.
print(s.upper(), s.lower())
print("ß".upper(), len("ß".upper()))
print("ΣΊΣΥΦΟΣ".lower(), "ﬁ".upper())
print("ЖУРНАЛ".lower(), "журнал".upper())
print("İ".lower() == "i̇")

# Folding is not lowercasing. `ß` is the case that says so on its own: it
# lowercases to itself and folds to `ss`, so the two answers differ for a
# character `.lower()` leaves alone. The last line is what the difference is
# *for* -- a caseless comparison that lowercasing gets wrong, since
# `"MASSE".lower()` is `masse` and `"maße".lower()` is `maße`.
print("ß".casefold(), "ß".lower())
print("ﬀ".casefold(), "Σ".casefold(), "ς".casefold())
print("MASSE".casefold() == "maße".casefold(), "MASSE".lower() == "maße".lower())

# Subscripting and iteration count characters, not bytes. "café»" is 5
# characters and 7 bytes, so a byte-based version disagrees on nearly all of it.
w = "café»"
print(len(w), w[0], w[3], w[4], w[-1], w[-2])
print([c for c in w])
print("".join([c for c in w]) == w)
print("日本語"[1], len("日本語"), [c for c in "日本語"])


# `yield from` drives the same iterator through a different path.
def each(t):
    yield from t


for c in each("aé»"):
    print("gen", c)

# The IndexError has to fire on the character range, not the byte range.
try:
    print(w[5])
except IndexError as e:
    print("IndexError", e)
try:
    print(w[-6])
except IndexError as e:
    print("IndexError", e)
