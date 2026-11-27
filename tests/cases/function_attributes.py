"""Attributes set on functions: a counting decorator (`wrapper.calls += 1`
inside the wrapper, read off the decorated name), a tagging decorator, and a
list kept on a function, beside class instances with an attribute of the
same name."""
def counted(fn):
    def wrapper(*args):
        wrapper.calls += 1
        return fn(*args)
    wrapper.calls = 0
    return wrapper


@counted
def add(a, b):
    return a + b


add(1, 2)
add(3, 4)
print(add.calls)


def tag(fn):
    fn.is_tagged = True
    return fn


@tag
def g():
    return 1


print(g.is_tagged, g())

class Point:
    def __init__(self, x):
        self.x = x
        self.calls = 0


def counted2(fn):
    def wrapper(*args):
        wrapper.calls += 1
        return fn(*args)
    wrapper.calls = 0
    wrapper.history = []
    return wrapper


@counted2
def norm(p):
    norm.history.append(p.x)
    return abs(p.x)


for v in (3, -4):
    norm(Point(v))
print(norm.calls, norm.history, Point(1).calls)
things = [norm, Point(5)]
print([t.calls for t in things])
