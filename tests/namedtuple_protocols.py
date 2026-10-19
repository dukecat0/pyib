from typing import NamedTuple

events = []
kept = []


class Span(NamedTuple):
    start: int
    end: int
    style: str

    def __repr__(self):
        return f"Span({self.start}, {self.end}, {self.style!r})"

    def __bool__(self):
        events.append(self.start)
        return self.end > self.start


class Plain(NamedTuple):
    value: int


class Empty(NamedTuple):
    pass


class Bad(NamedTuple):
    mode: str

    def __repr__(self):
        events.append("repr " + self.mode)
        raise ValueError("render failed")

    def __bool__(self):
        events.append("bool " + self.mode)
        raise ValueError("truth failed")


class WrongRepr(NamedTuple):
    value: int

    def __repr__(self):
        return self.value


class WrongBool(NamedTuple):
    value: int

    def __bool__(self):
        return self.value


class Retained(NamedTuple):
    value: list

    def __repr__(self):
        kept.append(self)
        return "Retained"

    def __bool__(self):
        kept.append(self)
        return True

    def save(self, arg):
        kept.append(arg)
        kept.append(self)


class Borrowed(NamedTuple):
    text: str

    def __repr__(self):
        return self.text


def truth(value):
    if value:
        return "true"
    return "false"


a = Span(1, 4, "bold")
b = Span(5, 5, "dim")
print(a, repr(a), str(a), f"{a}", f"{a!r}")
print([a, b, Plain(8), Empty()], {a: b}, (a, [b]))
print(bool(a), bool(b), not a, not b, truth(a), truth(b))
print(bool(Plain(0)), bool(Empty()), bool(()), bool((0,)))
print(a and "yes", b or "fallback", a or "unused", b and "unused")
print(any([b, a, Bad("unvisited")]), all([a, b, Bad("unvisited")]))
print(any([]), all([]), any((b,)), all((a,)))
print(bool(a), a.__bool__(), a.__repr__(), a == (1, 4, "bold"))
print(events)
events.clear()

for mode in range(9):
    try:
        if mode == 0:
            print(bool(Bad("direct")))
        elif mode == 1:
            if Bad("branch"):
                print("unreachable")
        elif mode == 2:
            print(not Bad("not"))
        elif mode == 3:
            print(any([Span(7, 7, ""), Bad("any"), Bad("later")]))
        elif mode == 4:
            print(all([Span(8, 9, ""), Bad("all"), Bad("later")]))
        elif mode == 5:
            print(repr([Plain(1), Bad("nested"), Bad("later")]))
        elif mode == 6:
            print("prefix", Bad("print"), "unreachable")
        elif mode == 7:
            print([Plain(2), Bad("print nested"), Bad("later")])
        else:
            print(f"{Bad('format')}")
    except ValueError as error:
        print("caught", str(error))
print(events)
for mode in range(2):
    try:
        if mode == 0:
            print(repr(WrongRepr(13)))
        else:
            print(bool(WrongBool(1)))
    except TypeError:
        print("invalid return type", mode)


def retain_from_protocols():
    for i in range(30):
        item = Retained(["repr", i])
        repr(item)
        item = Retained(["bool", i])
        if item:
            pass
        item = Retained(["not", i])
        not item
        item = Retained(["any", i])
        any([item])
        item = Retained(["format", i])
        f"{item}"
        item = Retained(["method", i])
        item.save(["argument", i])
        print("", end="")


retain_from_protocols()
shared = "borrowed " + str(1234)


def check_borrowed():
    for i in range(30):
        item = Borrowed(shared)
        rendered = repr(item)
        formatted = f"{item!r}"
        if i % 10 == 0:
            print(rendered is shared, str(item) is shared, formatted is shared)


check_borrowed()
for i in range(2100):
    garbage = Plain(i)
print(len(kept), kept[0].value, kept[1].value, kept[-1].value, kept[-2])
print(Empty(), Plain(12), a, [b], truth(b))
print(shared, repr(Borrowed(shared)) is shared)
