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
# Decorators and a closure held in a module global landed after that, and they
# were three separate facts rather than the one this comment used to predict:
# a callee whose tag the lattice never settled now dispatches on the tag the
# value is carrying at runtime; a global assigned from a call gets the callee's
# return tag, because the global pass runs inside the return fixpoint rather
# than before it; and a `def` whose name a decorator reassigns stops resolving
# to its unit and becomes an ordinary global. The last one is why `triple` below
# prints the decorated answer: without it the name still reached the
# undecorated unit, silently.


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
# the count would come back wrong -- which is the same hazard DESIGN.md#memory records
# for a generator's frame.
def survives_a_collection():
    counter = make_counter()
    counter()
    scratch = 0
    for i in range(200):
        scratch = scratch + i
    return counter() + scratch


print(survives_a_collection())


# --- decorators ---------------------------------------------------------------
#
# A decorator is a closure whose *captured value is itself callable*, which is
# the shape that needed the runtime dispatch: `fn` arrives as an element of a
# cell, and an element load carries no tag, so `fn(x)` had nothing to switch on
# at compile time. It switches on the tag the value turns out to have instead.
def logged(fn):
    def wrapper(x):
        return fn(x) * 10

    return wrapper


def unchanged(fn):
    # The identity decorator, which needs no closure at all: the value handed in
    # comes straight back out, so the name it lands on holds a plain function.
    return fn


def double(x):
    return x * 2


# Applied by hand, which is the same call `@` makes with none of the rebinding.
by_hand = logged(double)
print(by_hand(3))


# `@` at module level, which is two facts at once: CPython pushes the decorator
# with no NULL marker -- so the decorated function rides in the slot the NULL
# would occupy and the call is "the value two below, applied to the one below"
# -- and the store that follows rebinds the `def`'s own name.
@logged
def triple(x):
    return x * 3


print(triple(3))


@unchanged
def plain(x):
    return x + 1


print(plain(1))


# Stacked, so the second `@`'s call takes the first one's result as its callee
# rather than a name.
@logged
@unchanged
def stacked(x):
    return x + 4


print(stacked(1))


# The same syntax inside a function, where the name is a local slot rather than
# a global and so was never resolved to the unit in the first place.
def decorated_inside():
    @logged
    def quadruple(x):
        return x * 4

    return quadruple(2)


print(decorated_inside())


# --- callables in module globals ----------------------------------------------
#
# A global assigned from a *call* had no tag before the global pass could read
# return tags: it settled at `Top`, and a `Top` callee was routed to the class
# arm alone, so this refused with "calling a value inferred as Top".
counter_in_a_global = make_counter()
print(counter_in_a_global(), counter_in_a_global(), counter_in_a_global())


def pick():
    return double


chosen = pick()
print(chosen(6))


class Box:
    def __init__(self, value):
        self.value = value


def pick_class():
    # The shape that already worked, kept because the runtime dispatch now has
    # to keep it working: a class arrives at the same `CallValue` a function
    # does, and the tag it carries is what tells the two apart.
    return Box


held = pick_class()
print(held(9).value)


def inc(x):
    return x + 1


# Read back out of a list, so the callee is an element load -- no tag, and the
# third entry is a name a decorator rebound.
table = [inc, double, triple]
print(table[0](5), table[1](5), table[2](5))


# A closure and a decorated function held in globals, alive across a *module
# level* loop -- which is the only place a collection happens, and so the only
# place either has to be a root the collector can actually follow. A closure
# marks as the list it is; marking it as nothing swept the row at the first
# safepoint and the next call through it read a recycled list, which is a
# segfault under `PYIB_GC_STRESS=1` and nothing at all without it.
kept = 0
for i in range(50):
    kept = kept + triple(i % 3)

print(counter_in_a_global(), kept)
