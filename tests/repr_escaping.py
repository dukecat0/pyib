# repr() escaping inside containers.
#
# `print(xs)` renders each element with repr(), and pyib must escape exactly
# what CPython escapes -- a backslash, a control character, or the enclosing
# quote -- or a list of strings prints something that cannot be read back. A
# bare `print(s)` is str(), not repr(), and always wrote the bytes as they are;
# this pins only the container path. See worklist.md Task 2.

# The five shapes that motivated this: newline, backslash, a single quote (which
# flips the enclosing quote to double), a double quote (kept), and a tab.
print(["a\nb", "c\\d", "e'f", 'g"h', "i\tj"])

# A dict renders its keys and values through the same path.
print({"k": "a\nb", 'q': 'e"f'})

# Only the enclosing quote is escaped: a single-quoted string keeps its double
# quotes, a double-quoted one keeps its single quotes.
print(['g"h', "e'f", "both'\""])

# Other control bytes become \xNN: carriage return, bell, escape, DEL.
print(["a\rb", "a\x07b", "a\x1bb", "a\x7fb"])

# Bytes at or above 0x80 are UTF-8 continuation bytes and pass through.
print(["héllo", "naïve", "日本語"])

# A Path reaches the same string printer, wrapped in PosixPath(...).
from pathlib import Path
print([Path("/a\nb"), Path("c\\d")])

# Nested containers recurse, so a string three levels down is still escaped.
print([[["x\ny"]]])

# A bare print is str(), not repr(): it writes the bytes as they are.
print("a\nb")
