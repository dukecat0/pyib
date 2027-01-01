import collections
import collections.abc as cabc
from typing import NamedTuple, cast

# 1. collections.abc virtual subclass / instance checks for builtin types
print(issubclass(list, cabc.Sequence))
print(issubclass(list, cabc.MutableSequence))
print(issubclass(tuple, cabc.Sequence))
print(issubclass(tuple, cabc.MutableSequence))
print(issubclass(str, cabc.Sequence))
print(issubclass(range, cabc.Sequence))
print(issubclass(dict, cabc.Mapping))
print(issubclass(dict, cabc.MutableMapping))
print(issubclass(collections.defaultdict, cabc.Mapping))
print(issubclass(set, cabc.MutableSet))
print(issubclass(set, cabc.Set))
print(issubclass(frozenset, cabc.Set))
print(issubclass(frozenset, cabc.MutableSet))
print(issubclass(bytes, cabc.ByteString))
print(issubclass(bytes, cabc.Sequence))
print(issubclass(list, cabc.Collection))
print(issubclass(dict, cabc.Container))
print(issubclass(int, cabc.Sequence))

print(isinstance([1, 2], cabc.Sequence))
print(isinstance([1, 2], cabc.MutableSequence))
print(isinstance((1, 2), cabc.Sequence))
print(isinstance((1, 2), cabc.MutableSequence))
print(isinstance("abc", cabc.Sequence))
print(isinstance({"a": 1}, cabc.Mapping))
print(isinstance({1, 2}, cabc.MutableSet))
print(isinstance(frozenset([1]), cabc.Set))
print(isinstance(frozenset([1]), cabc.MutableSet))
print(isinstance(b"hi", cabc.ByteString))
print(isinstance(42, cabc.Sequence))

# 2. typing.cast preserves runtime value and type
print(cast(int, 42) + 1)
print(cast(str, "hello").upper())
print(cast(list, [1, 2, 3])[1])


# 3. NamedTuple with custom __str__ (and optional __repr__)
class Token(NamedTuple):
    lineno: int
    kind: str
    value: str

    def __str__(self) -> str:
        return f"{self.kind}:{self.value}@{self.lineno}"


class Dual(NamedTuple):
    x: int

    def __str__(self) -> str:
        return f"str({self.x})"

    def __repr__(self) -> str:
        return f"repr({self.x})"


tok = Token(3, "name", "foo")
print(tok)
print(str(tok))
print(repr(tok))
print([tok])

d = Dual(7)
print(d)
print(str(d))
print(repr(d))
print([d])
