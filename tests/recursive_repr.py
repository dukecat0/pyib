# Cycles use recursion markers; shared siblings still render in full.
values = []
values.append(values)
print(repr(values))
print(str(values))
print(values)

mapping = {}
mapping['self'] = mapping
print(repr(mapping))

mixed = []
other = {'items': mixed}
mixed.append(other)
print(repr(mixed))
print(repr(other))

items = []
wrapped = (items,)
items.append(wrapped)
print(repr(wrapped))
print(repr(items))

shared = [1, 2]
print(repr([shared, shared]))
print(repr({'first': shared, 'second': shared}))
print(repr([values, values]))
print(repr([]))
print(repr({}))

def render(value):
    return repr(value)

print(render(values))
print(render(mapping))
print(str(mapping))
print(str(wrapped))
print(f'{values}')
print(f'{mapping!s}')
print(str(set()))
print(str({1, 2}))
print(str(frozenset([1, 2])))
print(str(('quoted',)))

def repeat_render(value):
    for index in range(3):
        temporary = [index]
        print(repr(value), temporary)

repeat_render(values)
