# Exception instances after their table started recycling rows.
#
# DESIGN.md#memory, *The tables*: the exception table is the generated module's, so no
# region can reach it and the collector's sweep is the only thing that hands a
# row back. That makes this the shape to pin down -- a row freed while something
# still names it is not a leak but a wrong answer, and the generation column is
# what turns the worst of those into a trap instead.
#
# Everything here is at module level on purpose: a loop inside a function
# reaches no safepoint, so nothing would collect and the file would test
# nothing. The counts are large enough to cross the collector's threshold more
# than once, and `PYIB_GC_STRESS=1` collects at every safepoint, which is how
# the suite runs it.

held = []
messages = []

# Raise and catch in a loop. Every instance is unreachable the moment the
# handler ends, so the sweep takes all of them and `pyib_new_exception` hands
# the same few rows out again -- which is the point: the message it reads back
# has to be the one raised in *this* iteration.
total = 0
for i in range(300):
    try:
        raise ValueError("v" + str(i))
    except ValueError as e:
        total = total + len(str(e))
print(total)

# The same, catching by base class and reading `args`, so the tuple hanging off
# the row is walked as well as the message.
count = 0
for i in range(300):
    try:
        raise KeyError("k" + str(i))
    except Exception as e:
        count = count + len(e.args)
print(count)

# Instances that outlive the loop, with allocation pressure between the raise
# and the read. A row swept while `held` still names it comes back as another
# exception's message, or traps on the generation -- either way this line
# changes.
for i in range(50):
    try:
        raise RuntimeError("held" + str(i))
    except RuntimeError as e:
        held.append(e)
    filler = [i, i + 1, i + 2]
    total = total + len(filler)

for e in held:
    messages.append(str(e))
print(len(held), messages[0], messages[49])

# A `__cause__` chain, built in a loop and read after it. The cause is reachable
# only through the outer instance, so it survives exactly as long as that does.
causes = []
for i in range(50):
    try:
        try:
            raise ValueError("inner" + str(i))
        except ValueError as inner:
            raise RuntimeError("outer" + str(i)) from inner
    except RuntimeError as outer:
        causes.append(outer)

print(str(causes[0]), str(causes[0].__cause__))
print(str(causes[49]), str(causes[49].__cause__))

# Raised in one function, caught in another, in a loop. The instance is built in
# the callee's frame and outlives it, which is the case no region could ever
# take and the reason the sweep is what reclaims these.
def deeper(i):
    raise IndexError("deep" + str(i))


def middle(i):
    deeper(i)
    return 0


seen = 0
for i in range(200):
    try:
        middle(i)
    except IndexError as e:
        seen = seen + len(str(e))
print(seen)
