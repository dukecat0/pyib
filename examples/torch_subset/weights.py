"""Deterministic weights that do not depend on any framework's generator:
a 31-bit LCG, loaded with `copy_` under `no_grad`, so the same numbers reach
minitorch under CPython, minitorch compiled by pyib, and real PyTorch (swap
the import below for `import torch`)."""

import minitorch as torch


class Lcg:
    def __init__(self, seed):
        self.state = seed

    def uniform(self):
        self.state = (1103515245 * self.state + 12345) % 2147483648
        return self.state / 2147483648.0 * 2.0 - 1.0

    def values(self, count, scale):
        out = []
        for _ in range(count):
            out.append(self.uniform() * scale)
        return out


def count_of(shape):
    count = 1
    for extent in shape:
        count = count * extent
    return count


def fill_deterministic(model, seed):
    lcg = Lcg(seed)
    with torch.no_grad():
        for name, parameter in model.named_parameters():
            shape = tuple(parameter.shape)
            scale = 0.5 if len(shape) == 1 else 1.0 / (shape[len(shape) - 1] ** 0.5)
            values = torch.tensor(lcg.values(count_of(shape), scale)).reshape(shape)
            parameter.copy_(values)
