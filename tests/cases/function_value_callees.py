# Which functions a parameter can hold, and when following one is safe.
#
# `infer_param_tags` reads `CallStatic` sites. A function reached only as a
# *value* -- `eval_times_u(func, u)` calling `func(...)` -- therefore had `Top`
# parameters, and `Top` operands are what turn an operator into a runtime
# dispatch over strings, lists and tuples. `ParamCallees` names the functions a
# parameter can hold, so those call sites join in like any other. DESIGN.md#performance
# finding 11. `tests/cases/function_values.py` is about *emitting* such a call; this
# file is about what the fixpoint may conclude from one.
#
# The half that can go wrong is not the speed. Narrowing a parameter from
# *some* of a function's call sites claims an agreement the missing sites do
# not share, and the wrong operator is then emitted with no diagnostic. So each
# shape below is one the census must accept or one it must refuse, written so a
# wrong answer changes the output: `x * 2` doubles an int and repeats a string,
# and `x + 1` on a string raises.


def twice(x):
    return x * 2


def plus_one(x):
    return x + 1


def call_it(f, v):
    return f(v)


def call_twice(f, v):
    return f(f(v))


# Followable: neither name is held by anything but an argument of a static
# call, so every one of their call sites is visible here.
print(call_it(twice, 21), call_it(plus_one, 41))
print(call_twice(plus_one, 1))
print(call_it(twice, 3), call_it(plus_one, 3))


def repeated(x):
    return x * 3


# Escaping into a container. The call below reaches it through a subscript the
# fixpoint does not follow, and passes a string -- so the parameter must stay
# unnarrowed even though the visible indirect site passes an int.
holders = [repeated]
print(call_it(repeated, 5))
print(holders[0]("ab"))


def shouted(x):
    return x * 2


# The same, escaping through a binding rather than a container.
alias = shouted
print(call_it(shouted, 6))
print(alias("no"))


def twice_or_thrice(x):
    return x * 2


def picked():
    # Escaping by being returned: whoever receives it can call it with anything.
    return twice_or_thrice


print(picked()("hi"), picked()(4))


def keyed(x):
    return x * 2


# Escaping into a builtin, which calls it from the runtime -- a site none of
# this can see.
print(sorted([3, 1, 2], key=keyed))
print(call_it(keyed, 8))


def used_both_ways(x):
    return x + 100


# Called directly and passed as a value: both sites have to join.
print(used_both_ways(1), call_it(used_both_ways, 2))


def stringy(s):
    return s * 2


def numeric(n):
    return n * 2


# One parameter, two functions, and the arguments disagree -- so the union of
# the callee set is right and narrowing either one would be wrong.
print(call_it(stringy, "ab"), call_it(numeric, 5))
