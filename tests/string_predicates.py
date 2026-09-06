# The `str.is*()` family, against CPython.
#
# `tests/fuzz_case.py` sweeps every code point; this pins the shapes where the
# rule is about the *string* rather than its characters, which a per-character
# sweep cannot reach:
#
#   * the empty string, where `isascii` and `isprintable` are true and the
#     other nine are false -- the "at least one character" half of the rule,
#     and the easiest half to lose to an obvious loop;
#   * `islower`/`isupper`, which ask about *cased* characters only, so "a1" is
#     lower and "1" is neither;
#   * a titlecase letter, which is cased and of neither case, so it makes both
#     false and is the reason they cannot be written as "cased, halved";
#   * `istitle`, whose rule runs over neighbours.
#
# `isidentifier` reads two properties rather than one -- what can start an
# identifier, and what can continue one -- so it is the one predicate whose
# rule runs over position. Both properties are derived from CPython exactly
# (a one-character probe and a two-character one), which is what makes it a
# derivation rather than the approximation that would have been worth
# refusing.

xs = [
    "", " ", "  \t\n", "\x0b\x0c\r",
    "abc", "ABC", "Abc", "abc def", "Abc Def", "ABC DEF",
    "a1", "A1", "1", "123", "12.3", "1a", "3rd", "3RD",
    "O'Brien", "o'brien", "Hello World", "hello world", "MiXeD",
    "café", "CAFÉ", "Café",
    "Ǆ", "ǅ", "ǆ", "ǅa", "aǅ", "ǅǅ",
    "²", "½", "٦", "ß", "İ", "ı",
    "Σ", "ς", "αβ", "א", "̀", "à",
    "\x7f", " ", " ", "\U00010400", "\U00010428", "\U0001e921",
    "_", "__", "a_b", " ",
]

for x in xs:
    print(
        repr(x),
        x.isalpha(), x.isdecimal(), x.isdigit(), x.isnumeric(), x.isalnum(),
        x.isspace(), x.islower(), x.isupper(), x.istitle(), x.isascii(),
        x.isprintable(),
    )

# The case methods land on the same table, so they are checked beside them.
for x in xs:
    print(repr(x.title()), repr(x.capitalize()), repr(x.swapcase()))

# casefold is not lower. 297 code points differ -- "ß" folds to "ss" where it
# lowercases to itself -- and the one that shapes the implementation is the
# final sigma: "ς" folds to "σ" unconditionally, where lowercasing decides by
# position in the word. Folding is context-free, which is what makes two
# strings that fold alike caseless-equal.
for x in ["Straße", "STRASSE", "ß", "ẞ", "ΣΊΣΥΦΟΣ", "ΟΔΥΣΣΕΥΣ", "σ", "ς", "Σ",
          "ﬁle", "µ", "ϴ", "İ", "ǅ", "Hello", ""]:
    print(repr(x), repr(x.casefold()), repr(x.lower()), x.casefold() == x.lower())
print("Straße".casefold() == "STRASSE".casefold())
print("ΣΊΣΥΦΟΣ".casefold() == "σίσυφος".casefold())

# expandtabs measures the column in characters and from the last line break,
# not from the start of the string; a tabsize of 0 deletes tabs outright.
for t in ["a\tb", "\t", "ab\tc", "abcdefgh\tx", "a\tb\tc", "", "no tabs",
          "one\ttwo\nthree\tfour", "α\tβ", "café\tx", "a\r\tb", "\t\t"]:
    print(repr(t), repr(t.expandtabs()), repr(t.expandtabs(0)), repr(t.expandtabs(1)),
          repr(t.expandtabs(4)))

for x in ["x", "_", "_x", "x_", "__init__", "", "1", "1a", "a1", "a b", "a-b",
          "a.b", "class", "café", "Ünicode", "日本語", "α", "α1", "٦", "a٦",
          "x²", "²x", " x", "x ", "̀", "à", "𐐨", "a𐐨", "𝟏", "a𝟏"]:
    print(repr(x), x.isidentifier())
