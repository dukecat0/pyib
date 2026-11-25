# A call site whose argument's type never settles must widen the callee's
# parameter to "unknown". Here `part.step(y)` has a receiver of unknown class,
# so every class's `step` is a possible target and the array `y` flows into
# B.step's parameter too; B.step's real caller passes an element of a list
# whose element type the compiler cannot prove. Before the fix that call site
# was skipped for good, the parameter kept only the array, and `count + 1` on
# the int 3 compiled as array arithmetic on whatever array row 3 named.
import numpy as np


class A:
    def step(self, x):
        return x * 2.0


class B:
    def __init__(self):
        self.parts = [A(), A()]

    def step(self, count):
        y = np.arange(4.0)
        for part in self.parts:
            y = part.step(y)
        return count + 1

    def pick(self, token):
        y = np.arange(10.0)
        for part in self.parts:
            y = part.step(y)
        return y[token]


def unknown():
    out = []
    out.insert(0, 3)
    return out


b = B()
print(b.step(unknown()[0]))
print(b.step(unknown()[0]) * 10)
print(b.pick(unknown()[0]))
