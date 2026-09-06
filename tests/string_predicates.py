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
#   * `isidentifier`, the twelfth, which is a grammar rather than a character
#     class: its answer depends on a character's *position*, so "a1" is an
#     identifier and "1a" is not out of the same two characters. Swept over
#     every code point in both positions by `tests/fuzz_identifier.py`; what
#     the rows below add is the ordering, the underscore, and the keywords --
#     which are identifiers by this method, since it asks about spelling and
#     not about meaning.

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
        x.isprintable(), x.isidentifier(),
    )

# The case methods land on the same table, so they are checked beside them.
for x in xs:
    print(repr(x.title()), repr(x.capitalize()), repr(x.swapcase()))
