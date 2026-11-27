"""A dataset registry: a classmethod decorator registering subclasses of an
ABC, a class looked up in the registry and called, len/__getitem__
iteration, a static method called inside a comprehension in a constructor
call, a frozen dataclass and an Enum."""
from abc import ABC, abstractmethod
from dataclasses import dataclass
from enum import Enum


class Split(Enum):
    TRAIN = "train"
    TEST = "test"


@dataclass(frozen=True)
class Example:
    text: str
    label: int


class Dataset(ABC):
    registry = {}

    def __init__(self, split):
        self.split = split
        self._items = []

    @classmethod
    def register(cls, name):
        def wrap(klass):
            Dataset.registry[name] = klass
            return klass
        return wrap

    @abstractmethod
    def load(self):
        ...

    def __len__(self):
        return len(self._items)

    def __getitem__(self, i):
        return self._items[i]

    @property
    def size(self):
        return len(self)

    @staticmethod
    def normalize(text):
        return " ".join(text.lower().split())


@Dataset.register("toy")
class Toy(Dataset):
    def load(self):
        rows = [("Hello  World", 1), ("bye", 0)]
        self._items = [Example(Dataset.normalize(t), y) for t, y in rows]
        return self


ds = Dataset.registry["toy"](Split.TRAIN).load()
print(len(ds), ds.size, ds[0], ds.split, ds.split.value, Split("test"))
print([e.label for e in ds], sorted(Dataset.registry), ds[1] == Example("bye", 0))
try:
    Dataset(Split.TEST)
except TypeError as e:
    print("TypeError", str(e).split(" with")[0])
