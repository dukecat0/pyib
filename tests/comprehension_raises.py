# A raise inside a comprehension inside a call, with the comprehension's
# borrowed loop variable read afterwards.
#
# The comprehension is inlined into the enclosing frame, so its loop variable
# borrows a slot that the *outer* scope owns. When the comprehension body
# raises, the exception unwinds through the enclosing `print(...)` call and the
# handler restores the loop variable from the slot the comprehension saved --
# which is exactly what `s` must still read after the `except`.

xs = ["1", "x", "3"]
s = "outer"
try:
    print([int(v) for v in xs])
except ValueError:
    print("caught", s)
