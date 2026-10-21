# Single inheritance: the subclass inherits __init__ and any method it does
# not override.
class Animal:
    def __init__(self, name):
        self.name = name

    def speak(self):
        return "..."

    def describe(self):
        return self.name + " says " + self.speak()


class Dog(Animal):
    def speak(self):
        return "woof"


class Cat(Animal):
    def speak(self):
        return "meow"


class Mute(Animal):
    pass


d = Dog("rex")
c = Cat("tom")
m = Mute("quiet")

print(d.name)
print(d.speak())
print(c.speak())
print(m.speak())

# describe() is inherited, but calls the *overridden* speak() on each receiver.
print(d.describe())
print(c.describe())
print(m.describe())

# Dispatch through a variable holding different subclasses.
for i in range(3):
    pet = d if i == 0 else (c if i == 1 else m)
    print(pet.speak())
    print(pet.describe())


# A subclass that overrides __init__ and adds attributes.
class Puppy(Dog):
    def __init__(self, name, age):
        self.name = name
        self.age = age

    def speak(self):
        return "yip"


p = Puppy("bit", 1)
print(p.name)
print(p.age)
print(p.speak())
print(p.describe())


# Three levels deep, with the middle level overriding.
class A:
    def who(self):
        return "A"

    def chain(self):
        return "chain-" + self.who()


class B(A):
    def who(self):
        return "B"


class C(B):
    pass


print(A().who())
print(B().who())
print(C().who())
print(A().chain())
print(B().chain())
print(C().chain())


# @property: read like an attribute, runs like a method.
class Box:
    def __init__(self, size):
        self.size = size

    @property
    def doubled(self):
        return self.size * 2

    @property
    def label(self):
        return "box-" + str(self.size)

    def grow(self):
        self.size = self.size + 1
        return self.size


b = Box(3)
print(b.size)
print(b.doubled)
print(b.label)
print(b.grow())
print(b.doubled)
print(b.label)

# A property used in an expression.
print(b.doubled + 1)
print(b.label + "!")
print(b.doubled == 8)


# Properties are inherited, and can be overridden.
class Base:
    def __init__(self, v):
        self.v = v

    @property
    def shown(self):
        return "base:" + str(self.v)


class Child(Base):
    @property
    def shown(self):
        return "child:" + str(self.v)


class Plain(Base):
    pass


print(Base(1).shown)
print(Child(2).shown)
print(Plain(3).shown)

# Dispatch over a property through mixed receivers.
items = [Base(7), Child(8), Plain(9)]
for it in items:
    print(it.shown)


# Attribute names that collide with builtin list/str method names. These are
# plain data reads, not method calls, and must not be dispatched to the list or
# string method paths (which silently evaluated to 0).
class Collide:
    def __init__(self):
        self.count = 5
        self.index = 3
        self.split = 7
        self.join = 9
        self.pop = 11

    def total(self):
        return self.count + self.index + self.split + self.join + self.pop


col = Collide()
print(col.count)
print(col.index)
print(col.split)
print(col.join)
print(col.pop)
print(col.total())

# Real list and string methods still work in the same program.
xs = [1, 2, 2, 3]
print(xs.count(2))
print(xs.index(3))
print("a,b".split(","))
print("-".join(["x", "y"]))


# A property returning a possibly-None value.
class Maybe:
    def __init__(self, flag):
        self.flag = flag

    @property
    def value(self):
        if self.flag:
            return "set"
        return None


print(Maybe(True).value)
print(Maybe(False).value)
print(Maybe(False).value is None)


# --- super() ------------------------------------------------------------------
#
# The zero-argument form, resolved at compile time: the walk starts at the
# *bases* rather than at the class, which is the whole difference between this
# and an ordinary method call -- starting at the class would find the very
# method making the call and recurse until the stack ran out.
#
# Two levels deep, because one level cannot tell "the base" from "the root".
class Shape:
    def __init__(self, sides):
        self.sides = sides

    def describe(self):
        return "shape with " + str(self.sides)


class Polygon(Shape):
    def __init__(self, sides):
        super().__init__(sides + 1)

    def describe(self):
        return "polygon: " + super().describe()


class Square(Polygon):
    def __init__(self):
        super().__init__(3)

    def describe(self):
        return "square [" + super().describe() + "]"


print(Shape(3).describe())
print(Polygon(3).describe())
print(Square().describe())


# `super()` reaching a method the *middle* class does not override, so the walk
# has to keep going up rather than stop at the first base.
class Root:
    def greet(self):
        return "root"


class Middle(Root):
    pass


class Leaf(Middle):
    def greet(self):
        return "leaf over " + super().greet()


print(Leaf().greet())


# An `__init__` that both calls up and then adds to what the base set, which is
# the ordinary reason to write one.
class Counter:
    def __init__(self):
        self.count = 0

    def bump(self):
        self.count = self.count + 1
        return self.count


class Doubling(Counter):
    def __init__(self):
        super().__init__()
        self.step = 2

    def bump(self):
        super().bump()
        self.count = self.count + self.step - 1
        return self.count


d = Doubling()
print(d.bump(), d.bump(), d.count, d.step)


# --- @staticmethod and @classmethod -------------------------------------------
#
# Both are recognised from the decorator's *name*, the way `@property` is, and
# what they change is the call rather than the definition: an ordinary method
# binds the receiver as its first argument, a static method binds nothing, and a
# classmethod binds the class. Each is called both ways -- on the class and on
# an instance -- because those are two different paths to the same emitter.
class Ticket:
    def __init__(self, kind):
        self.kind = kind

    @staticmethod
    def price():
        return 10

    @classmethod
    def build(cls):
        return cls("plain")

    def describe(self):
        return self.kind + " at " + str(Ticket.price())


class Season(Ticket):
    def __init__(self, kind):
        self.kind = "season " + kind

    @staticmethod
    def price():
        return 99


print(Ticket.price(), Season.price())
print(Ticket("one").price(), Season("two").price())
print(Ticket("one").describe())

# `cls()` builds whatever class the call named, which is the reason a
# classmethod is not just a static one: `Season.build()` has to make a Season.
print(Ticket.build().describe())
print(Season.build().describe())
print(Ticket("held").build().describe())

# A classmethod the subclass inherits rather than overrides, reached through the
# subclass -- so the `cls` it binds is the subclass, not the class that defined
# the method.
print(Season.build().kind)
