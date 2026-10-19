from __future__ import annotations
from typing import overload as signature
from dataclasses import dataclass
import typing as hints

events = []


def evaluate(label, value):
    events.append(label)
    return value


def observe_dummy():
    try:
        choose(1, reason="stub")
    except NotImplementedError:
        events.append("dummy observed")
    return choose


@signature
def choose(value=evaluate("first stub", [])):
    import overload_body_must_not_be_imported
    raise RuntimeError("stub body executed")


@signature
def choose(value=observe_dummy()):
    ...


def choose(value=choose):
    return value


print(events)
callback = choose()
try:
    callback(1, reason="saved stub")
except NotImplementedError as error:
    print("saved dummy", str(error))
try:
    callback()
except RuntimeError:
    print("runtime base")
print(choose("implementation"))


class Values:
    data = evaluate("class data", [1, 2])

    @hints.overload
    def get(self, value=evaluate("class first", data)):
        ...

    @hints.overload
    def get(self, value=evaluate("class second", get)):
        ...

    def get(self, value=get):
        return value


class Index:
    def __init__(self):
        self.values = [3, 5, 7]

    @signature
    def __getitem__(self, index: int) -> int:
        ...

    @signature
    def __getitem__(self, index: str) -> str:
        ...

    def __getitem__(self, index):
        return self.values[index]


class Bindings:
    @staticmethod
    @signature
    def static(value: int) -> int:
        ...

    @signature
    @staticmethod
    def static(value: str) -> str:
        ...

    @staticmethod
    def static(value=9):
        return value + 1

    @classmethod
    @signature
    def create(cls, value: int) -> int:
        ...

    @signature
    @classmethod
    def create(cls, value: str) -> str:
        ...

    @classmethod
    def create(cls, value=11):
        return value + 2


class Child(Index):
    pass


@dataclass
class Record:
    value: int = 17

    @signature
    def read(self, extra: int = evaluate("record stub", 1)) -> int:
        ...

    def read(self, extra=2):
        return self.value + extra


@dataclass
class RecordChild(Record):
    other: int = 21


@hints.overload
def amount(value: int = evaluate("amount stub", 4)) -> int:
    ...


def amount(value=evaluate("amount implementation", 6)):
    return value + 3


print(Values().get() is callback, Values().get("override"), Values.data)
print(Index().__getitem__(1), Child().__getitem__(2))
print(Bindings.static(), Bindings().static(4), Bindings.create(), Bindings().create(6))
print(amount(), amount(8))
print(Record(), Record().read(), RecordChild(), RecordChild().read(3))
print(events)
for index in range(2200):
    garbage = [str(index)]
    if index % 500 == 0:
        print(amount(), choose() is callback, Values().get() is callback)
