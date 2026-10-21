import enum
from enum import Enum

class Color(Enum):
    RED = 1
    GREEN = 2
    BLUE = 3

    def describe(self):
        return f"{self.name}={self.value}"

    @property
    def is_red(self):
        return self.name == "RED"

    def add(self, n):
        return self.value + n

print(Color.RED.describe())
print(Color.GREEN.describe())
print(Color.RED.is_red)
print(Color.GREEN.is_red)
print(Color.RED.add(5))
print(Color.BLUE.add(10))

# method via variable
def call_describe(c):
    return c.describe()

print(call_describe(Color.RED))
print(call_describe(Color.BLUE))

# two enums sharing a method name — dispatch on class
class Shape(Enum):
    CIRCLE = 10
    SQUARE = 20

    def msg(self):
        return f"S:{self.value}"

class Color2(Enum):
    RED = 1

    def msg(self):
        return f"C:{self.name}"

print(Shape.CIRCLE.msg())
print(Color2.RED.msg())
print(Shape.SQUARE.msg() == "S:20")
print(Color2.RED.msg() == "C:RED")

# enum.property via the synthetic `enum` module (DESIGN.md#enums Stage 5)
class E(Enum):
    X = 1

    @enum.property
    def up(self):
        return self.name.upper()

print(E.X.up)
print(E.X.up == "X")
