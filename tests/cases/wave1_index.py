class Idx:
    def __init__(self, n):
        self.n = n

    def __index__(self):
        return self.n


class SubIdx(Idx):
    pass


class BoolIdx:
    def __init__(self, flag):
        self.flag = flag

    def __index__(self):
        return 1 if self.flag else 0


class BadIdx:
    def __index__(self):
        return "not an int"


class NoIdx:
    pass


xs = [10, 20, 30, 40, 50]
print(xs[Idx(1)], xs[Idx(-1)], xs[SubIdx(2)])
print((100, 200, 300)[Idx(1)])
print("hello"[Idx(1)], "hello"[Idx(-2)])
print(b"xyz"[Idx(2)])
print(xs[Idx(1):Idx(4)])
print(xs[Idx(0):Idx(5):Idx(2)])
print("abcdef"[Idx(1):Idx(5):Idx(2)])

xs[Idx(0)] = 99
print(xs[0])

print(xs[BoolIdx(True)], xs[BoolIdx(False)])
print(hex(Idx(255)), hex(SubIdx(16)), hex(BoolIdx(True)))

try:
    _ = xs[BadIdx()]
    print("BAD: BadIdx succeeded")
except TypeError:
    print("BadIdx TypeError")

try:
    _ = xs[NoIdx()]
    print("BAD: NoIdx succeeded")
except TypeError:
    print("NoIdx TypeError")

try:
    _ = hex(BadIdx())
    print("BAD: hex(BadIdx) succeeded")
except TypeError:
    print("hex(BadIdx) TypeError")

try:
    _ = hex(NoIdx())
    print("BAD: hex(NoIdx) succeeded")
except TypeError:
    print("hex(NoIdx) TypeError")
