from typing import NamedTuple


def repeat(value, count):
    return value * count


def reflected(value, count):
    return count * value


class Pair(NamedTuple):
    first: int
    second: str


class Empty(NamedTuple):
    pass


canonical_empty = ()
plain = ([7], "hello")
record = Pair(1, "red")
for count in [-3, 0, 1, 2, False, True]:
    for value in [plain, record, (), Empty()]:
        result = repeat(value, count)
        other = reflected(value, count)
        print(result, other, result.__class__ is tuple, result is value,
              result is canonical_empty, other is result)
        # Augmented tuple multiplication rebinds; it does not mutate aliases.
        alias = value
        value *= count
        print(value, alias, value is alias)
for value in [plain, record]:
    print(repeat(value, -4294967296), reflected(value, -4294967296))
print(repeat((), 4294967296), reflected((), 4294967296))
print(plain * 1 is plain, 1 * plain is plain, plain * 0 is canonical_empty)
for value in [(1,), [1], "ab", 3]:
    print(repeat(value, 2), reflected(value, 2))
for count in [1.0, 2.5, "2", None, (), [2]]:
    for left in [True, False]:
        try:
            if left:
                print(repeat(plain, count))
            else:
                print(reflected(plain, count))
        except TypeError:
            print("bad tuple repeat count")


def make(count):
    child = [99]
    return (child,) * count


def retain_source(count):
    child = [42]
    source = (child,)
    result = source
    for i in range(80):
        result = source * count
        garbage = ([i],) * 2
    return source, result


one = make(1)
two = make(2)
kept, same = retain_source(1)
_, copied = retain_source(2)
for i in range(1300):
    garbage = ([i], "discard") * 2
print(one, two, two[0] is two[1], kept is same, copied)
two[0].append(5)
print(two, one)
