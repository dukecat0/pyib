events = []


class Logged:
    def __new__(cls, value):
        events.append(("new", cls.__name__, value))
        return super().__new__(cls)

    def __init__(self, value):
        events.append(("init", value))
        self.value = value


class SubLogged(Logged):
    def __init__(self, value):
        super().__init__(value)
        self.doubled = value * 2


class Direct:
    def __new__(cls, x):
        obj = object.__new__(cls)
        obj.x = x * 10
        return obj


class MaybeInt:
    def __new__(cls, value):
        if value < 0:
            return value
        obj = super().__new__(cls)
        return obj

    def __init__(self, value):
        events.append(("maybe_init", value))
        self.value = value


class SlottedNew:
    __slots__ = ("x",)

    def __new__(cls, x):
        obj = super().__new__(cls)
        obj.x = x + 1
        return obj


def main():
    a = Logged(5)
    print(a.value, isinstance(a, Logged))

    b = SubLogged(3)
    print(b.value, b.doubled, isinstance(b, SubLogged), isinstance(b, Logged))

    d = Direct(4)
    print(d.x)

    m1 = MaybeInt(7)
    m2 = MaybeInt(-2)
    print(isinstance(m1, MaybeInt), m1.value, m2, isinstance(m2, MaybeInt))

    sn = SlottedNew(9)
    print(sn.x)

    for e in events:
        print(e)


main()
