# A branch decided by a module-level boolean is pruned at compile time. In 3.12
# a comprehension is inlined under a cleanup handler of its own, and pruning
# left that handler's exception-table entry behind after rewriting its target
# to NOP -- so the bytecode frontend refused the whole module with "an
# exception handler target is not a block leader".
FLAG = False
DEBUG = True


def double(x):
    return x * 2


xs = [1, 2, 3]
if FLAG:
    xs = [double(x) for x in xs]
print(xs)

if DEBUG:
    ys = [double(x) for x in xs]
else:
    ys = [x for x in xs if x > 100]
print(ys)


def build(values):
    if FLAG:
        return {v: double(v) for v in values}
    return [v + 1 for v in values]


print(build(xs))

if FLAG:
    try:
        print([1 // x for x in [0]])
    except ZeroDivisionError:
        print("dead handler")

try:
    print([10 // x for x in [5, 0]])
except ZeroDivisionError:
    print("live handler")
