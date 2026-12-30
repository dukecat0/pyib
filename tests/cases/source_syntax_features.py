from math import *
from colorsys import *

# Dict unpacking
d1 = {"a": 1, "b": 2}
d2 = {"b": 20, "c": 30}
merged = {"x": 0, **d1, **d2, "y": 99}
print("dict_unpack:", sorted(merged.items()))

# Star imports
print("star_math:", round(sin(pi / 2), 4), floor(3.7))
r, g, b = hsv_to_rgb(0.25, 1.0, 1.0)
print("star_colorsys:", round(r, 4), round(g, 4), round(b, 4))


# Class body computed attributes, AnnAssign, Ellipsis, property setter
class Config:
    """Docstring"""
    ...
    BASE = 10
    SHIFTED: int = BASE * 2 + 5
    ITEMS: list = [BASE, SHIFTED]
    uninit: str

    def __init__(self, v):
        self._v = v

    @property
    def val(self):
        return self._v

    @val.setter
    def val(self, x):
        self._v = x + Config.SHIFTED


cfg = Config(1)
print("class_attrs:", Config.BASE, Config.SHIFTED, Config.ITEMS, cfg.val)
cfg.val = 100
print("setter:", cfg.val)

# Class decorator and custom method decorator
events = []


def tag_class(cls):
    events.append("decorated:" + cls.__name__)
    return cls


def double_result(fn):
    def wrapped(self, x):
        return fn(self, x) * 2
    return wrapped


@tag_class
class Box:
    FACTOR = 3

    @double_result
    def compute(self, x):
        return x + Box.FACTOR


bx = Box()
print("decorators:", events, bx.compute(4))
