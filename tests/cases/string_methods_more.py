# The str methods added for breadth: partition, rpartition, splitlines, rsplit
# and the four padding family, center/ljust/rjust/zfill.
#
# Padding is defined over *characters*, so the two-byte "é" counts as one:
# "é".ljust(3) is "é" plus two spaces, and "é".zfill(3) is "0é".

s = "a,b,c"
comma = ","

# partition / rpartition split on the first / last separator.
head, sep, tail = s.partition(comma)
print(head, sep, tail)
print("x:y:z".partition(":"))
print("a,b".partition(comma))
print("hello".partition(comma))
print("".partition(comma))
print(s.rpartition(comma))
print("a,b".rpartition(comma))
print("hello".rpartition(comma))
print("".rpartition(comma))
head, sep, tail = s.rpartition(comma)
print(head, sep, tail)
print(len(s.partition(comma)), len(s.rpartition(comma)))

# rsplit scans from the end, but the pieces read the same.
print(s.rsplit(comma))
print("a,,b".rsplit(comma))
print("aaa".rsplit("a"))
print("hello".rsplit(comma))
print("".rsplit(comma))
print(comma.join("a,,b,c".rsplit(comma)))
print(s.rsplit(comma)[0], s.rsplit(comma)[2])

# splitlines on the three terminators, with and without keepends.
print("a\nb".splitlines())
print("a\r\nb".splitlines())
print("a\rb".splitlines())
print("one\ntwo\nthree".splitlines())
print("a\nb".splitlines(True))
print("a\r\nb".splitlines(True))
print(len("a\nb\nc".splitlines()))
# A trailing terminator contributes no empty last line.
print("a\n".splitlines())
print("\na".splitlines())
print("\n".splitlines())
print("".splitlines())

# center / ljust / rjust, with the default space fill.
print("[", "hi".center(7), "]")
print("[", "hi".ljust(7), "]")
print("[", "hi".rjust(7), "]")
print("[", "abc".center(6), "]")
# Empty string, shorter than the width.
print("[", "".center(5), "]")
print("[", "".ljust(5), "]")
print("[", "".rjust(5), "]")
# Already longer than the width is a copy, not a truncation.
print("[", "longer-than-width".center(4), "]")
print("[", "longer-than-width".ljust(4), "]")
print("[", "longer-than-width".rjust(4), "]")
# An explicit one-character fill.
print("[", "abc".center(6, "-"), "]")
print("[", "abc".ljust(6, "-"), "]")
print("[", "abc".rjust(6, "*"), "]")
# Odd widths push the extra space to the right, as CPython's formulas do.
print("[", "ab".center(3), "]")
print("[", "ab".center(4), "]")

# zfill pads with zeros, after a leading sign.
print("42".zfill(5))
print("-42".zfill(6))
print("+42".zfill(6))
print("".zfill(4))
print("abcdef".zfill(3))
print("42".zfill(2))
print("3.14".zfill(8))
print("+".zfill(3))

# Non-ASCII pads by character, not byte.
e = "é"
print("[", e.ljust(3), "]")
print("[", e.rjust(3), "]")
print("[", e.center(3), "]")
print(e.zfill(3))
print("[", "aé".ljust(4), "]")
print("[", "aé".center(4), "]")
print("[", "café".center(8), "]")