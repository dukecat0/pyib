"""Frozen dataclasses hash by their fields (set and dict keys); an ABC with
abstract methods refuses instantiation with CPython's TypeError."""
from abc import ABC, abstractmethod
from dataclasses import dataclass


@dataclass(frozen=True)
class Span:
    start: int
    end: int
    label: str = "O"

    def length(self):
        return self.end - self.start


spans = {Span(0, 2), Span(0, 2), Span(1, 3, "PER")}
print(len(spans), Span(0, 2) in spans, Span(1, 3, "PER") == Span(1, 3, "PER"), Span(0, 2).length())
print(sorted(spans, key=lambda s: (s.start, s.label)))
counts = {}
for s in [Span(0, 1), Span(0, 1), Span(2, 3)]:
    counts[s] = counts.get(s, 0) + 1
print(list(counts.values()))


class Shape(ABC):
    @abstractmethod
    def area(self):
        ...

    @abstractmethod
    def name(self):
        ...

    def describe(self):
        return f"{self.name()}: {self.area()}"


class Square(Shape):
    def __init__(self, side):
        self.side = side

    def area(self):
        return self.side * self.side

    def name(self):
        return "square"


class Half(Shape):
    def area(self):
        return 0


print(Square(3).describe())
for make in (lambda: Shape(), lambda: Half()):
    try:
        make()
    except TypeError as e:
        print("TypeError", e)
