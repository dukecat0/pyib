# Module-level variables read inside functions. These used to evaluate to 0:
# every unit allocated its own zeroed local instead of sharing one slot.
LIMIT = 5
NAME = "hi"
ITEMS = [1, 2]
TABLE = {"k": 9}
FLAG = True
EMPTY = None


def use_number():
    return LIMIT + 1


def use_string():
    return NAME + "!"


print(use_number())
print(use_string())
print(LIMIT)


def show_all():
    print(LIMIT)
    print(NAME)
    print(ITEMS)
    print(TABLE)
    print(FLAG)
    print(EMPTY)
    print(EMPTY is None)


show_all()


# A function-local of the same name shadows the global rather than writing it.
def shadowed():
    LIMIT = 99
    return LIMIT


print(shadowed())
print(LIMIT)
print(use_number())


# Reassigning at module level is visible to functions, including a type change.
V = 1


def read_v():
    return V


print(read_v())
V = 2
print(read_v())
V = "now a string"
print(read_v())
V = None
print(read_v())
print(read_v() is None)


# `global` lets a function rebind a module variable.
COUNT = 0


def bump():
    global COUNT
    COUNT = COUNT + 1
    return COUNT


print(bump())
print(bump())
print(COUNT)


def reset():
    global COUNT
    COUNT = 0


reset()
print(COUNT)


# One function calling another, both reading the same global.
BASE = 10


def doubled_base():
    return BASE * 2


def base_plus_doubled():
    return doubled_base() + BASE


print(base_plus_doubled())

# A global accumulated in a module-level loop, then read from a function.
TOTAL = 0
for i in range(4):
    TOTAL = TOTAL + i
print(TOTAL)


def get_total():
    return TOTAL


print(get_total())


# Methods see module globals too.
FACTOR = 3


class Scaler:
    def __init__(self, v):
        self.v = v

    def scaled(self):
        return self.v * FACTOR


print(Scaler(5).scaled())

# Globals holding containers keep working after mutation.
ITEMS.append(3)
print(ITEMS)


def read_items():
    return len(ITEMS)


print(read_items())
