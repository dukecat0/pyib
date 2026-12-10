"""`torch.nn`: Module with its parameter and submodule registry, and the
layers a small MLP or transformer is built from."""

import math

import numpy as np

from minitorch import functional as F
from minitorch.core import Tensor, rand_shape, randn_shape


class Parameter(Tensor):
    def __init__(self, data, requires_grad=True):
        if isinstance(data, Tensor):
            data = data.data
        super().__init__(data, requires_grad)

    def __repr__(self):
        return "Parameter containing:\n" + super().__repr__()


def uniform_parameter(shape, bound):
    values = rand_shape(shape).data
    return Parameter((values * 2.0 - 1.0) * bound)


class Module:
    def __init__(self):
        object.__setattr__(self, "_parameters", {})
        object.__setattr__(self, "_buffers", {})
        object.__setattr__(self, "_modules", {})
        object.__setattr__(self, "training", True)

    def __setattr__(self, name, value):
        # Parameters and submodules are registered for traversal and also
        # stored as ordinary attributes. PyTorch keeps them out of the
        # instance dict and finds them through `__getattr__`; storing them
        # here gives the same reads, and lets pyib type `self.fc` as an
        # instance instead of whatever `__getattr__` might return.
        if isinstance(value, Parameter):
            self._parameters[name] = value
        elif isinstance(value, Module):
            self._modules[name] = value
        elif name in self._buffers:
            self._buffers[name] = value
        object.__setattr__(self, name, value)

    def __getattr__(self, name):
        if name in self._parameters:
            return self._parameters[name]
        if name in self._buffers:
            return self._buffers[name]
        if name in self._modules:
            return self._modules[name]
        raise AttributeError(name)

    def register_buffer(self, name, value):
        self._buffers[name] = value

    def __call__(self, *args):
        return self.forward(*args)

    def forward(self, *args):
        raise NotImplementedError("forward")

    # -- traversal ----------------------------------------------------------

    def named_children(self):
        out = []
        for name in self._modules:
            out.append((name, self._modules[name]))
        return out

    def children(self):
        out = []
        for name in self._modules:
            out.append(self._modules[name])
        return out

    def named_modules(self, prefix=""):
        out = [(prefix, self)]
        for name in self._modules:
            child_prefix = name if prefix == "" else prefix + "." + name
            for item in self._modules[name].named_modules(child_prefix):
                out.append(item)
        return out

    def modules(self):
        out = []
        for item in self.named_modules():
            out.append(item[1])
        return out

    def named_parameters(self, prefix=""):
        out = []
        for name in self._parameters:
            out.append((name if prefix == "" else prefix + "." + name, self._parameters[name]))
        for name in self._modules:
            child_prefix = name if prefix == "" else prefix + "." + name
            for item in self._modules[name].named_parameters(child_prefix):
                out.append(item)
        return out

    def parameters(self):
        out = []
        for item in self.named_parameters():
            out.append(item[1])
        return out

    def named_buffers(self, prefix=""):
        out = []
        for name in self._buffers:
            out.append((name if prefix == "" else prefix + "." + name, self._buffers[name]))
        for name in self._modules:
            child_prefix = name if prefix == "" else prefix + "." + name
            for item in self._modules[name].named_buffers(child_prefix):
                out.append(item)
        return out

    # -- state --------------------------------------------------------------

    def state_dict(self):
        out = {}
        for item in self.named_parameters():
            out[item[0]] = item[1]
        for item in self.named_buffers():
            out[item[0]] = item[1]
        return out

    def load_state_dict(self, state):
        own = self.state_dict()
        for key in state:
            if key not in own:
                raise KeyError("unexpected key in state_dict: " + key)
        for key in own:
            if key not in state:
                raise KeyError("missing key in state_dict: " + key)
            target = own[key]
            source = state[key]
            if isinstance(source, Tensor):
                source = source.data
            if tuple(source.shape) != tuple(target.data.shape):
                raise ValueError("size mismatch for " + key)
            target.data = source.astype(target.data.dtype)
        return self

    def train(self, mode=True):
        for module in self.modules():
            object.__setattr__(module, "training", mode)
        return self

    def eval(self):
        return self.train(False)

    def requires_grad_(self, requires_grad=True):
        for parameter in self.parameters():
            parameter.requires_grad = requires_grad
        return self

    # -- display ------------------------------------------------------------

    def extra_repr(self):
        return ""

    def __repr__(self):
        name = type(self).__name__
        children = self.named_children()
        if len(children) == 0:
            return name + "(" + self.extra_repr() + ")"
        lines = [name + "("]
        for item in children:
            child = repr(item[1]).replace("\n", "\n  ")
            lines.append("  (" + item[0] + "): " + child)
        lines.append(")")
        return "\n".join(lines)


