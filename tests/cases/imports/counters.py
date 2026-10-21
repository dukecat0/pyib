"""A second module reusing the same names as `shapes`, to prove namespacing."""

UNIT = "ticks"
SIDES = 99


def describe(kind):
    return kind + " counted in " + UNIT


def area(width, height=10):
    return width + height
