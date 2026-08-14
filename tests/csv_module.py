# The `csv` module: writing a file, reading it back, and the quoting rules in
# between.
#
# `csv.reader` here returns the rows already parsed rather than a lazy iterator,
# so `for row in csv.reader(f)` and `list(csv.reader(f))` behave exactly as in
# CPython while `next(reader)` and `reader.line_num` are absent. Everything
# below sticks to the first shape, which is what nearly all csv code uses.
#
# The interesting half is the round trip: a field containing the delimiter, a
# quote, or a newline has to come back out of the file identical to what went
# in, and that is what the quoting rules exist for. A writer that quoted too
# little and a reader that unquoted too much would agree with each other and
# disagree with every other CSV tool, so each case here is written by pyib and
# read by pyib *and* the pair is diffed against CPython doing the same.
#
# Idempotent and self-creating: `"w"` truncates, so a second run starts over.

import csv
from pathlib import Path

root = Path("/tmp/pyib_csv_test")
root.mkdir(parents=True, exist_ok=True)
target = root / "data.csv"

rows = [
    ["plain", "nothing odd", "1"],
    ["comma", "a,b", "2"],
    ["quote", 'he said "hi"', "3"],
    ["both", 'x,"y"', "4"],
    ["newline", "one\ntwo", "5"],
    ["empty", "", "6"],
    ["spaces", "  padded  ", "7"],
]

with target.open("w") as handle:
    writer = csv.writer(handle)
    writer.writerow(["name", "note", "n"])
    writer.writerows(rows)

# Read it back. The newline in a field survives the round trip and prints
# escaped, exactly as CPython prints it -- the repr() escaping in runtime/print.c
# is what lets this print the field directly rather than swapping the newline
# for a pipe first.
with target.open() as handle:
    for row in csv.reader(handle):
        print(row)

# The same rows, compared rather than printed: the round trip is exact.
with target.open() as handle:
    back = list(csv.reader(handle))
print(back[1:] == rows)
print(len(back))

# A non-comma delimiter, by keyword: `delimiter=";"`. Written by a writer and
# read back by a reader, both carrying the same keyword, so a field may contain
# a comma without being split and the two halves agree. CPython's `delimiter`
# must be a one-character string; pyib models that one keyword and refuses the
# rest of `fmtparams`. (The writer is its own name so the compile-time delimiter
# is resolvable -- see `csv_delimiters` in ir_codegen.rs.)
semi = root / "semi.csv"
with semi.open("w") as handle:
    semi_writer = csv.writer(handle, delimiter=";")
    semi_writer.writerow(["name", "note"])
    semi_writer.writerow(["a,b", "x;y"])
with semi.open() as handle:
    for row in csv.reader(handle, delimiter=";"):
        print(row)
print(list(csv.reader(["a;b", "c;d"], delimiter=";")))
print(list(csv.DictReader(["k;v", "1;2"], delimiter=";")))

# A reader over a list of lines rather than a file. CPython accepts any iterable
# of strings, and a line that already carries its terminator must not produce a
# blank row.
print(list(csv.reader(["a,b", "c,d"])))
print(list(csv.reader(["a,b\n", "c,d\n"])))

# The rules that surprise people, each written out so a change to the parser has
# to admit which one it broke.
#
# A blank line is a row with *no* fields, not a row with one empty field.
print(list(csv.reader(["a", "", "b"])))
# But a lone delimiter is two empty fields.
print(list(csv.reader([","])))
# And a single empty field is written as `""` so it does not read back as a
# blank line -- the one case where the writer quotes something harmless. Checked
# by reading it back rather than by comparing the file's bytes: CPython opens in
# text mode and translates the `\r\n` a csv writer emits, where pyib reads the
# bytes as they are, so the raw contents legitimately differ.
single = root / "single.csv"
with single.open("w") as handle:
    csv.writer(handle).writerow([""])
print(list(csv.reader(single.open())))

# A quoted field containing a doubled quote is one quote.
print(list(csv.reader(['"a""b",c'])))
# A quote inside an *unquoted* field is an ordinary character.
print(list(csv.reader(['a"b,c'])))
# A trailing newline ends the last record rather than starting an empty one.
print(list(csv.reader(["x,y\n"])))

# Non-string values go through `str()` on the way out, and `None` becomes the
# empty string rather than "None".
mixed = root / "mixed.csv"
with mixed.open("w") as handle:
    csv.writer(handle).writerow(["n", 42, None, True])
print(list(csv.reader(mixed.open())))

# `DictReader` keys each row by the header row.
with target.open() as handle:
    people = list(csv.DictReader(handle))
print(len(people))
print(people[0]["name"], people[0]["n"])
print(people[1]["note"])

# `DictWriter` writes them back in field order, whatever order the mapping was
# built in.
out = root / "dict.csv"
with out.open("w") as handle:
    writer = csv.DictWriter(handle, ["a", "b", "c"])
    writer.writeheader()
    writer.writerow({"b": "two", "a": "one", "c": "three"})
    # A key the mapping does not carry is written as the empty string, which is
    # `restval`'s default.
    writer.writerow({"a": "solo"})

with out.open() as handle:
    print(list(csv.reader(handle)))

# The quoting constants are the module's documented values.
print(csv.QUOTE_MINIMAL, csv.QUOTE_ALL, csv.QUOTE_NONNUMERIC, csv.QUOTE_NONE)
