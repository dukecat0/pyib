"""Dictionary iteration, mutation checks and iterable builtin conversions."""


def grow(d):
    d[99] = 99


def shrinking(d):
    for key in d:
        d.pop(key)


def nested(d):
    for outer in d:
        for inner in d:
            grow(d)


def inserting(d):
    for key in d:
        grow(d)


for operation in [0, 1, 2]:
    d = {1: 10, 2: 20, 3: 30}
    try:
        if operation == 0:
            inserting(d)
        elif operation == 1:
            shrinking(d)
        else:
            nested(d)
        print('missing error')
    except RuntimeError as error:
        print(str(error), error.args)
    finally:
        print('cleanup', len(d))

# A change after the final yield still raises before reporting exhaustion.
for remove in [False, True]:
    d = {1: 10}
    try:
        for key in d:
            if remove:
                d.pop(key)
            else:
                d[2] = 20
        print('missing final error')
    except RuntimeError as error:
        print(str(error))

# Changing values and updating existing keys leave iterators valid.
d = {1: 10, 2: 20, 3: 30}
seen = []
for key in d:
    seen.append(key)
    d[key] += 1
    d.update({key: d[key] + 1})
    d.setdefault(key, 0)
print(seen, d)

# An update that adds a key invalidates the loop; an early break does not step.
try:
    for key in d:
        d.update({4: 40})
except RuntimeError as error:
    print(str(error))
for key in d:
    d[5] = 50
    break
print('break', len(d))

# Each new loop takes a fresh size, and nested read-only loops are independent.
print([key for key in d])
print([(a, b) for a in {1: 10, 2: 20} for b in {3: 30, 4: 40}])

# Rebinding the name must leave the iterator attached to the original object.
original = {1: 10, 2: 20}
d = original
seen = []
for key in d:
    seen.append(key)
    d = {9: 90}
print(seen, original, d)

# Iterator bounds survive suspension in a generator frame.
def keys(d):
    try:
        for key in d:
            yield key
    except RuntimeError as error:
        yield str(error)


d = {1: 10, 2: 20}
g = keys(d)
print(next(g))
d[3] = 30
print('generator', next(g))
print(next(g, 'done'))

# Dictionary IDs must be converted to ordered keys before list-table builtins.
for d in [{}, {3: 30}, {3: 30, 1: 10, 2: 20}]:
    print(list(d), tuple(d), list(reversed(d)), sorted(d))
    print(list(reversed(d.keys())), list(reversed(d.values())), list(reversed(d.items())))
    print(sum(d), any(d), all(d), list(enumerate(d)), list(zip(d, d)))


def materialize(value):
    return list(value), tuple(value), list(reversed(value))


print(materialize({2: 20, 1: 10}), materialize([7, 8]), materialize('ab'))
