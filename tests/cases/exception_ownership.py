# Who owns an exception once its handler is done with it.
#
# The exception table recycles, but only the collector hands a row back, and a
# loop inside a function reaches no safepoint — so a `try`/`except` in one grew
# by 152 bytes an iteration without bound. A region cannot reach it either: the
# instance leaves the frame that built it through the unwind, and is usually
# caught in a different frame than it was raised in.
#
# What it has instead is a point. `POP_EXCEPT` is where the handler finishes
# and where Python itself decides the exception is done — it is why CPython
# emits `del e` right after one — so that is where the row goes back.
# `escape::handled_exceptions` decides when that is provably safe.
#
# Every shape here is one the release is *taken* on, and the counts are large
# enough that released rows are handed out again many times over — so a row
# freed while something still named it comes back as the wrong exception's
# message rather than as nothing at all. The shapes it must refuse are in
# `tests/cases/exception_kept.py`, which needs a file of its own: one instance kept
# anywhere turns the release off for the whole program, so a refusal and an
# acceptance cannot be measured in the same one.
#
# The messages are constants on purpose. A *built* message is a string the
# exception does not own -- `emit_exception_message` hands back the argument
# itself when it is already one -- so it is not released with the row, and the
# compiler says so with a growth note. That is a separate allocation with its
# own report, not this one.

ROUNDS = 20000


# ---------------------------------------------------------------- accepted

# The shape the leak was measured in.
def caught_and_dropped(rounds):
    total = 0
    for index in range(rounds):
        try:
            raise ValueError("boom")
        except ValueError as e:
            total = total + len(str(e))
    return total


# No name bound at all, which is a handler with no local to clear.
def caught_unnamed(rounds):
    total = 0
    for index in range(rounds):
        try:
            raise KeyError("k")
        except KeyError:
            total = total + 1
    return total


# Raised in another frame. The instance is not this function's to begin with,
# which is the case a region could never have covered.
def raiser(index):
    raise ValueError("from a callee")


def caught_from_a_callee(rounds):
    total = 0
    for index in range(rounds):
        try:
            raiser(index)
        except ValueError as e:
            total = total + len(str(e))
    return total


# Two handlers on one `try`, so two ends and two releases.
def two_handlers(rounds):
    total = 0
    for index in range(rounds):
        try:
            if index % 2 == 0:
                raise ValueError("even")
            raise KeyError("odd")
        except ValueError as e:
            total = total + len(str(e))
        except KeyError as e:
            total = total + len(str(e)) + 1
    return total


# A `finally` runs between the handler's end and the code after it.
def with_finally(rounds):
    total = 0
    for index in range(rounds):
        try:
            raise ValueError("f")
        except ValueError as e:
            total = total + len(str(e))
        finally:
            total = total + 1
    return total


# Re-raised out of the inner handler and caught by the outer one. The inner
# handler's end is *not* a release — the instance is about to be in flight
# again — and the outer one's is.
def reraised_then_caught(rounds):
    total = 0
    for index in range(rounds):
        try:
            try:
                raise ValueError("inner")
            except ValueError:
                raise
        except ValueError as e:
            total = total + len(str(e))
    return total


print(caught_and_dropped(ROUNDS))
print(caught_unnamed(ROUNDS))
print(caught_from_a_callee(ROUNDS))
print(two_handlers(ROUNDS))
print(with_finally(ROUNDS))
print(reraised_then_caught(ROUNDS))
