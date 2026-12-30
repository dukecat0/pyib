import re

# re.VERBOSE / re.X
pat = re.compile(r"""
    (\d+)       # digits
    \s+         # whitespace
    ([a-z]+)    # word
""", re.VERBOSE)
m = pat.search("abc 42 hello!")
print(m.group(1), m.group(2))

# escaped whitespace and hash outside class, literal space and hash inside class
pat2 = re.compile(r"a\ b\#[ #]+c", re.X)
print(bool(pat2.fullmatch("a b# # c")))
print(bool(pat2.fullmatch("ab#c")))

# multiline comment + class starting with ]
pat3 = re.compile(r"""
    []a]  # literal ] or a
    +     # one or more
""", re.VERBOSE)
print(bool(pat3.fullmatch("a]a")))
print(bool(pat3.fullmatch("b")))
