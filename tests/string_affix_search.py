# removeprefix/removesuffix, rfind/rindex and expandtabs, against CPython.
#
# The cases that are not obvious, and are here because they are the ones a
# reimplementation gets wrong:
#
#   * an empty affix and an empty needle -- `"abc".rfind("")` is 3, the length,
#     not 2 and not -1;
#   * an affix that does not match, which must still come back as a string
#     rather than as whatever the no-match arm had lying around;
#   * an affix longer than the subject, where the length check is the only
#     thing standing between the search and a read past the end;
#   * `rfind` against `find` where the two answers differ, which is the whole
#     point of having both;
#   * expandtabs' column being in *characters*: the tab after a two-byte
#     character has to land where CPython puts it, and the byte count would put
#     it a column further along.


def show(label, value):
    print(label, repr(value))


s = "hello world"

show("removeprefix hit    ", s.removeprefix("hello "))
show("removeprefix miss   ", s.removeprefix("xyz"))
show("removeprefix empty  ", s.removeprefix(""))
show("removeprefix whole  ", s.removeprefix("hello world"))
show("removeprefix longer ", s.removeprefix("hello world and then some"))
show("removeprefix of empty", "".removeprefix("a"))

show("removesuffix hit    ", s.removesuffix(" world"))
show("removesuffix miss   ", s.removesuffix("xyz"))
show("removesuffix empty  ", s.removesuffix(""))
show("removesuffix whole  ", s.removesuffix("hello world"))
show("removesuffix longer ", s.removesuffix("say hello world"))
show("removesuffix of empty", "".removesuffix("a"))

# The affix is only stripped from the end it names.
show("prefix is not suffix", "abcabc".removeprefix("abc"))
show("suffix is not prefix", "abcabc".removesuffix("abc"))

print("rfind hit           ", s.rfind("o"))
print("rfind first for cmp ", s.find("o"))
print("rfind multi-byte sub", s.rfind("l"))
print("rfind miss          ", s.rfind("z"))
print("rfind empty         ", s.rfind(""))
print("rfind empty in empty", "".rfind(""))
print("rfind whole         ", s.rfind("hello world"))
print("rfind longer        ", s.rfind("hello world and more"))
print("rfind at end        ", "abcabc".rfind("abc"))
print("rfind overlapping   ", "aaaa".rfind("aa"))
print("rfind in empty      ", "".rfind("a"))

print("rindex hit          ", s.rindex("o"))
print("rindex empty        ", s.rindex(""))
print("rindex at end       ", "abcabc".rindex("abc"))

# rindex raises where rfind reports; the message is CPython's.
try:
    "abc".rindex("z")
    print("rindex missing      ", "no raise")
except ValueError as exc:
    print("rindex missing      ", str(exc))

show("expandtabs default  ", "a\tb".expandtabs())
show("expandtabs 4        ", "a\tb".expandtabs(4))
show("expandtabs 1        ", "a\tb".expandtabs(1))
show("expandtabs 2        ", "ab\tc".expandtabs(2))
show("expandtabs 0        ", "a\tb".expandtabs(0))
show("expandtabs negative ", "a\tb".expandtabs(-3))
show("expandtabs no tabs  ", "abc".expandtabs(4))
show("expandtabs empty    ", "".expandtabs(4))
show("expandtabs only tabs", "\t\t".expandtabs(4))
show("expandtabs at stop  ", "abcd\te".expandtabs(4))
show("expandtabs newline  ", "ab\tc\nd\te".expandtabs(4))
show("expandtabs carriage ", "ab\tc\rd\te".expandtabs(4))
show("expandtabs run      ", "a\t\tb".expandtabs(4))

# The column is characters, not bytes: the two-byte character before the tab
# advances the column by one, so the tab fills to the same stop the ASCII case
# above does.
show("expandtabs unicode  ", "é\tb".expandtabs(4))
show("expandtabs ascii cmp", "e\tb".expandtabs(4))
show("expandtabs 3-byte   ", "中\tb".expandtabs(4))

# Every offset a search reports is a *character* index, because that is what
# `len`, `s[i]` and every slice count. Answering in bytes made `s[s.index(sub)]`
# read a different character than the one that was found -- so these compare the
# offset against what indexing with it actually yields, which is the shape that
# would have caught it.
u = "éab中cd"
print("len                 ", len(u))
print("find after 2-byte   ", u.find("a"))
print("index after 2-byte  ", u.index("a"))
print("find after 3-byte   ", u.find("c"))
print("rfind after 3-byte  ", u.rfind("d"))
print("rindex after 3-byte ", u.rindex("d"))
show("indexing the offset ", u[u.index("a")])
show("indexing rfind      ", u[u.rfind("d")])
show("indexing find 3-byte", u[u.find("c")])
print("find multi-byte sub ", u.find("中"))
show("indexing that       ", u[u.find("中")])
print("find miss unicode   ", u.find("z"))
print("rfind empty unicode ", u.rfind(""))

# The same for the affix pair, whose result is a string rather than an offset.
show("removeprefix unicode", u.removeprefix("é"))
show("removesuffix unicode", u.removesuffix("cd"))
show("removeprefix partial", u.removeprefix("éab中"))
