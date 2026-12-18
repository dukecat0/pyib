"""An attribute written by a name known only at run time can hold anything,
so the type a literal store gave it is no answer for a later read."""


class P:
    def __init__(self):
        self.x = 1
        self.n = 2


def poke(o, name, value):
    setattr(o, name, value)


p = P()
poke(p, "x", "text")
print(p.x + "!", p.n + 1)
poke(p, "n", [p.n])
print(p.n + [3])
