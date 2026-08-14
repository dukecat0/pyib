# A raise inside a comprehension inside a call, with the comprehension's
# borrowed loop variable restored by the handler.
#
# 3.12 inlines a comprehension into the enclosing frame, so its loop variable
# borrows a slot the *outer* scope owns: `LOAD_FAST_AND_CLEAR` saves the old
# value and the handler (or `END_FOR`) stores it back. When the body raises,
# the exception unwinds through the enclosing call and the handler must restore
# both the borrowed slot and every other binding the enclosing scope still
# needs. Nothing else in the corpus raises inside a comprehension, which is why
# the emitter's landing-pad fudge and the IR's untranslated slice agreed and
# both went unnoticed. CPython is the oracle for every shape below.

# A comprehension over a non-empty list, with the raise on a middle element:
# `int("x")` fails on the second item, so the handler runs with the loop
# already partly advanced. The outer binding `s` has nothing to do with the
# comprehension and must simply survive the unwind.
xs = ["1", "x", "3"]
s = "outer"
try:
    print([int(v) for v in xs])
except ValueError:
    print("caught", s)

# The comprehension variable shadows an outer name of the same name. The
# comprehension borrowed `v`'s slot, so after the unwind `v` has to be "outer"
# again -- not the "x" the failing iteration stored there.
v = "outer"
try:
    print([int(v) for v in ["1", "x", "3"]])
except ValueError:
    print("caught", v)

# A comprehension in a call wrapped in another call. Two callees -- `print`
# and `sum` -- are pending at the raise point, so the handler's depth spans
# both of them, not just the innermost call.
s = "outer"
try:
    print(sum([int(v) for v in ["1", "x", "3"]]))
except ValueError:
    print("caught", s)
