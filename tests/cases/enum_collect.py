from enum import Enum

class Color(Enum):
    RED = 1
    GREEN = 2
    BLUE = 3
    CRIMSON = 1

print(len(Color))
for c in Color:
    print(c.name, c.value)
print(list(Color.__members__))
print(Color.CRIMSON is Color.RED)
print(Color(2) is Color.GREEN)
print(Color["GREEN"] is Color.GREEN)
print(Color.RED in Color)
print(1 in Color)
print(99 in Color)
print(list(Color))
print([m.name for m in sorted(Color, key=lambda m: m.value)])
print(len(Color.__members__))
for c in Color:
    print(str(c), repr(c))
    print(f"{c} has value {c.value}")
m = Color.BLUE
print(m.name)
