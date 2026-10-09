"""Visible dictionary writes, escapes and allocation identity observations."""
def homogeneous(n):
    d = {"x": 0}
    alias = d
    for i in range(n):
        alias["x"] = d["x"] + 1
    return d["x"]
print(homogeneous(20))

def mutate(d):
    d["x"] = "changed"
def escaping():
    d = {"x": 1}
    mutate(d)
    return d["x"] + "!"
print(escaping())

def mixed(n):
    d = {"x": 1}
    alias = d
    alias["y"] = "a"
    print(d["x"] + n, d["y"] + "b")
mixed(2)

def methods():
    d = {"x": 1}
    d.update({"x": "a"})
    print(d["x"] + "b")
    d = {}
    print(d.setdefault("k", 2) + 1)
methods()

def scalar(n):
    xs = [n, n + 1]
    alias = xs
    return alias[0] + xs[-1] + len(alias)
print(scalar(3))

def observed():
    xs = [1, 2]
    alias = xs
    print(xs is alias)
    holder = [xs]
    xs[0] = 3
    print(holder[0], alias)
observed()

def captured():
    xs = [1]
    def read():
        return xs[0]
    xs[0] = 4
    return read()
print(captured())

d = {True: 1, 1: 2, 1.0: 3, -0.0: 4}
print(len(d), d[True], d[0.0])
try:
    d["missing"]
except KeyError:
    print("missing")

def rebound():
    d = {"x": 1}
    d = ["x"]
    return d[0] + "y"
print(rebound())
