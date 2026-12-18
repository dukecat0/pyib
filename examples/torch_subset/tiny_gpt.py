"""A two-layer GPT written the way PyTorch code usually is: nn.Module
subclasses, multi-head attention through view/transpose, a causal mask kept as
a buffer and applied with masked_fill, greedy decoding with argmax and cat.
Run with CPython (minitorch over NumPy) or compile with pyib."""

import math

import minitorch as torch
from minitorch import nn
import minitorch.functional as F

from weights import fill_deterministic

VOCAB = 16
CONTEXT = 12
WIDTH = 32
HEADS = 4
LAYERS = 2


class CausalSelfAttention(nn.Module):
    def __init__(self, width, heads, context):
        super().__init__()
        self.heads = heads
        self.qkv = nn.Linear(width, 3 * width)
        self.proj = nn.Linear(width, width)
        self.register_buffer("mask", torch.tril(torch.ones(context, context)).view(1, 1, context, context))

    def forward(self, x):
        batch, steps, width = x.shape
        head = width // self.heads
        q, k, v = self.qkv(x).split(width, dim=2)
        q = q.view(batch, steps, self.heads, head).transpose(1, 2)
        k = k.view(batch, steps, self.heads, head).transpose(1, 2)
        v = v.view(batch, steps, self.heads, head).transpose(1, 2)
        scores = (q @ k.transpose(-2, -1)) * (1.0 / math.sqrt(head))
        scores = scores.masked_fill(self.mask[:, :, :steps, :steps] == 0, float("-inf"))
        weights = F.softmax(scores, dim=-1)
        out = (weights @ v).transpose(1, 2).contiguous().view(batch, steps, width)
        return self.proj(out)


class Block(nn.Module):
    def __init__(self, width, heads, context):
        super().__init__()
        self.ln_1 = nn.LayerNorm(width)
        self.attn = CausalSelfAttention(width, heads, context)
        self.ln_2 = nn.LayerNorm(width)
        self.mlp = nn.Sequential(nn.Linear(width, 4 * width), nn.GELU(), nn.Linear(4 * width, width))

    def forward(self, x):
        x = x + self.attn(self.ln_1(x))
        return x + self.mlp(self.ln_2(x))


class TinyGPT(nn.Module):
    def __init__(self):
        super().__init__()
        self.wte = nn.Embedding(VOCAB, WIDTH)
        self.wpe = nn.Embedding(CONTEXT, WIDTH)
        self.blocks = nn.ModuleList([Block(WIDTH, HEADS, CONTEXT) for _ in range(LAYERS)])
        self.ln_f = nn.LayerNorm(WIDTH)
        self.head = nn.Linear(WIDTH, VOCAB, bias=False)

    def forward(self, idx):
        steps = idx.shape[1]
        positions = torch.arange(steps).unsqueeze(0)
        x = self.wte(idx) + self.wpe(positions)
        for block in self.blocks:
            x = block(x)
        return self.head(self.ln_f(x))

    def generate(self, idx, count):
        for _ in range(count):
            window = idx[:, -CONTEXT:]
            logits = self(window)
            nxt = logits[:, -1, :].argmax(dim=-1, keepdim=True)
            idx = torch.cat([idx, nxt], dim=1)
        return idx


def main():
    model = TinyGPT()
    fill_deterministic(model, 2024)
    model.eval()
    total = 0
    for parameter in model.parameters():
        total = total + parameter.numel()
    print("parameters", total)
    print("buffers", [name for name, _ in model.named_buffers()])
    prompt = torch.tensor([[1, 5, 9, 2, 7]])
    with torch.no_grad():
        logits = model(prompt)
        print("logits shape", tuple(logits.shape))
        last = logits[0, -1]
        for i in range(VOCAB):
            print("logit", i, f"{last[i].item():.6f}")
        probs = F.softmax(last, dim=-1)
        print("prob_sum", f"{probs.sum().item():.6f}")
        out = model.generate(prompt, 10)
    print("generated", out[0].tolist())


main()
