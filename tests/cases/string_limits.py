# Split and replace limits, keyword binding and Unicode character boundaries.
subjects = ["", " ", "\t\r\n", " a b  c ", "aaabaaa", "a..b....c..", "é🙂é🙂", " e\u0301\u2003🙂\u00a0台 ", "a\x1cb\x1dc\x1ed\x1fe", "a\0b\0", "a\u0085b\u2028c\u2029d\u3000e", "a\u200bb\ufeffc"]
separators = [None, " ", "a", "aa", "..", "é", "🙂", "\0", ""]
limits = [-1152921504606846976, -3, -1, 0, 1, 2, 3, 8, 1152921504606846976, False, True]
for text in subjects:
    print(text.split(), text.rsplit(), text.split(None), text.rsplit(None))
    for limit in limits:
        print(text.split(maxsplit=limit), text.rsplit(maxsplit=limit))
        for separator in separators:
            try:
                print(text.split(separator, limit), text.rsplit(separator, limit))
                print(text.split(sep=separator, maxsplit=limit), text.rsplit(maxsplit=limit, sep=separator))
            except ValueError as error:
                print(error)
    for old in ["", "a", "aa", "..", "é", "🙂", "\0", "missing"]:
        for replacement in ["", "X", "ß🙂", "\0"]:
            print(repr(text.replace(old, replacement)))
            for limit in limits:
                print(repr(text.replace(old, replacement, limit)))

# Long scans, overlaps and reverse-boundary vector paths.
for length in [127, 128, 129, 255, 256, 257]:
    text = "aba" + "a" * length + "aba"
    for limit in [0, 1, 2, 3, -1]:
        print(text.split("aba", limit), text.rsplit("aba", limit))
        print(repr(text.replace("aa", "🙂", limit)))

# New call forms work across function boundaries and preserve fresh storage.
def words(text, separator, limit):
    return text.split(separator, limit), text.rsplit(separator, limit)
print(words(" a b c ", None, 1))
print(words("a🙂b🙂c", "🙂", 1))
retained = []
for i in range(12000):
    text = "é" + str(i) + "🙂z"
    result = text.replace("", "-", 2)
    if i % 3000 == 0:
        retained.append(result)
        retained.append(text.split("🙂", 1))
        retained.append(text.rsplit(None, 0))
print(retained)

try:
    print("a".split(4))
except TypeError:
    print("separator type error")
try:
    print("a b".split(None, 1.5))
except TypeError:
    print("split limit type error")
try:
    print("a b".rsplit(maxsplit=None))
except TypeError:
    print("rsplit limit type error")
try:
    print("abc".replace("a", "b", 1.5))
except TypeError:
    print("replace limit type error")
try:
    print("abc".replace(None, "b"))
except TypeError:
    print("replace argument type error")
