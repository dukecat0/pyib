# Function-target narrowing must preserve callable identities and generic paths.
def increase(value):
    return value + 1


def double(value):
    return value * 2


def apply(callback, value):
    return callback(value)


print(apply(increase, 4), apply(double, 4))


def singleton(callback, value):
    return callback(value)


print(singleton(increase, 10))


def choose(flag, value):
    callback = increase
    if flag:
        callback = double
    return callback(value)


print(choose(False, 5), choose(True, 5))


def overwritten(value):
    callback = increase
    callback = double
    return callback(value)


print(overwritten(6))


def loop_targets(count):
    callback = increase
    total = 0
    for index in range(count):
        total += callback(index)
        callback = double
    return total


print(loop_targets(0), loop_targets(5))


def kept(callback):
    return [callback]


def returned(callback):
    return callback


# Forwarding a wrapper can conceal an indirect caller from the static census.
escaped = kept(singleton)
print(escaped[0](double, 6), singleton(increase, 6))
print(returned(singleton)(double, 7))


shared = [10]


def with_default(value, table=shared):
    return value + table[0]


def default_call(callback, value):
    return callback(value)


print(default_call(with_default, 1))
shared[0] = 20
print(default_call(with_default, 1))


def scaled(value, scale=2):
    return value * scale


def keyword_call(callback, value):
    return callback(value, scale=4)


print(keyword_call(scaled, 3))


def sum_arguments(*values):
    return sum(values)


def vararg_call(callback):
    return callback(2, 3, 4)


def options(value, **keywords):
    return value + keywords["extra"]


def kwarg_call(callback):
    return callback(3, extra=9)


print(vararg_call(sum_arguments), kwarg_call(options))


trace = []


def record(value):
    trace.append(value)
    return value


def add_pair(left, right):
    return left + right


def ordered_call(callback):
    return callback(record(1), record(2))


print(ordered_call(add_pair), trace)


def make_offset(delta):
    def offset(value):
        return value + delta
    return offset


class Callable:
    def __call__(self, value):
        return value * 3


def mixed_callable(callback, value):
    return callback(value)


closure = make_offset(7)
print(mixed_callable(increase, 4), mixed_callable(closure, 4), mixed_callable(Callable(), 4))
print(increase is increase, increase is double, returned(increase) is increase)


def raises(value):
    raise ValueError(value)


def raising_call(callback):
    return callback(13)


try:
    raising_call(raises)
    print("missed exception")
except ValueError as error:
    print("caught", error.args)


def handler_target():
    callback = increase
    try:
        raises(1)
        callback = double
    except ValueError:
        return callback(4)
    return callback(4)


print(handler_target())


def never_bad(callback, execute):
    if execute:
        return callback()
    return 9


# An unexecuted wrong-arity arm must remain a runtime trap, not a compile error.
print(never_bad(increase, False))
