"""Escaping generator errors propagate, close the frame, and preserve causes."""


def broken():
    yield "first"
    raise ValueError("broken generator")


generator = broken()
print(next(generator))
try:
    next(generator)
except ValueError as error:
    print(str(error))
try:
    next(generator)
except StopIteration as error:
    print("closed", error.args)

try:
    for value in broken():
        print("loop", value)
except ValueError as error:
    print("loop error", str(error))

def materialize_list(values):
    return list(values)


for factory in [materialize_list, tuple]:
    try:
        print(factory(broken()))
    except ValueError as error:
        print("materializer error", str(error))


def escaped_stop():
    yield 1
    raise StopIteration("explicit stop")


try:
    list(escaped_stop())
except RuntimeError as error:
    print(str(error), isinstance(error.__cause__, StopIteration), str(error.__cause__))


def before_first():
    raise TypeError("before first yield")
    yield 1


try:
    next(before_first())
except TypeError as error:
    print(str(error))
print("after errors")
