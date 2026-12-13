"""Calling an instance held in an attribute: `self.fc(x)` where `fc` is an
instance whose class (or a base) defines `__call__`, the shape of
torch.nn.Module's forward chain. Also a value of unknown type whose
`__call__` cannot take the call's arguments, which is CPython's TypeError at
run time rather than a refusal of the whole program."""


class Module:
    def __call__(self, x):
        return self.forward(x)


class Linear(Module):
    def __init__(self, weight):
        self.weight = weight

    def forward(self, x):
        return x * self.weight


class Net(Module):
    def __init__(self):
        self.fc1 = Linear(3)
        self.fc2 = Linear(5)

    def forward(self, x):
        return self.fc2(self.fc1(x)) + 1


class Holder:
    def __init__(self, inner):
        self.inner = inner

    def run(self, x):
        return self.inner(x)


class Plain:
    def __call__(self, x):
        return x - 1


net = Net()
print(net(2))
print(Holder(net).run(1), Holder(Plain()).run(10))


def zero():
    return 0


def pick(flag):
    if flag:
        return Plain()
    return zero


for flag in (False, True):
    f = pick(flag)
    try:
        print(f())
    except TypeError:
        print("TypeError", flag)
