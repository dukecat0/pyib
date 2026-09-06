# find / rfind / index / rindex / removeprefix / removesuffix, against CPython.
#
# The offset methods answer in *characters*. That is not a style choice: len()
# counts characters and subscripting indexes them, so `s[s.index(sub)]` has to
# land on `sub`. It did not for any non-ASCII subject -- "café café".index(" ")
# answered 5 where CPython answers 4, because the scan's byte offset was
# returned as-is, and the two halves of one program disagreed about what an
# offset meant. Every non-ASCII case below would pass with the bug present if
# it only checked ASCII, which is why the round-trip is checked too.

subjects = [
    "hello world hello", "aaa", "", "abc", "banana", "  x  ",
    "café café", "日本語text", "αβγαβγ", "🙂a🙂", "ǅǅ",
]
needles = ["hello", "a", "", "z", "an", "é", " ", "abc", "o w", "本", "🙂", "ǅ"]

for s in subjects:
    for n in needles:
        print(repr(s), repr(n), s.find(n), s.rfind(n),
              repr(s.removeprefix(n)), repr(s.removesuffix(n)))

# The round trip: an offset the program can actually use.
for s in subjects:
    for n in needles:
        at = s.find(n)
        if at >= 0 and n:
            print(repr(s), repr(n), at, repr(s[at]), s[at] == n[0])
        last = s.rfind(n)
        if last >= 0 and n:
            print(repr(s), repr(n), last, repr(s[last]), s[last] == n[0])

# index / rindex agree with find / rfind wherever there is a hit.
for s in subjects:
    for n in needles:
        if s.find(n) >= 0:
            print(repr(s), repr(n), s.index(n), s.rindex(n),
                  s.index(n) == s.find(n), s.rindex(n) == s.rfind(n))

# The empty needle, which every one of these has an opinion about.
for s in subjects:
    print(repr(s), s.find(""), s.rfind(""), s.index(""), s.rindex(""), len(s))
