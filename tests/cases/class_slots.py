class Point:
    __slots__ = ("x", "y")
    dim = 2

    def __init__(self, x, y):
        self.x = x
        self.y = y

    def total(self):
        return self.x + self.y


class Single:
    __slots__ = "val"

    def __init__(self, val):
        self.val = val


class ListSlots:
    __slots__ = ["a", "b"]


class Empty:
    __slots__ = ()


class SlottedSub(Point):
    __slots__ = ("z",)

    def __init__(self, x, y, z):
        super().__init__(x, y)
        self.z = z


class PlainBase:
    pass


class PlainSub(PlainBase):
    __slots__ = ("x",)


class WithDict:
    __slots__ = ("x", "__dict__")


def main():
    p = Point(3, 4)
    print(p.x, p.y, p.total(), p.dim)
    print(Point.__slots__)
    print(hasattr(p, "__dict__"))
    try:
        p.z = 5
        print("FAIL point.z")
    except AttributeError:
        print("point.z rejected")
    try:
        setattr(p, "w", 6)
        print("FAIL setattr")
    except AttributeError:
        print("setattr rejected")
    try:
        _ = p.__dict__
        print("FAIL point.__dict__")
    except AttributeError:
        print("point.__dict__ rejected")

    s = Single(10)
    print(s.val, Single.__slots__)
    try:
        s.v = 1
        print("FAIL single.v")
    except AttributeError:
        print("single.v rejected")

    ls = ListSlots()
    ls.a = 1
    ls.b = 2
    print(ls.a, ls.b)
    try:
        ls.c = 3
        print("FAIL ls.c")
    except AttributeError:
        print("ls.c rejected")

    e = Empty()
    try:
        e.x = 1
        print("FAIL empty.x")
    except AttributeError:
        print("empty.x rejected")

    sub = SlottedSub(1, 2, 3)
    print(sub.x, sub.y, sub.z)
    try:
        sub.extra = 4
        print("FAIL sub.extra")
    except AttributeError:
        print("sub.extra rejected")

    ps = PlainSub()
    ps.x = 7
    ps.extra = 8
    print(ps.x, ps.extra, hasattr(ps, "__dict__"))

    wd = WithDict()
    wd.x = 11
    wd.dyn = 22
    print(wd.x, wd.dyn, wd.__dict__["dyn"])


main()
