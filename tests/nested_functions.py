# A `def` inside a `def`, where it captures nothing.
#
# CPython keys a nested unit by its *qualname* -- `outer.<locals>.inner` -- while
# the code object's repr carries only the bare `inner`. `MAKE_FUNCTION` resolved
# the bare name against the module, producing `__main__:inner`, which names no
# unit; the function value then carried an index the `CallValue` switch had no
# case for, and calling a nested function trapped with "value is not a callable
# function". Every case here is one that trapped.
#
# What is *not* here, because it is not supported yet: a nested function that
# closes over a variable of the enclosing scope, `nonlocal`, and decorators.
# Those need a cell per captured binding, which is a separate piece of work --
# they refuse at compile time rather than producing a wrong answer.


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
