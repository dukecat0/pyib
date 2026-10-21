# Instances that live inside containers and outlive the frame that built them.
#
# Every shape here segfaulted once: the region reclaimed what the frame owned
# while a returned element was still reachable, because the escape analysis
# marked a *read* out of a container as owned elsewhere -- true for globals,
# false for a local list -- without walking that back to what had been stored
# in. `build_a` is the smallest program that showed it.
#
# The container kinds are deliberately mixed: comprehension-built, append-built
# and repetition-built (`[None] * n`, then overwritten) lists reach this code by
# different instructions, and each was its own way to die.


class Box:
    def __init__(self, value):
        self.value = value


# An element returned from a local list built by a comprehension.
def first_comprehension(n):
    boxes = [Box(i) for i in range(n)]
    return boxes[0]


print(first_comprehension(3).value)


# The whole list returned, elements read afterwards.
def all_appended(n):
    boxes = []
    for i in range(n):
        boxes.append(Box(i))
    return boxes


kept = all_appended(4)
print(kept[0].value, kept[2].value, len(kept))


# A repetition-built list whose slots are overwritten with instances, returned
# through a wrapper function.
def build(n):
    points = [None] * n
    for i in range(n):
        points[i] = Box(i)
    return points[1]


print(build(5).value)


# And the whole repeat-built list escaping, read from the caller.
def build_all(n):
    points = [None] * n
    for i in range(n):
        points[i] = Box(i)
    return points


points = build_all(3)
print(points[0].value + points[1].value + points[2].value)

# A dict value escaping the same way -- the store edge is the same shape.
def in_dict(n):
    d = {}
    d["box"] = Box(n)
    return 0


print(in_dict(9))

# Long enough to cross a collection under PYIB_GC_STRESS=1: an instance the
# sweep cannot see through the escaped list would come back wrong here.
total = 0
for round in range(200):
    total += first_comprehension(3).value
print(total)
