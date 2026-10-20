"""Function/closure joins preserve binding, captured cells, and propagation."""


def plain(value, scale=2, *, offset=1):
    return value * scale + offset


def make_closure(seed):
    def captured(value, scale, *, offset):
        # A plain call inside a closure must not replace the captured cells.
        return plain(value, scale, offset=offset) + seed
    return captured


def invoke(callee, value):
    return callee(value, 2, offset=3)


first = make_closure(10)
second = make_closure(100)
for callback in [plain, first, second, plain, first]:
    print(invoke(callback, 4))


def variadic(value, *rest, scale=1, **options):
    return (value + sum(rest)) * scale + options["extra"]


def make_variadic(seed):
    def captured(value, *rest, scale, **options):
        return (value + sum(rest)) * scale + options["extra"] + seed
    return captured


def invoke_variadic(callee):
    return callee(2, 3, 4, scale=5, extra=6)


for callback in [variadic, make_variadic(20), variadic]:
    print(invoke_variadic(callback))


class Record:
    def __init__(self, value):
        self.value = value


class Callable:
    def __call__(self, value=0, *rest, scale=1, offset=0, **options):
        return value + 30


def identity(value):
    return value


def defaulted(value, extra=2):
    return value + extra


def invoke_one(callee, value):
    return callee(value)


print(invoke_one(Record, 12).value)
print(invoke_one(Callable(), 12))
print(invoke_one(identity, 12))
print(invoke_one(defaulted, 12))
print(invoke_one(int, "12"))


def risky(value):
    if value == 0:
        raise ValueError("plain failure")
    return value


def make_risky(seed):
    def captured(value):
        if value == 0:
            raise ValueError("closure failure")
        return value + seed
    return captured


for callback in [risky, make_risky(40), risky]:
    print(invoke_one(callback, 2))
    try:
        invoke_one(callback, 0)
    except ValueError as error:
        print(str(error))
