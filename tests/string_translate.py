# str.translate and str.maketrans, against CPython.
#
# The table is keyed by *ordinal*, and a value may be one of three things: a
# number (the replacement's ordinal), a string (inserted whole, so one character
# can become several or none), or None (the character is dropped). A character
# the table has no entry for is copied through. Those four outcomes are what
# most of this file is checking, in each of the shapes that can produce them.
#
# The cases here that are not obvious:
#
#   * the three-argument maketrans applies its deletions *after* its pairing, so
#     a character named in both `y` and `z` is deleted rather than replaced;
#   * maketrans pairs *characters*, not bytes, so a non-ASCII argument is one
#     pair and not two;
#   * the one-argument form's whole job is normalising single-character string
#     keys to ordinals -- `{"a": "b"}` is not a table translate can use and
#     `{97: "b"}` is;
#   * a program whose only dict comes from maketrans still needs the dict
#     tables, which is a compile-time question rather than a runtime one.


def show(value):
    print(repr(value))


# A table written by hand, which is what translate actually consumes.
show("abc".translate({97: 98}))
show("abc".translate({97: "xy"}))
show("abc".translate({97: None}))
show("abc".translate({97: ""}))
show("abc".translate({}))
show("".translate({97: 98}))
show("aaa".translate({97: "bb"}))
show("abc".translate({98: 66, 99: 67}))

# Ordinals above ASCII, in the subject and in the replacement.
show("café".translate({233: 101}))
show("abc".translate({97: 233}))
show("中文".translate({0x4E2D: "zh"}))

# maketrans: two arguments, three arguments, and the dict form.
show("abc".translate(str.maketrans("ab", "xy")))
show("hello world".translate(str.maketrans("lo", "01")))
show("abcdef".translate(str.maketrans("ab", "xy", "cd")))
show("abc".translate(str.maketrans({"a": "X"})))
show("abc".translate(str.maketrans({97: "X"})))
show("abc".translate(str.maketrans({"a": None})))
show("abc".translate(str.maketrans({"a": 98})))
show("abc".translate(str.maketrans("", "")))

# Deletion wins over replacement for a character named in both.
show("aaa".translate(str.maketrans("a", "b", "a")))

# maketrans pairs characters, so this is one pair and not two.
show("café".translate(str.maketrans("é", "e")))

# The table is an ordinary value: built once, used twice.
table = str.maketrans("abc", "xyz")
show("cab".translate(table))
show("zzz".translate(table))
print(table)

# A round trip, which is what the pair is usually for.
encode = str.maketrans("aeiou", "12345")
decode = str.maketrans("12345", "aeiou")
show("the quick brown fox".translate(encode))
show("the quick brown fox".translate(encode).translate(decode))
