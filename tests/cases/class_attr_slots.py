# Instance attributes are laid out in fixed slots at compile time, so these are
# the cases where the layout, rather than the value, is what can go wrong.


# More attributes than the attribute dict's initial capacity, so laying the
# class out has to grow the buffers by more than one doubling.
class Wide:
    def __init__(self):
        self.a01 = 1
        self.a02 = 2
        self.a03 = 3
        self.a04 = 4
        self.a05 = 5
        self.a06 = 6
        self.a07 = 7
        self.a08 = 8
        self.a09 = 9
        self.a10 = 10
        self.a11 = 11
        self.a12 = 12
        self.a13 = 13
        self.a14 = 14
        self.a15 = 15
        self.a16 = 16
        self.a17 = 17
        self.a18 = 18
        self.a19 = 19
        self.a20 = 20

    def total(self):
        return (
            self.a01 + self.a02 + self.a03 + self.a04 + self.a05
            + self.a06 + self.a07 + self.a08 + self.a09 + self.a10
            + self.a11 + self.a12 + self.a13 + self.a14 + self.a15
            + self.a16 + self.a17 + self.a18 + self.a19 + self.a20
        )


w = Wide()
print(w.total())
print(w.a01)
print(w.a20)

w.a20 = 100
print(w.a20)
print(w.total())


# The same attribute name landing in a different slot in each class: layouts are
# sorted per class, so `zeta` is not at the same index in both. A read through a
# receiver whose class is only known at runtime has to resolve it per class.
class P:
    def __init__(self):
        self.alpha = 1
        self.zeta = 2

    def get(self):
        return self.zeta


class Q:
    def __init__(self):
        self.beta = 3
        self.gamma = 4
        self.zeta = 5

    def get(self):
        return self.zeta


for item in [P(), Q()]:
    print(item.zeta)
    print(item.get())


# Inherited attributes: the base's __init__ is what sets them, so the subclass
# layout has to cover them too.
class Vehicle:
    def __init__(self, wheels):
        self.wheels = wheels
        self.moving = 0

    def start(self):
        self.moving = 1
        return self.wheels


class Truck(Vehicle):
    def load(self, weight):
        self.cargo = weight
        return self.cargo + self.wheels


t = Truck(6)
print(t.wheels)
print(t.moving)
print(t.start())
print(t.moving)
print(t.load(10))
print(t.cargo)


# An attribute assigned outside any method: the receiver's class is not known
# where the store happens, so every class has to have room for the name.
class Tag:
    def __init__(self):
        self.kind = "tag"


g = Tag()
g.note = "added later"
print(g.kind)
print(g.note)

# The same name stored onto an instance of an unrelated class.
p = P()
p.note = "on p"
print(p.note)
print(p.alpha)


# Assigned on only one branch, then read.
class Lazy:
    def __init__(self, flag):
        self.flag = flag
        if flag:
            self.detail = "yes"
        else:
            self.detail = "no"


print(Lazy(True).detail)
print(Lazy(False).detail)

# Many instances, so the per-instance layout is exercised repeatedly rather than
# once.
total = 0
for i in range(50):
    v = Vehicle(i)
    v.start()
    total = total + v.wheels + v.moving
print(total)
