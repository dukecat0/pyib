"""A torch.nn.Module-shaped tree: named_parameters through recursive
`yield from` over children read from a dict, train()/eval(), a property,
__repr__ with type(self).__name__; objects with __eq__/__hash__ in a set;
an exception subclass named through type(e).__name__; enumerate(start=)."""
import math


class Module:
    def __init__(self):
        self._modules = {}
        self._params = {}
        self.training = True

    def register(self, name, module):
        self._modules[name] = module

    def add_param(self, name, value):
        self._params[name] = value

    def named_parameters(self, prefix=""):
        for name, value in self._params.items():
            yield prefix + name, value
        for name, child in self._modules.items():
            yield from child.named_parameters(prefix + name + ".")

    def train(self, mode=True):
        self.training = mode
        for child in self._modules.values():
            child.train(mode)
        return self

    def eval(self):
        return self.train(False)

    @property
    def num_parameters(self):
        return sum(len(v) for _, v in self.named_parameters())

    def __repr__(self):
        inner = ", ".join(f"{k}={v!r}" for k, v in self._modules.items())
        return f"{type(self).__name__}({inner})"


class Linear(Module):
    def __init__(self, n_in, n_out):
        super().__init__()
        self.add_param("weight", [0.0] * (n_in * n_out))
        self.add_param("bias", [0.0] * n_out)


class MLP(Module):
    def __init__(self):
        super().__init__()
        self.register("fc1", Linear(4, 8))
        self.register("fc2", Linear(8, 2))


model = MLP().eval()
print(model, model.num_parameters, model.training, model._modules["fc1"].training)
for name, p in model.named_parameters():
    print(name, len(p))


class Token:
    def __init__(self, text, kind):
        self.text, self.kind = text, kind

    def __eq__(self, other):
        return isinstance(other, Token) and (self.text, self.kind) == (other.text, other.kind)

    def __hash__(self):
        return hash((self.text, self.kind))


toks = {Token("a", 1), Token("a", 1), Token("b", 2)}
print(len(toks), Token("a", 1) in toks)


class ConfigError(ValueError):
    pass


def check(v):
    if v < 0:
        raise ConfigError(f"negative: {v}")
    return math.sqrt(v)


for v in (4, -1):
    try:
        print(check(v))
    except ValueError as e:
        print(type(e).__name__, e)
    finally:
        print("checked", v)
for i, w in enumerate(["x", "y"], start=1):
    print(i, w)
