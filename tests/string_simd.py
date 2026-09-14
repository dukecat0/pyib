# Block boundaries for the ARM64 string paths, compared with CPython by
# run_compare.py. This also runs on other architectures to pin the same
# semantics for the portable paths. No timing assertions.


def check(s):
    s = str(s)
    # Count twice to exercise both the initial UTF-8 scan and its cache.
    print(len(s), len(s), s.isascii(), s.isprintable())
    print(s.isalpha(), s.isdecimal(), s.isdigit(), s.isnumeric(), s.isalnum())
    print(s.isspace(), s.islower(), s.isupper(), s.istitle())
    print(repr(s.upper()), repr(s.lower()))


# Short paths, full vectors, scalar tails, and both sides of the 255-vector
# byte-accumulator drain. ASCII is the maximum count in every lane.
for n in [0, 1, 7, 8, 12, 15, 16, 17, 30, 31, 32, 33, 63, 64, 65,
          127, 128, 129, 4079, 4080, 4081, 4095, 4096, 4097, 8159, 8160, 8161]:
    for atom in ["a", "Z", "1", "A!b ", " \t\x1c", "é", "aé水🙂"]:
        check(atom * n)

# Every ASCII byte, including NUL, DEL and Python's extra whitespace 1C..1F.
# Each byte is tested alone, in full homogeneous blocks, and as the only
# violation/case transition at the first or last lane of a block or tail.
for value in range(128):
    byte = chr(value)
    check(byte)
    check(byte * 32)
    for at in [0, 15, 16, 17, 31, 32, 47, 48, 63, 64]:
        check("a" * at + byte + "a" * (64 - at))
        check(" " * at + byte + " " * (64 - at))

# A non-ASCII block must return to the Unicode walker with the right state:
# cased characters seen earlier, a word spanning the boundary, a titlecase
# letter that is neither upper nor lower, and context-dependent final sigma.
for at in [0, 1, 14, 15, 16, 17, 30, 31, 32, 33, 47, 48, 63, 64, 65]:
    for ch in ["é", "É", "Σ", "ǅ", "ß", "İ", "²", "٦", "½", "\u0301", "\u00a0", "🙂"]:
        check("a" * at + ch + "z")
        check(" " * at + ch)
        check("A" + "b" * at + ch + "a")
        check("A" + "b" * at + ch + "A")
    check(("Ab " * at) + "Word")
    check(("Ab " * at) + "word")


def reverse(s, sep):
    s = str(s)
    sep = str(sep)
    print(repr(s.rpartition(sep)), repr(s.rsplit(sep)))


# Every lane in several reverse blocks, including the four scalar probes at
# the right edge. Two matches require the last one to win; rsplit then passes
# a smaller 'before' bound back into the same scanner.
for n in range(81):
    for sep in [",", "::", "aba", "é", "\x00", "x" * 33 + "y"]:
        reverse("x" * n, sep)
        reverse(sep + "x" * n, sep)
        reverse("x" * n + sep, sep)
        reverse("x" * n + sep + "x" * 64, sep)
        reverse("x" * 64 + sep + "x" * n + sep + "x" * 64, sep)

# Overlapping matches, false first/last-byte anchors, and needles longer than
# the haystack or longer than a vector. No empty separators: their existing
# error behavior is a separate contract, not part of this scan change.
for n in [0, 1, 15, 16, 17, 31, 32, 33, 64, 127, 128, 129, 130,
          143, 144, 145, 160, 1024]:
    for sep in ["a", "aa", "aaa", "aba", "ab", "a" * 32 + "b", "a" * 65]:
        reverse("a" * n, sep)
        reverse("a" * n + "b", sep)
        reverse("a" * n + "aba" + "a" * n, sep)