class Identity(Module):
    def forward(self, input):
        return input


class Linear(Module):
    def __init__(self, in_features, out_features, bias=True):
        super().__init__()
        self.in_features = in_features
        self.out_features = out_features
        bound = 1.0 / math.sqrt(in_features)
        self.weight = uniform_parameter((out_features, in_features), bound)
        if bias:
            self.bias = uniform_parameter((out_features,), bound)
        else:
            object.__setattr__(self, "bias", None)

    def forward(self, input):
        return F.linear(input, self.weight, self.bias)

    def extra_repr(self):
        return ("in_features=" + str(self.in_features) + ", out_features=" + str(self.out_features)
                + ", bias=" + str(self.bias is not None))


class ReLU(Module):
    def forward(self, input):
        return F.relu(input)


class GELU(Module):
    def __init__(self, approximate="none"):
        super().__init__()
        self.approximate = approximate

    def forward(self, input):
        return F.gelu(input, self.approximate)

    def extra_repr(self):
        return "approximate='" + self.approximate + "'"


class SiLU(Module):
    def forward(self, input):
        return F.silu(input)


class Tanh(Module):
    def forward(self, input):
        return input.tanh()


class Sigmoid(Module):
    def forward(self, input):
        return input.sigmoid()


class Softmax(Module):
    def __init__(self, dim=-1):
        super().__init__()
        self.dim = dim

    def forward(self, input):
        return input.softmax(self.dim)

    def extra_repr(self):
        return "dim=" + str(self.dim)


class Dropout(Module):
    def __init__(self, p=0.5):
        super().__init__()
        self.p = p

    def forward(self, input):
        return F.dropout(input, self.p, self.training)

    def extra_repr(self):
        return "p=" + str(self.p)


class Flatten(Module):
    def __init__(self, start_dim=1, end_dim=-1):
        super().__init__()
        self.start_dim = start_dim
        self.end_dim = end_dim

    def forward(self, input):
        return input.flatten(self.start_dim, self.end_dim)


class Embedding(Module):
    def __init__(self, num_embeddings, embedding_dim):
        super().__init__()
        self.num_embeddings = num_embeddings
        self.embedding_dim = embedding_dim
        self.weight = Parameter(randn_shape((num_embeddings, embedding_dim)))

    def forward(self, input):
        return F.embedding(input, self.weight)

    def extra_repr(self):
        return str(self.num_embeddings) + ", " + str(self.embedding_dim)


class LayerNorm(Module):
    def __init__(self, normalized_shape, eps=1e-05):
        super().__init__()
        if isinstance(normalized_shape, int):
            normalized_shape = (normalized_shape,)
        self.normalized_shape = tuple(normalized_shape)
        self.eps = eps
        self.weight = Parameter(np.ones(self.normalized_shape, dtype=np.float32))
        self.bias = Parameter(np.zeros(self.normalized_shape, dtype=np.float32))

    def forward(self, input):
        return F.layer_norm(input, self.normalized_shape, self.weight, self.bias, self.eps)

    def extra_repr(self):
        return str(self.normalized_shape) + ", eps=" + str(self.eps)


class Sequential(Module):
    def __init__(self, *modules):
        super().__init__()
        for index in range(len(modules)):
            self._modules[str(index)] = modules[index]

    def forward(self, input):
        for name in self._modules:
            input = self._modules[name](input)
        return input

    def __getitem__(self, index):
        keys = list(self._modules)
        return self._modules[keys[index]]

    def __len__(self):
        return len(self._modules)

    def append(self, module):
        self._modules[str(len(self._modules))] = module
        return self


class ModuleList(Module):
    def __init__(self, modules=None):
        super().__init__()
        if modules is not None:
            for module in modules:
                self.append(module)

    def append(self, module):
        self._modules[str(len(self._modules))] = module
        return self

    def __getitem__(self, index):
        if index < 0:
            index = index + len(self._modules)
        return self._modules[str(index)]

    def __len__(self):
        return len(self._modules)

    def __iter__(self):
        return iter(self.children())

