"""`del` of a local unbinds it: a later read, or a second `del`, raises
UnboundLocalError -- including `except E as e`'s `e` after the handler, a
deleted parameter, and generator locals (assigned on some paths, or deleted
between yields).
"""


def deleted(flag):
    x = 1
    if flag:
        del x
    try:
        return x
    except UnboundLocalError as error:
        return str(error)


def double_del():
    y = 2
    del y
    try:
        del y
    except UnboundLocalError as error:
        return "del: " + str(error)
    return "no error"


def param_del(p):
    del p
    try:
        return p
    except NameError as error:
        return "param: " + str(error)


def rebind():
    z = 1
    del z
    z = 5
    return z


def after_except():
    try:
        raise ValueError("boom")
    except ValueError as e:
        message = str(e)
    try:
        return e
    except UnboundLocalError as error:
        return message + " / " + str(error)


def gen(flag):
    if flag:
        v = 10
    yield 1
    try:
        yield v
    except UnboundLocalError as error:
        yield str(error)


def gen_del(n):
    w = n
    yield w
    del w
    try:
        yield w
    except UnboundLocalError as error:
        yield "gen del: " + str(error)


def loop_del(n):
    total = 0
    for i in range(n):
        item = i * 2
        total += item
        del item
    return total


print(deleted(False), deleted(True))
print(double_del())
print(param_del(3))
print(rebind())
print(after_except())
print(list(gen(True)), list(gen(False)))
print(list(gen_del(7)))
print(loop_del(10))
