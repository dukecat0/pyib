# A shared method name cannot decide which container table owns the handle.
def pop_one(container, key):
    return container.pop(key)


def pop_default(container, key, default):
    return container.pop(key, default)


def pop_last(container):
    return container.pop()


d = {0: 10, 1: 20, 2: 30}
xs = [40, 50, 60]
print(pop_one(d, 0), pop_one(xs, 0))
print(d, xs)
try:
    pop_one(d, 99)
except KeyError:
    print("missing key")
print(pop_default(d, 99, 70), pop_default(d, 1, 80))
try:
    pop_default(xs, 0, 80)
except TypeError:
    print("list arity")
try:
    pop_last(d)
except TypeError:
    print("dict arity")
print(pop_last(xs))
try:
    pop_one(42, 0)
except AttributeError:
    print("bad receiver")
print(d, xs)
