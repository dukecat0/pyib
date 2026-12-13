# An HF-style model: Module.__call__ forwarding *args/**kwargs to forward,
# a ModuleList (__len__/__iter__/__getitem__), submodules called through
# fields, an embedding gather, a dataclass output, parameter traversal via
# __dict__ and isinstance(x, np.ndarray), from_pretrained(**kwargs).
from dataclasses import dataclass
from typing import Optional

import numpy as np


class Config:
    def __init__(self, hidden_size=8, num_layers=2, vocab_size=16, **kwargs):
        self.hidden_size = hidden_size
        self.num_layers = num_layers
        self.vocab_size = vocab_size
        for key, value in kwargs.items():
            setattr(self, key, value)


class Module:
    def __call__(self, *args, **kwargs):
        return self.forward(*args, **kwargs)

    def parameters(self):
        out = []
        for name, value in self.__dict__.items():
            if isinstance(value, np.ndarray):
                out.append(value)
            elif isinstance(value, Module):
                out.extend(value.parameters())
            elif isinstance(value, ModuleList):
                for module in value:
                    out.extend(module.parameters())
        return out

    def num_parameters(self):
        return sum(p.size for p in self.parameters())


class ModuleList:
    def __init__(self, modules):
        self.modules = list(modules)

    def __len__(self):
        return len(self.modules)

    def __iter__(self):
        return iter(self.modules)

    def __getitem__(self, index):
        return self.modules[index]


class Linear(Module):
    def __init__(self, n_in, n_out, seed):
        self.weight = np.sin(np.arange(n_in * n_out, dtype=np.float64) + seed).reshape(n_in, n_out) * 0.1
        self.bias = np.zeros(n_out)

    def forward(self, x):
        return x @ self.weight + self.bias


class Block(Module):
    def __init__(self, config, index):
        self.index = index
        self.fc1 = Linear(config.hidden_size, config.hidden_size * 2, seed=index * 2)
        self.fc2 = Linear(config.hidden_size * 2, config.hidden_size, seed=index * 2 + 1)

    def forward(self, hidden, scale: Optional[float] = None):
        out = self.fc2(np.tanh(self.fc1(hidden)))
        if scale is not None:
            out = out * scale
        return hidden + out


@dataclass
class ModelOutput:
    last_hidden_state: np.ndarray
    hidden_states: Optional[list] = None


class Model(Module):
    def __init__(self, config):
        self.config = config
        self.embed = np.arange(config.vocab_size * config.hidden_size, dtype=np.float64).reshape(
            config.vocab_size, config.hidden_size) / 100.0
        self.layers = ModuleList(Block(config, i) for i in range(config.num_layers))

    @classmethod
    def from_pretrained(cls, name, **kwargs):
        config = Config(**kwargs)
        return cls(config)

    def forward(self, input_ids, output_hidden_states=False, **kwargs):
        hidden = self.embed[np.array(input_ids)]
        states = [hidden] if output_hidden_states else None
        for i, layer in enumerate(self.layers):
            hidden = layer(hidden, scale=kwargs.get("scale"))
            if states is not None:
                states.append(hidden)
        return ModelOutput(last_hidden_state=hidden, hidden_states=states)


model = Model.from_pretrained("tiny", hidden_size=4, num_layers=3, vocab_size=10)
print(len(model.layers), model.layers[1].index, model.num_parameters())
out = model([1, 2, 3], output_hidden_states=True, scale=0.5)
print(out.last_hidden_state.shape, len(out.hidden_states))
print(out.last_hidden_state.round(4))
plain = model(input_ids=[0, 9])
print(plain.hidden_states is None, round(float(plain.last_hidden_state.sum()), 6))
