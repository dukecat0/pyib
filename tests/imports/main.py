from shapes import describe, area, Rect, UNIT
import counters
import relay

# `from m import ...` binds functions, classes, and constants.
print(describe("square"))
print(area(3))
print(area(3, 4))
print(UNIT)

r = Rect(3, 5)
print(r.area())
print(r.label)
print(r.width)

# `import m` reaches members through the module.
print(counters.describe("beat"))
print(counters.area(3))
print(counters.UNIT)
print(counters.SIDES)

# The same names in two modules stay distinct.
print(UNIT)
print(counters.UNIT)
print(area(3))
print(counters.area(3))

# A transitive import: relay imports shapes, main imports relay.
print(relay.relayed("box"))
print(relay.RELAY_TAG)


# Imported names work inside functions and methods too.
def combined(kind):
    return describe(kind) + " / " + counters.describe(kind)


print(combined("thing"))


class Wrapper:
    def __init__(self, kind):
        self.kind = kind

    def both(self):
        return combined(self.kind)


print(Wrapper("wrapped").both())

# Imported constants compare by content like any other value.
print(UNIT == "cm")
print(counters.UNIT == "ticks")
print(UNIT == counters.UNIT)
