# `*args` parameters and star-unpacked call arguments.
#
# The calling convention is one `(value, tag)` pair per parameter, fixed at
# compile time. A `*args` parameter gets one extra pair carrying a tuple, packed
# at the call site from whatever positional arguments the named parameters did
# not take. A star-unpacked *call* is the harder direction: the argument count
# is only known at runtime, so nothing can be bound positionally.

import os


def count(*base):
    return len(base)


def total(first, *rest):
    running = first
    for value in rest:
        running = running + value
    return running


print(count())
print(count(1))
print(count(1, 2, 3))
print(total(10))
print(total(10, 1, 2, 3))

# The tuple is a real tuple: it indexes, slices, iterates, and prints.
def inspect(*base):
    return base


print(inspect(1, 2, 3))
print(inspect(1, 2, 3)[0])
print(inspect(1, 2, 3)[1:])
print(len(inspect()))
print(inspect("a", "b"))


# Star-unpacking into `os.path.join`, which is the shape platformdirs uses for
# every directory it reports: one fixed component, then a runtime-length list.
def build(*base):
    params = list(base[1:])
    params.append("extra")
    return os.path.join(base[0], *params)


print(build("/root", "a", "b"))
print(build("/root"))
print(build("rel", "x"))

parts = ["p", "q"]
print(os.path.join("/base", *parts))
print(os.path.join(*parts))
print(os.path.join("/base", *[]))
# An absolute component still resets the join mid-sequence.
print(os.path.join("/base", *["a", "/abs", "b"]))


# Forwarding: a function whose only parameter is `*args` takes the tuple whole.
def forward(*args):
    return len(args)


def relay(*args):
    return forward(*args)


print(relay())
print(relay(1, 2, 3))
