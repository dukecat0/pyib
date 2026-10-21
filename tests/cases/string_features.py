# Character offsets, reverse search, non-overlap counts and Python slice bounds.
subjects = ["", "abcabc", "aaaaa", "é🙂台é🙂", "a\0bé\0a", "e\u0301é"]
needles = ["", "a", "aa", "abc", "é", "🙂", "台", "\0", "missing"]
bounds = [None, -1152921504606846976, -9, -1, 0, 1, 3, 9, 1152921504606846976, False, True]
for subject in subjects:
    for needle in needles:
        print(subject.find(needle), subject.rfind(needle), subject.count(needle))
        for start in bounds:
            for end in bounds:
                print(subject.find(needle, start, end), subject.rfind(needle, start, end), subject.count(needle, start, end))
                try:
                    print(subject.index(needle, start, end))
                except ValueError as error:
                    print(error)
                try:
                    print(subject.rindex(needle, start, end))
                except ValueError as error:
                    print(error)

# Reverse SIMD boundaries, overlapping candidates and long Unicode prefixes.
for length in [127, 128, 129, 255, 256, 257]:
    for prefix in ["a", "é🙂"]:
        text = prefix * length + "aab" + prefix * 3 + "aab"
        print(("aab" + prefix * length).rfind("aab"))
        for needle in ["aab", "aa", "b", "missing", ""]:
            print(text.find(needle), text.rfind(needle), text.count(needle))
            print(text.find(needle, 3, -1), text.rfind(needle, 3, -1), text.count(needle, 3, -1))

# Casefold is distinct from lowercase: expansions, sigma and Cherokee.
for text in ["", "ASCII", "Straße", "ẞßİı", "ΣίσυφοςΣςσ", "ﬃﬀ", "Ꭰꭰ", "台北🙂", "A\0Z"]:
    print(repr(text.casefold()), text.casefold().casefold() == text.casefold())

# XID is stricter than alphabetic and admits combining marks only after a start.
for text in ["", "_", "__name__", "class", "False", "x0", "0x", "café", "台北", "e\u0301", "\u0301e", "℘", "℮", "a·b", "a²", "a\u200cb", "a\u200db", "a b", "a\0b", "🙂", "𐐀", "Ａ", "ﬃ"]:
    print(repr(text), text.isidentifier(), str(text.isidentifier()))

# Tab stops count code points; only CR and LF reset the column.
for text in ["", "no tabs", "\t", "a\tb\t", "é\t🙂\t", "e\u0301\t", "ab\t\rX\tY\nZ\t", "ab\v\t\f\t", "a\0\tb"]:
    print(repr(text.expandtabs()), repr(text.expandtabs(tabsize=4)))
    for size in [-2147483648, -8, -1, 0, 1, 2, 4, 8, 16, False, True]:
        print(repr(text.expandtabs(size)))
print("abc".expandtabs(2147483647))
for size in [-1152921504606846976, 2147483648, 1152921504606846976]:
    try:
        print("\t".expandtabs(size))
    except OverflowError as error:
        print(error)

# Bad arguments must raise before accessing a string handle or converting an int.
try:
    print("text".find(3))
except TypeError:
    print("find needle type error")
try:
    print("text".rfind("t", 1.5))
except TypeError:
    print("search bound type error")
try:
    print("text".count("t", 0, "4"))
except TypeError:
    print("count bound type error")
try:
    print("text".expandtabs(2.5))
except TypeError:
    print("tabsize type error")
try:
    print("text".expandtabs(None))
except TypeError:
    print("tabsize None error")

# New allocations survive their input's lifetime and repeated collections.
retained = []
for i in range(12000):
    text = "STRASSE" + str(i)
    folded = text.casefold()
    expanded = (folded + "\tx").expandtabs(4)
    if i % 3000 == 0:
        retained.append(folded)
        retained.append(expanded)
print(retained)

# Strings and lists sharing count/index still dispatch by receiver type.
def first_and_count(value, needle):
    print(value.index(needle), value.count(needle))
first_and_count("é🙂é", "🙂")
first_and_count([3, 1, 3], 3)
