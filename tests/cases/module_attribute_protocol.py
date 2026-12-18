"""A torch.nn.Module-shaped program: `__setattr__` files parameters and
submodules into registry dicts, `__getattr__` reads them back, calls go
through `__call__` to `forward`, `setattr` names submodules at run time, and
`hasattr`/`getattr` with run-time names consult `__getattr__`."""


class Parameter:
    def __init__(self, data):
        self.data = data


class Module:
    def __init__(self):
        super().__setattr__("training", True)
        super().__setattr__("_parameters", {})
        super().__setattr__("_modules", {})

    def __setattr__(self, name, value):
        if isinstance(value, Parameter):
            self._parameters[name] = value
        elif isinstance(value, Module):
            self._modules[name] = value
        else:
            object.__setattr__(self, name, value)

    def __getattr__(self, name):
        if name in self._parameters:
            return self._parameters[name]
        if name in self._modules:
            return self._modules[name]
        raise AttributeError(name)

    def __call__(self, *args):
        return self.forward(*args)

    def named_parameters(self, prefix=""):
        for name, p in self._parameters.items():
            yield prefix + name, p
        for name, m in self._modules.items():
            yield from m.named_parameters(prefix + name + ".")

    def train(self, mode=True):
        self.training = mode
        for m in self._modules.values():
            m.train(mode)
        return self


class Linear(Module):
    def __init__(self, w, b):
        super().__init__()
        self.weight = Parameter(w)
        self.bias = Parameter(b)
        self.note = "linear"

    def forward(self, x):
        return x * self.weight.data + self.bias.data


class Sequential(Module):
    def __init__(self, *mods):
        super().__init__()
        for i, m in enumerate(mods):
            setattr(self, str(i), m)

    def forward(self, x):
        for m in self._modules.values():
            x = m(x)
        return x


class Net(Module):
    def __init__(self):
        super().__init__()
        self.body = Sequential(Linear(2, 1), Linear(3, -1))
        self.head = Linear(10, 0)
        self.scale = 0.5

    def forward(self, x):
        return self.head(self.body(x)) * self.scale


net = Net()
print(net(1.0))
print([n for n, _ in net.named_parameters()])
print(sorted(net._modules), net.scale, net.head.note)
net.train(False)
print(net.training, net.body.training, net.head.training)
try:
    net.missing
except AttributeError as e:
    print("AttributeError", e)
print(hasattr(net, "weight"), hasattr(net.head, "weight"), hasattr(net.head, "note"))
name = "bias"
print(getattr(net.head, name).data, getattr(net, name, "none"))
for key in ("0", "1"):
    print(key, getattr(net.body, key).weight.data)


class Lazy:
    def __getattr__(self, name):
        if name == "boom":
            raise ValueError("boom")
        raise AttributeError(name)


try:
    hasattr(Lazy(), "boom")
except ValueError as e:
    print("ValueError", e)
try:
    getattr(Lazy(), "gone")
except AttributeError as e:
    print("AttributeError", e)
