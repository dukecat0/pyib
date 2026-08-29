# The cases an anchored substring scan gets wrong if its bounds are off.
#
# PERF.md finding 6: `in`, `count`, `index`, `replace`, `split`, `rsplit` and
# both `partition`s stopped testing every offset with a `memcmp` and now anchor
# the scan on the needle's first byte -- `memchr` forwards, a byte loop
# backwards. Everything below is a shape where the anchor hits and the rest of
# the needle does not, or where the hit sits at the very first or very last
# offset the scan visits. `string_contains.py` and `string_count_index.py` cover
# the ordinary spellings; this one covers the scan.
#
# `s.find(sub)` is deliberately absent: pyib has no bare `find` method, so the
# miss cases go through `in` and the hits through `index`, which is the same
# `pyib_str_find` underneath.


def anchors_everywhere():
    # Every position starts with 'a', so every position costs a compare and
    # only one completes. The worst case the anchor does not help with, and the
    # one an off-by-one in "how far may the scan start" loses first.
    print("aaab".index("aab"))
    print("aaab".count("aab"))
    print("aab" in "aaab")
    print("aaaab".index("ab"))
    print("aaaa".count("aa"))
    print("aaaa".replace("aa", "L"))
    print("aaaaa".replace("aa", "L"))


def hits_at_the_ends():
    # A hit at offset 0 and a hit at the last offset a needle of that length can
    # start at. Both are boundaries of the scan's range.
    print("bab".index("b"))
    print("bab".count("b"))
    print("bab".split("b"))
    print("bab".rsplit("b"))
    print("bab".partition("b"))
    print("bab".rpartition("b"))
    print("abc".index("c"))
    print("abc".index("a"))
    print("abc".replace("c", "Z"))
    print("abc".replace("a", "Z"))


def needle_too_long():
    # No offset can hold it, so the scan must not start at all.
    print("abc" in "ab")
    print("ab".count("abc"))
    print("ab".replace("abc", "Z"))
    print("ab".split("abc"))
    print("ab".rsplit("abc"))


def empty_needle():
    # Found at 0, matches len + 1 times, and `replace` leaves the string alone
    # -- pyib's documented divergence from CPython there, kept deliberately.
    print("abc".index(""))
    print("" in "abc")
    print("" in "")
    print("abc".count(""))


def repeated_separators():
    # `split` and `rsplit` must agree on the pieces, including the empty ones a
    # leading, trailing or doubled separator produces. rsplit scans from the
    # right, so it is the one that reverses its own answer.
    print("::a::b::".split("::"))
    print("::a::b::".rsplit("::"))
    print("a::b::c".split("::"))
    print("a::b::c".rsplit("::"))
    print("::a::b::".partition("::"))
    print("::a::b::".rpartition("::"))
    # A separator that overlaps itself: the non-overlapping step past a hit
    # must not skip the occurrence that follows it.
    print("aaaa".split("aa"))
    print("aaaa".rsplit("aa"))
    print("aaaaa".split("aa"))


def replace_runs():
    # The rebuild copies the run *between* two hits in one go now, so a subject
    # with no hits, one hit, and hits at both ends all exercise a different
    # branch of it.
    print("abcabcabc".replace("abc", "-"))
    print("abcabcabc".replace("b", "BB"))
    print("abcabcabc".replace("z", "-"))
    print("xabcx".replace("abc", ""))
    print("abc".replace("abc", "longer"))


def longer_subject():
    # Long enough that the anchored scan takes its inner loop more than once,
    # with the only hit at the very end -- the shape finding 6 was measured on.
    block = "abcdefghij" * 40
    hay = block + "needle_here"
    print(hay.index("needle_here"))
    print("needle_here" in hay)
    print(hay.count("needle_here"))
    print(len(hay.replace("needle_here", "X")))
    print(hay.rpartition("needle_here")[2])
    # A needle whose first byte is common in the block but which never
    # completes: every 'a' anchors and none of them matches.
    print("abz" in hay)
    print(hay.count("abz"))


anchors_everywhere()
hits_at_the_ends()
needle_too_long()
empty_needle()
repeated_separators()
replace_runs()
longer_subject()
