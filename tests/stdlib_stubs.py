# Modules a real library imports for reasons that vanish at runtime.
#
# `__future__` is a compiler directive, `typing` is named almost entirely in
# annotations, and `abc` contributes a base class pyib takes no members from.
# None of them provides a value, so importing binds the name and nothing reads
# it -- except `TYPE_CHECKING`, which is `False` and so makes its block dead.

from __future__ import annotations

from abc import ABC, abstractmethod
from typing import TYPE_CHECKING

if TYPE_CHECKING:
    # Never runs, but still has to compile: this is where libraries put the
    # imports that exist only for a type checker.
    from typing import Iterator, Sequence

print("TYPE_CHECKING is", TYPE_CHECKING)
if TYPE_CHECKING:
    print("unreachable")
else:
    print("type-checking block skipped")


class Shape(ABC):
    """Inherits from a base pyib cannot model; it contributes no members."""

    def __init__(self, size: int) -> None:
        self.size = size

    @property
    @abstractmethod
    def area(self) -> int:
        """Stacked decorators: the subclass override is what resolves."""

    def describe(self) -> str:
        return "area=" + str(self.area)


class Square(Shape):
    @property
    def area(self) -> int:
        return self.size * self.size


class Rect(Shape):
    def __init__(self, size: int, height: int) -> None:
        self.size = size
        self.height = height

    @property
    def area(self) -> int:
        return self.size * self.height


# Annotations are strings under `from __future__ import annotations`, so the
# names in them are never evaluated -- which is why `Iterator` above can stay
# unbound to any value.
def sized(values: list[int]) -> Iterator[int]:
    return values


print(Square(4).area)
print(Square(4).describe())
print(Rect(3, 5).area)
print(Rect(3, 5).describe())
print(sized([1, 2, 3]))
