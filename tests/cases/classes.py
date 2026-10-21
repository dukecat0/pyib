class Greeter:
    def __init__(self, name):
        self.name = name

    def hello(self):
        return "hi " + self.name


g = Greeter("bob")
print(g.hello())
print(g.name)

# Each instance has its own attributes.
h = Greeter("ann")
print(h.hello())
print(g.hello())
print(g.name == "bob")
print(h.name == "ann")

# Attributes are mutable after construction.
g.name = "carl"
print(g.hello())
print(h.hello())

# Attributes added outside __init__.
g.extra = 7
print(g.extra)


# Several attributes, of mixed types.
class Box:
    def __init__(self, label, size, ready):
        self.label = label
        self.size = size
        self.ready = ready
        self.note = None

    def describe(self):
        return self.label + ":" + str(self.size)

    def is_ready(self):
        return self.ready

    def bump(self, by):
        self.size = self.size + by
        return self.size


b = Box("crate", 3, True)
print(b.describe())
print(b.is_ready())
print(b.note)
print(b.note is None)
print(b.bump(2))
print(b.size)
print(b.describe())


# Two classes defining the same method name: dispatch must pick by receiver.
class Dog:
    def __init__(self):
        self.kind = "dog"

    def speak(self):
        return "woof"


class Cat:
    def __init__(self):
        self.kind = "cat"

    def speak(self):
        return "meow"


d = Dog()
c = Cat()
print(d.speak())
print(c.speak())
print(d.kind)
print(c.kind)

# Dispatch through a variable that holds either.
for i in range(4):
    pet = d if i % 2 == 0 else c
    print(pet.speak())


# A method calling another method on self.
class Counter:
    def __init__(self, start):
        self.value = start

    def step(self):
        self.value = self.value + 1
        return self.value

    def step_twice(self):
        self.step()
        return self.step()


k = Counter(10)
print(k.step())
print(k.step_twice())
print(k.value)


# Default and keyword arguments on __init__ and on methods.
class Point:
    def __init__(self, x=0, y=0):
        self.x = x
        self.y = y

    def shifted(self, dx=1, dy=1):
        return Point(self.x + dx, self.y + dy)

    def show(self):
        return str(self.x) + "," + str(self.y)


print(Point().show())
print(Point(3).show())
print(Point(3, 4).show())
print(Point(y=5).show())
print(Point(x=1, y=2).show())
print(Point(2, 2).shifted().show())
print(Point(2, 2).shifted(dy=10).show())


# A class with no __init__.
class Empty:
    def value(self):
        return 42


print(Empty().value())


# Instances stored in a list, methods called in a loop.
pets = [Dog(), Cat(), Dog()]
for p in pets:
    print(p.speak())
print(len(pets))


# A method returning different types on different paths.
class Maybe:
    def __init__(self, flag):
        self.flag = flag

    def get(self):
        if self.flag:
            return "yes"
        return None


print(Maybe(True).get())
print(Maybe(False).get())
print(Maybe(False).get() is None)
