# Retained large integers must stay live across native GC safepoints.
def make():
    return 123456789012345678901234567890123456789012345678901234567890


class Holder:
    def __init__(self, value):
        self.value = value


def values():
    held = make()
    yield held
    yield held


kept = [make(), {"value": make()}]
box = Holder(make())
iterator = values()
first = next(iterator)
for i in range(300):
    garbage = [make(), -123456789012345678901234567890123456789012345678901234567890]
print(kept)
print(box.value)
print(first)
print(next(iterator))
print(str(kept[0]))
print(repr(kept[0]))
print(bool(kept[0]), isinstance(kept[0], int), kept[0].__class__)
