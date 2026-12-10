"""A small classifier written against the PyTorch API. Run with CPython
(minitorch over NumPy) or compile with pyib; swap the three imports for
`import torch`, `from torch import nn` and `import torch.nn.functional as F`
to run it on PyTorch itself."""

import minitorch as torch
from minitorch import nn
import minitorch.functional as F

from weights import Lcg, fill_deterministic


class Classifier(nn.Module):
    def __init__(self, features, hidden, classes):
        super().__init__()
        self.body = nn.Sequential(
            nn.Linear(features, hidden),
            nn.ReLU(),
            nn.Linear(hidden, hidden),
            nn.GELU(approximate="tanh"),
        )
        self.norm = nn.LayerNorm(hidden)
        self.head = nn.Linear(hidden, classes)

    def forward(self, x):
        return self.head(self.norm(self.body(x)))


def show(label, tensor):
    row = []
    for value in tensor.reshape(-1).tolist():
        row.append(f"{value:.6f}")
    print(label, " ".join(row))


def main():
    model = Classifier(8, 16, 4)
    fill_deterministic(model, 7)
    model.eval()
    print(model)
    total = 0
    for name, parameter in model.named_parameters():
        total = total + parameter.numel()
        print(name, tuple(parameter.shape))
    print("parameters", total)

    lcg = Lcg(123)
    x = torch.tensor(lcg.values(5 * 8, 2.0)).reshape(5, 8)
    labels = torch.tensor([0, 3, 1, 2, 3])
    with torch.no_grad():
        logits = model(x)
        probs = F.softmax(logits, dim=-1)
        loss = F.cross_entropy(logits, labels)
    print("shape", tuple(logits.shape), logits.dtype)
    show("logits", logits)
    show("probs", probs)
    show("prob_sum", probs.sum(dim=-1))
    print("argmax", probs.argmax(dim=-1).tolist())
    show("loss", loss)
    values, indices = logits.max(dim=1)
    show("max", values)
    print("max_index", indices.tolist())
    hidden = model.body(x)
    show("hidden_mean", hidden.mean(dim=0)[:4])
    show("hidden_std", hidden.std(dim=0)[:4])

    state = model.state_dict()
    copy = Classifier(8, 16, 4)
    copy.load_state_dict(state)
    copy.eval()
    with torch.no_grad():
        again = copy(x)
    print("reload_match", torch.allclose(again, logits))


main()
