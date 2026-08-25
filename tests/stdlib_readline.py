# The `readline` module, against CPython.
#
# Named `stdlib_readline.py` deliberately: a file called `readline.py` here
# would shadow the stdlib module on CPython's side -- the script's own
# directory is `sys.path[0]` -- and the import would find the test itself.
#
# Only the parts whose answers are the same without a terminal are compared:
# history manipulation, completer registration and the delimiter round-trip.
# The interactive behaviour -- line editing, completion callbacks firing, the
# hooks -- needs a tty on both sides of the diff, which a test harness cannot
# be, so it is exercised by hand (or by `input()` under a pty) rather than
# here. CPython's *default* completer delims differ between backends, so only
# an explicit set/get pair is compared.
import readline

# `readline.backend` is 3.13+, and the suite diffs against 3.12 -- reading it
# here would fail CPython's own side. pyib provides it unconditionally.

# History: one-based reads, zero-based mutation, exactly as documented.
readline.add_history("alpha")
readline.add_history("beta")
print(readline.get_current_history_length())
print(readline.get_history_item(1))
print(readline.get_history_item(2))
print(readline.get_history_item(99) is None)

readline.replace_history_item(0, "ALPHA")
print(readline.get_history_item(1))

readline.remove_history_item(0)
print(readline.get_current_history_length())
print(readline.get_history_item(1))

readline.clear_history()
print(readline.get_current_history_length())

# The length limit: stored and reported back. -1 restores unlimited, which
# matters for whatever runs after this in a shared process.
readline.set_history_length(10)
print(readline.get_history_length())
readline.set_history_length(-1)
print(readline.get_history_length() == -1)

readline.set_auto_history(True)

# The completer: registered, then cleared both ways (`set_completer()` with no
# argument and with an explicit None do the same thing).
def completer(text, state):
    return None


readline.set_completer(completer)
print(readline.get_completer() is completer)
readline.set_completer(None)
print(readline.get_completer() is None)
readline.set_completer()
print(readline.get_completer() is None)

# Delimiters: an explicit round-trip rather than either backend's default.
readline.set_completer_delims(" \t")
print(readline.get_completer_delims())

# Configuration strings are accepted; nothing observable to print.
readline.parse_and_bind("set bell-style none")

# Not compared here:
#
# - `isinstance(x, int)`-style probes of the index getters -- a builtin type
#   name used as a *value* is not something the lowerer resolves yet (only
#   user classes work as isinstance's second argument), and the getters answer
#   0 without a terminal on both sides anyway.
# - `insert_text` + `get_line_buffer`, completion callbacks actually firing
#   during a read, the two hooks, and every `input()` behaviour -- these need
#   a terminal (or at least an initialised editor) on both sides of the diff.
