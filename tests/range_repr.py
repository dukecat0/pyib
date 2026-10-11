print(repr(range(0)))
print(repr(range(1)))
print(repr(range(3, 9)))
print(str(range(-3, 5)))
print(range(10, -4, -2))
print(repr(range(1, 10, 3)))
print(repr(range(9007199254740992, 9007199254740992)))
print([range(3), range(3, 0, -1)])

def render(value):
    return repr(value)

print(render(range(-7, 8, 2)))
print(f'{range(3)}')
print(f'{range(1, 5, 2)!s}')
