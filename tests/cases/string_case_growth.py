"""Case mapping in one pass: the output buffer starts at the input's size and
grows when expansions make the result longer, possibly several times over.
Final sigma needs context carried across ASCII and non-ASCII characters
alike, and ASCII characters inside a mostly non-ASCII string take a shortcut
that must agree with the tables."""

for n in [1, 5, 16, 17, 100, 5000]:
    # U+0390 uppercases to three code points: 2 bytes become 6.
    s = "ΐ" * n
    up = s.upper()
    print(n, len(up), len(up.encode()), up[:6] == "Ϊ́" * 2)
    # ß doubles in characters but not in bytes; ŉ grows 2 -> 3 bytes.
    print(len(("ß" * n).upper()), len(("ŉx" * n).upper().encode()))
    # A mix whose growth lands partway through.
    mixed = ("ab" * n) + ("ΐß" * n) + "tail"
    print(len(mixed.upper()), mixed.upper()[-8:])

# Lowercase İ expands too (one code point to two).
print(len(("İ" * 3000).lower()), ("İA" * 2).lower())

# Final sigma across ASCII context: a word ends at ASCII punctuation or space,
# and ASCII apostrophes and periods are case-ignorable.
for word in ["ΟΔΟΣ", "ΟΔΟΣ.", "ΟΔΟΣ ΚΑΙ", "A'Σ", "AΣ'", "Σ", "ΣA", "A.Σ.b",
             "abcΣ", "abc Σ", "ΟΔΟΣ" * 50, "x" * 40 + "ΑΣ" + "é"]:
    print(word.lower()[-12:])

# ASCII inside non-ASCII strings, both directions, all ASCII bytes.
everything = "".join(chr(c) for c in range(128)) + "é"
print(everything.upper() == everything.upper(), repr(everything.upper()[60:100]))
print(repr(everything.lower()[60:100]))
print("Straße Ünïcödé".upper(), "ŞEHİR".lower(), "ǅungla".upper(), "ǅungla".lower())
