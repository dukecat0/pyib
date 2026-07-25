"""An imported module: constants, functions, and a class."""

UNIT = "cm"
SIDES = 4


def describe(kind):
    return kind + " in " + UNIT


def area(width, height=2):
    return width * height


class Rect:
    def __init__(self, width, height):
        self.width = width
        self.height = height

    def area(self):
        return area(self.width, self.height)

    @property
    def label(self):
        return describe("rect")
