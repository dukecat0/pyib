# `re`, over the Thompson NFA in runtime/regex.c.
#
# The engine is a Pike VM rather than a backtracker, so the thing to check is
# not that it finds *a* match but that it finds CPython's. A simulation that
# advances every alternative at once naturally reports the *longest* one, and
# Python reports the *first* -- `a|ab` is `a`, not `ab`. Every case below is one
# where the two could differ:
#
#   * alternation order, and the same question inside a group and a repeat
#   * greedy against lazy quantifiers, and bounded `{m,n}`
#   * empty matches, which decide how many answers `findall` and `sub` give
#   * groups that did not take part, which are `None` rather than ""
#   * `findall`'s three shapes: no groups, one group, several
#   * `split` keeping its groups, and splitting on an empty match since 3.7
#   * the flags, including two at once
#   * anchors and word boundaries, which are the ops that consume nothing
#
# What is deliberately not here: printing a match object. CPython renders it as
# `<re.Match object; span=(0, 3), match='abc'>` and pyib does not, so the tests
# read values out of it instead -- DESIGN.md#standard-library's rule about printing nothing whose
# formatting pyib does not match.

import re

# ---- alternation is leftmost-first, not leftmost-longest
print(re.search("a|ab", "abc").group(0))
print(re.search("ab|a", "abc").group(0))
print(re.search("(foo|foobar)", "foobar").group(1))

# ---- quantifiers
print(re.search("a*", "aaab").group(0))
print(re.search("a*?b", "aaab").group(0))
print(re.search("x+?", "xxx").group(0))
print(re.search("a{2,3}", "aaaa").group(0))
print(re.search("a{2,3}?", "aaaa").group(0))
print(re.search(r"\d{2,}", "x12345").group(0))
print(re.search("colou?r", "my color here").group(0))
print(re.search("(ab)+", "ababab").group(0), re.search("(ab)+", "ababab").group(1))

# ---- character classes
print(re.search("[a-c]+", "zzabcz").group(0))
print(re.search("[^a-c]+", "abcxyz").group(0))
print(re.search("[]]", "a]b").group(0))
print(re.search("[a-]", "x-y").group(0))
print(re.search(r"[\d.]+", "v1.2.3!").group(0))
print(re.findall(r"[\w]+", "one two_three 4"))

# ---- anchors and boundaries, which consume nothing
print(re.match("^b", "abc"))
print(re.search("^a", "abc").group(0))
print(re.search("c$", "abc").group(0))
print(re.search(r"\bword\b", "a word here").group(0))
print(re.search(r"\Bord\b", "a word here").group(0))
print(re.search(r"\Aab", "abc").group(0))
print(re.findall(r"^\w+", "one\ntwo", re.M))

# ---- the three entry points
print(re.match("bc", "abc"))
print(re.match("ab", "abc").group(0))
print(re.fullmatch("ab", "abc"))
print(re.fullmatch("abc", "abc").group(0))
print(re.search("nope", "abc"))

# ---- groups, named and unnamed, and ones that did not take part
m = re.search(r"(\w+)@(\w+)", "mail bob@host now")
print(m.group(0), m.group(1), m.group(2))
print(m.groups())
print(m.start(), m.end(), m.span())
print(m.start(1), m.end(1), m.span(2))

named = re.search(r"(?P<user>\w+)@(?P<host>\w+)", "bob@host")
print(named.group("user"), named.group("host"))
print(named.group(1), named.groups())

optional = re.search(r"(a)(b)?c", "ac")
print(optional.group(1), optional.group(2), optional.groups())

# ---- findall's three shapes
print(re.findall(r"\d+", "a1b22c333"))
print(re.findall("a*", "abc"))
print(re.findall(r"(\w)(\d)", "a1 b2"))
print(re.findall("(x)?y", "y"))

# ---- sub, subn and the replacement template
# Empty appends before the output buffer has been allocated must be harmless.
print(re.sub("a", "", "a"))
print(re.subn("a", "", "a"))
print(re.sub("", "", ""))
print(re.subn("", "", ""))
print(re.sub("(a)?b", r"\1", "b"))
print(re.sub("a", "", "ab"))
print(re.sub(r"\d+", "#", "a1b22c"))
print(re.sub("(a)(b)", r"\2\1", "xabx"))
print(re.sub(r"(?P<who>\w+)!", r"\g<who>?", "hi there!"))
print(re.sub("x", "-", "axbxc", count=1))
print(re.sub("", "-", "abc"))
print(re.subn(r"\d", "#", "a1b2"))
print(re.sub(r"(a)?b", r"[\1]", "b"))

# ---- split
print(re.split(",", "a,b,c"))
print(re.split("(,)", "a,b"))
print(re.split(",", "a,b,c", maxsplit=1))
print(re.split("x*", "abc"))
print(re.split(r"\s+", "one  two   three"))

# ---- escape
print(re.escape("a.b*c"))
print(re.escape("1+1=2"))
print(re.search(re.escape("a.c"), "xa.cx").group(0))

# ---- flags
print(re.search("HELLO", "say hello", re.I).group(0))
print(re.findall("[A-Z]+", "aBcD", re.IGNORECASE))
print(re.search("a.c", "a\nc"))
print(re.search("a.c", "a\nc", re.S).group(0))
print(re.findall("^.", "ab\ncd", re.M))
print(re.search("^HELLO$", "x\nhello\ny", re.I | re.M).group(0))

# ---- a compiled pattern, and its methods
p = re.compile(r"(\d+)-(\d+)")
print(p.search("range 10-20 here").groups())
print(p.match("10-20").group(0))
print(p.match("x10-20"))
print(p.fullmatch("10-20").group(0))
print(p.findall("1-2 and 30-40"))
print(p.sub(r"\2-\1", "10-20"))
print(p.subn(r"x", "1-2 3-4"))
print(re.compile(",").split("a,b,c"))

# ---- the reason for the algorithm
#
# A backtracker explores alternatives one at a time, so `(a|a)*b` against a run
# of `a`s with no `b` is exponential -- CPython does not finish this at forty.
# The simulation runs every alternative at once, so the answer is immediate; the
# count here is one CPython still returns from, since this file has to be a
# differential test rather than a demonstration.
print(re.search("(a|a)*b", "a" * 18))
print(re.search("(a|a)*b", "a" * 18 + "b").group(0))
