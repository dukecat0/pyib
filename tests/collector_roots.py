# Every root the collector has to find, exercised at a module-level loop.
#
# DESIGN.md#memory Layer 2 runs at one place only: the header of a loop in a module
# body, where no user function frame is on the stack. Everything alive at that
# point has to be reachable from a root the runtime can enumerate -- the module
# globals, the loop header's own block parameters, the exception tables, and an
# instance's attribute storage. A root it cannot see is a value it frees while
# something still names it, and with generations that is a trap rather than a
# quiet wrong answer.
#
# So each loop below keeps something alive across an iteration by a different
# route, and prints it afterwards. Run under `PYIB_GC_STRESS=1` -- which
# `run_compare.py` does for every test on the IR path -- a missed root fails
# here rather than on whichever program happens to allocate enough to trigger a
# collection by itself.

registry = []
by_name = {}
seen = ""


class Point:
    def __init__(self, x, y):
        self.x = x
        self.y = y
        self.label = "p" + str(x)

    def total(self):
        return self.x + self.y


class Boom(Exception):
    pass


# A global holding a list, rebuilt every iteration. The previous one is garbage
# and the current one must survive the safepoint at the top of the next
# iteration.
rows = []
for i in range(6):
    rows = [i, i + 1, i + 2]
print(rows)

# The same through a dict, which has nine columns to a list's two.
table = {}
for i in range(6):
    table = {"k": i, "n": [i, i]}
print(table)

# A string built per iteration and accumulated into a global: every previous
# value is garbage, the accumulated one is not.
for i in range(6):
    seen = seen + str(i)
print(seen)

# The iterator itself is the loop header's block parameter, and its payload is
# the *list* being walked. Nothing else names this list while the loop runs, so
# if the header's parameters were not pushed as roots the list would be swept
# out from under the iteration.
for item in [10, 20, 30, 40, 50, 60]:
    seen = seen + str(item)
print(seen)

# Nested containers: the outer list is the root, and everything reachable
# through it has to be marked transitively.
nested = [[1, 2], {"a": [3, 4]}, ("t", ["u"])]
for i in range(6):
    scratch = [i]
print(nested)

# Instances: reachable from a global, and their attribute storage is a row in a
# table the sweep does touch. `label` is a string only the instance names.
for i in range(6):
    registry.append(Point(i, i * 2))
    by_name["p" + str(i)] = registry[i]
print(len(registry), registry[3].total(), registry[3].label)
print(by_name["p5"].total())

# An instance held *directly* in a global rather than through a container. The
# object row is swept now, so the previous iteration's instance is reclaimed at
# the safepoint and the current one must survive it -- a missed object root
# frees the row and the next attribute read traps.
held_point = None
for i in range(6):
    held_point = Point(i, i)
print(held_point.total(), held_point.label)

# An exception carries a message string and an args tuple, both sweepable, and
# it is reachable only from a global here.
held = None
for i in range(6):
    try:
        raise Boom("boom " + str(i))
    except Boom as e:
        held = e
print(str(held))

# A suspended generator's frame. The list `walk` is iterating is named by
# nothing else: it was built at the call and lives in the generator's frame,
# which is two heap buffers the generated module owns rather than anything the
# runtime allocated. The safepoint at the top of the driving loop runs while the
# generator is suspended, so a frame that is not a root means this list is swept
# between two of its own elements.
def walk(xs, label):
    total = 0
    for x in xs:
        total = total + x
        yield label + str(total)


for text in walk([1, 2, 3, 4, 5, 6], "step "):
    seen = text
print(seen)


# The same list, but held by a generator that has not been started yet and does
# not run until six safepoints later. Calling a generator function allocates the
# frame and stores the arguments into it without running a line of the body, so
# between here and the loop below this list exists only as a slot in that frame
# -- traced at every safepoint in between, or swept at the first.
held_gen = walk([7, 8, 9], "held ")
for i in range(6):
    scratch = [i, i + 1]
for text in held_gen:
    seen = text
print(seen)


# A value that outlives the loop through a local of a *function* -- the case a
# module-level safepoint is deliberately not asked about, since no function
# frame is on the stack when it runs. It is here so that the restriction is
# exercised rather than merely described.
def keeps_across_a_loop(n):
    kept = [n, n + 1]
    total = 0
    for i in range(n):
        total = total + len(str(i))
    return total + len(kept)


print(keeps_across_a_loop(6))
