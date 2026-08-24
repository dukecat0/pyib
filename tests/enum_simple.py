from enum import Enum

class Color(Enum):
    RED = 1
    GREEN = 2
    BLUE = 3

print(Color.RED.name)
print(Color.RED.value)
print(Color.GREEN.name)
print(Color.GREEN.value)
print(Color.RED is Color.RED)
print(Color.RED == Color.RED)
print(Color.RED == Color.GREEN)
print(Color.RED == 1)
