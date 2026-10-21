# Classes held as values.
#
# Everywhere a class is *named* it still resolves at compile time. This is the
# other case: the class is chosen at runtime, stored, passed, returned, and only
# then called. It travels as its class id under TAG_CLASS, and the call
# dispatches on that id the same way a method call dispatches on its receiver.


class Cat:
    def __init__(self, name):
        self.name = name

    def speak(self):
        return self.name + " says meow"


class Dog:
    def __init__(self, name):
        self.name = name

    def speak(self):
        return self.name + " says woof"


class Loud(Dog):
    def speak(self):
        return self.name + " SAYS WOOF"


def pick(kind):
    # Different classes on different paths, so the return tag has to travel.
    if kind == "cat":
        return Cat
    if kind == "loud":
        return Loud
    return Dog


# Returned from a function, then called.
Chosen = pick("cat")
print(Chosen("Tom").speak())
print(pick("dog")("Rex").speak())

# An inherited __init__ through a class value.
print(pick("loud")("Rex").speak())

# Held in a plain variable.
Held = Dog
print(Held("Spot").speak())

# Nested inside another call: the inner call must not consume the outer call's
# target, which is what a compile-time call stack gets wrong if a value-callee
# pushes nothing.
print(Held("Nested").speak())
print(len(Held("Counted").name))

# Passed as an argument and called there.
def build(factory, name):
    return factory(name)


print(build(Cat, "Ada").speak())
print(build(pick("dog"), "Fido").speak())

# Round-tripped through a container.
factories = [Cat, Dog]
print(factories[0]("Listed").speak())
print(factories[1]("Listed").speak())

# Still compile-time resolved when named directly.
print(Cat("Direct").speak())

# The class value is an ordinary value: it can be compared for identity.
print(Chosen is Cat, Chosen is Dog)
