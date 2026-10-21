# An exception the program keeps, and what that costs the program around it.
#
# A handler may hand its exception's row back when it finishes
# (`tests/cases/exception_ownership.py`), and the proof rests on nothing else naming
# the instance. The frame that *raised* it is where that is hardest to see: it
# is usually not the frame that catches, and by the time the handler ends the
# raiser is gone. So the question is asked of the whole program instead — one
# unit that puts an instance somewhere lasting turns the release off in every
# unit, which is what this file is.
#
# Without that rule this printed the *third* exception's message for the first,
# because the row `kept[0]` named had been handed back at the handler's end and
# reused twice since. The loop below is small on purpose: a row is reused on the
# very next raise, so three rounds is enough to show it, and it is the reading
# afterwards that matters rather than the count.

kept = []


def keeps_it(index):
    err = ValueError("kept" + str(index))
    kept.append(err)
    raise err


def catches_a_kept_one(rounds):
    total = 0
    for index in range(rounds):
        try:
            keeps_it(index)
        except ValueError as e:
            total = total + len(str(e))
    return total


print(catches_a_kept_one(8))

# Every one of them, still saying what it said when it was built.
for index in range(8):
    print(str(kept[index]))
print(len(kept))
