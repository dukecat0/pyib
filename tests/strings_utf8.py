# Byte-level correctness for non-ASCII text.
#
# The string table used to record a *character* count for compile-time
# constants while every operation in the runtime read that field as a *byte*
# count, so anything that copied or compared a non-ASCII constant sheared the
# last character in half: f"café{n}" came out as "caf\xc37". The field is bytes
# now, and len() counts characters from them.
#
# Deliberately absent, because they are still byte-based and would fail:
# subscripting (s[0]) and iterating (for c in s).
#
# Case mapping used to be listed here too and is not any more: .upper()/.lower()
# follow Unicode now. fuzz_case.py sweeps every code point against CPython;
# what is below are the shapes worth pinning in a fixed test.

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
