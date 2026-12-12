"""A read of a local that no assignment reached raises UnboundLocalError,
which `except NameError` also catches: a conditional assignment, a loop that
never ran, a read before the assignment that makes the name local.
"""


def maybe(flag):
    if flag:
        x = 10
    return x


def loop_last(n):
    for i in range(n):
        last = i * 2
    return last


def last_index(n):
    # No arithmetic in the loop, so it is a candidate for keeping `last` in a
    # register; a body that never ran must still leave it unassigned.
    for i in range(n):
        last = i
    return last


def counter():
    total = 0
    for k in range(5):
        if k > 2:
            seen = k
        total += k
    return total + seen


def shadow():
    # Assigned later in the function, so the name is local throughout.
    try:
        print(value)
    except UnboundLocalError as error:
        print("caught:", error)
    value = 3
    return value


def as_name_error(flag):
    try:
        if flag:
            y = "set"
        return y
    except NameError as error:
        return "NameError: " + str(error)


def kind(flag):
    try:
        if flag:
            z = 1
        return z
    except Exception as error:
        return type(error).__name__ + " is a NameError: " + str(isinstance(error, NameError))


print(maybe(True))
try:
    print(maybe(False))
except UnboundLocalError as error:
    print("UnboundLocalError:", error)
print(loop_last(4))
try:
    loop_last(0)
except UnboundLocalError as error:
    print("loop:", error)
print(last_index(5))
try:
    print(last_index(0))
except NameError as error:
    print("last_index:", error)
print(counter())
print(shadow())
print(as_name_error(True))
print(as_name_error(False))
print(kind(True))
print(kind(False))
print(isinstance(UnboundLocalError("m"), NameError))
