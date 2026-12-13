# A comprehension inside a branch the bytecode frontend proves dead.
#
# On 3.12 bytecode, `if FLAG: xs = [f(x) for x in xs]` with a module-level
# `FLAG = False` failed to compile with "an exception handler target is not a
# block leader": the inlined comprehension's exception-table entry outlived its
# pruned block, and its cleanup handler (after the unit's return) became NOPs.
# Live branches, generator expressions and 3.13 bytecode were unaffected, so
# they are here beside the dead forms.

FLAG = False
LIVE = True


def f(x):
    return x * 2


xs = [1, 2, 3]
if FLAG:
    xs = [f(x) for x in xs]
print(xs)

ys = [1, 2, 3]
if LIVE:
    ys = [f(y) for y in ys]
print(ys)

if FLAG:
    table = {k: f(k) for k in range(3)}
else:
    table = {}
print(table)

if FLAG:
    seen = {f(x) for x in xs}
    print(seen)

if not LIVE:
    print(sum(f(x) for x in xs))
print("done")


def in_function(values):
    if FLAG:
        values = [f(v) for v in values]
    return values


print(in_function([4, 5]))


def handler_still_live(values):
    try:
        if FLAG:
            values = [f(v) for v in values]
        return [v // 1 for v in values]
    except ZeroDivisionError:
        return None


print(handler_still_live([6, 7]))
