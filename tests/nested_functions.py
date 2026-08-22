# A `def` inside a `def`, with and without capture.
#
# CPython keys a nested unit by its *qualname* -- `outer.<locals>.inner` -- while
# the code object's repr carries only the bare `inner`. `MAKE_FUNCTION` resolved
# the bare name against the module, producing `__main__:inner`, which names no
# unit; the function value then carried an index the `CallValue` switch had no
# case for, and calling a nested function trapped with "value is not a callable
# function". Every case here is one that trapped.
#
# Capture landed after the rest of this file, and it is a *cell* per captured
# binding: a one-element list living in the local slot of the name it belongs
# to. The enclosing scope and every closure over it hold the same list row, so a
# write through any of them is seen by all -- which is the whole of what makes a
# closure a closure rather than a copy, and what `nonlocal` writes through.
#
# What is still not here: a **decorator**, and a closure held in a *module
# global*. Both refuse at compile time rather than answering wrongly, and both
# are the same missing fact rather than missing machinery -- a captured value
# arrives through a list element, so its *tag* is not known, and calling one
# needs a tag. See worklist.md.


def call_immediately():
    def inner():
        return 7

    return inner()


def return_the_function():
    def inner():
        return 11

    return inner


def choose(which):
    # Two nested definitions in one scope, so the qualnames have to be distinct
    # rather than both resolving to the enclosing function.
    def left():
        return "L"

    def right():
        return "R"

    if which:
        return left()
    return right()


def nested_twice():
    def middle():
        def innermost():
            return 3

        return innermost() + 1

    return middle() + 1


def shadows_a_module_function():
    # A nested `def` whose bare name is also a module-level function. Resolving
    # the bare name would reach the module's one; the qualname must win.
    def helper():
        return "inner helper"

    return helper()


def helper():
    return "module helper"


def takes_a_function(fn):
    return fn()


def passed_along():
    def inner():
        return 23

    return takes_a_function(inner)


print(call_immediately())
print(return_the_function()())
print(choose(True), choose(False))
print(nested_twice())
print(shadows_a_module_function(), helper())
print(passed_along())

# The function value survives being stored in a local and in a list, since the
# payload is a compile-time index either way.
def stored():
    def inner():
        return 5

    held = inner
    box = [inner]
    return held() + box[0]()


print(stored())


# --- capture ------------------------------------------------------------------
#
# The counter, which is the shape the whole mechanism exists for: `n` outlives
# the call that made it, and the two counters below hold different cells.
def make_counter():
    n = 0

    def bump():
        nonlocal n
        n = n + 1
        return n

    return bump


def two_counters():
    first = make_counter()
    second = make_counter()
    return first() + first() + first() + second()


print(two_counters())


# Read-only capture, and a closure called through the value that made it rather
# than through a name.
def make_adder(step):
    def add(x):
        return x + step

    return add


print(make_adder(10)(5))


def uses_adders():
    by_two = make_adder(2)
    by_three = make_adder(3)
    return by_two(1) + by_three(1)


print(uses_adders())


# A *parameter* captured: the cell is made at the top of the body, after the
# argument has arrived, so it has to start with the value the caller passed.
# Starting it empty is the shape of a bug that reads `None` where the caller
# passed 4.
def keeps_its_argument(value):
    def get():
        return value

    return get()


print(keeps_its_argument(4))


# Two closures over the *same* cell, which is the difference between a cell and
# a copy: what one writes, the other reads.
def shared_cell():
    total = 0

    def add(n):
        nonlocal total
        total = total + n

    def read():
        return total

    add(3)
    add(4)
    return read()


print(shared_cell())


# Capture inside a loop, so the cell is written many times and the closure is
# built many times. Also the shape a region would reclaim if the closure did not
# keep its cell alive: each iteration's cell escapes through the closure.
def in_a_loop():
    made = []
    for i in range(3):
        offset = i * 10

        def shifted():
            return offset

        made.append(shifted())
    return made


print(in_a_loop())


# A closure that outlives every frame that built it, driven across a loop long
# enough to reach a safepoint under `PYIB_GC_STRESS=1`. The cell is a list row,
# so a collection that could not see it through the closure would sweep it and
# the count would come back wrong -- which is the same hazard MEMORY.md records
# for a generator's frame.
def survives_a_collection():
    counter = make_counter()
    counter()
    scratch = 0
    for i in range(200):
        scratch = scratch + i
    return counter() + scratch


print(survives_a_collection())
