"""Acceptance target for class decorators; native support remains unfinished."""
from rich.repr import auto as rich_auto, rich_repr, Result
import rich.repr as rr
from typing import NamedTuple


events = []


@rich_auto
class Plain:
    def __init__(self, name="hello"):
        self.name = name

    def __rich_repr__(self) -> Result:
        yield self.name
        yield ("single",)
        yield None, [1, 2], [1, 2]
        yield "hidden", 3, 3
        yield "visible", 5, 3
        yield "extra", 7, 4, 99


plain = Plain()
print(plain, repr(plain), str(plain), f"{plain!r}", [plain])
print(Plain.__name__, plain.__class__.__name__, Plain.__name__ is Plain.__name__)


@rich_auto()
class Record(NamedTuple):
    text: str
    style: str = None

    def __rich_repr__(self):
        yield self.text
        yield "style", self.style, None


record = Record("hello", "bold")
print(record, repr(record), str(record), f"{record!r}", {"record": record})
print(record == ("hello", "bold"), record.text, record.__class__ is Record)
print(Record("empty"), list(record.__rich_repr__()))


@rr.auto(angular=True)
class Angular:
    def __rich_repr__(self):
        yield "value"
        yield "flag", True


class Inherited(Angular):
    pass


class Overridden(Angular):
    def __rich_repr__(self):
        yield "child"


@rich_repr(angular=False)
class DecoratedChild(Angular):
    def __rich_repr__(self):
        yield "decorated"


print(Angular(), Inherited(), Overridden(), DecoratedChild())


@rich_repr
class Empty:
    def __rich_repr__(self):
        if False:
            yield


@rich_auto(angular=True)
class EmptyAngular:
    def __rich_repr__(self):
        if False:
            yield


print(Empty(), EmptyAngular())


class Tracked:
    def __repr__(self):
        events.append("render")
        return "tracked"


@rich_auto
class Ordered:
    def __rich_repr__(self):
        events.append("first yield")
        yield Tracked()
        events.append("second yield")
        yield "end"


print(Ordered(), events)


@rich_auto
class BadEntry:
    def __rich_repr__(self):
        yield ()


try:
    repr(BadEntry())
except ValueError as error:
    print("invalid entry", str(error))


@rich_auto
class Broken:
    def __rich_repr__(self):
        yield "first"
        raise ValueError("generator failed")


try:
    repr(Broken())
except ValueError as error:
    print("generator error", str(error))
print(Plain("after error"))


class Named:
    __name__ = "instance value"


print(Named.__name__, Named().__name__)


def read_name(value):
    return value.__name__


print(read_name(Named), read_name(Named()))
print((3).__class__.__name__, ().__class__.__name__)
for index in range(80):
    kept = repr(Plain(str(index)))
    churn = [index] * 10
print(kept)
