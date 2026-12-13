"""A GPT-style attention block in NumPy, the way HF reference code writes it:
fused qkv projection split three ways, heads split and transposed with
reshape/transpose/swapaxes, a causal mask from np.triu and np.full, masked
softmax over the last axis, and a layer norm with var(keepdims=True)."""
import numpy as np


def layer_norm(x, gamma, beta, eps=1e-5):
    mean = x.mean(axis=-1, keepdims=True)
    var = x.var(axis=-1, keepdims=True)
    return (x - mean) / np.sqrt(var + eps) * gamma + beta


def softmax(x):
    shifted = x - x.max(axis=-1, keepdims=True)
    e = np.exp(shifted)
    return e / e.sum(axis=-1, keepdims=True)


class Attention:
    def __init__(self, hidden, heads, seed):
        self.hidden = hidden
        self.heads = heads
        self.head_dim = hidden // heads
        size = hidden * 3 * hidden
        w = (np.arange(size, dtype=np.float64) % 7 - 3.0) * 0.05 + seed
        self.w_qkv = w.reshape(hidden, 3 * hidden)
        self.w_out = np.full((hidden, hidden), 0.02) + np.triu(np.ones((hidden, hidden))) * 0.01
        self.gamma = np.ones(hidden)
        self.beta = np.zeros_like(self.gamma)

    def split_heads(self, x):
        batch, seq, _ = x.shape
        return x.reshape(batch, seq, self.heads, self.head_dim).transpose(0, 2, 1, 3)

    def __call__(self, x):
        batch, seq, _ = x.shape
        h = layer_norm(x, self.gamma, self.beta)
        q, k, v = np.split(h @ self.w_qkv, 3, axis=-1)
        q, k, v = self.split_heads(q), self.split_heads(k), self.split_heads(v)
        scores = q @ k.swapaxes(-1, -2) / np.sqrt(self.head_dim)
        causal = np.triu(np.full((seq, seq), -1e9), k=1)
        scores = scores + causal[None, None, :, :]
        probs = softmax(scores)
        context = (probs @ v).transpose(0, 2, 1, 3).reshape(batch, seq, self.hidden)
        return x + context @ self.w_out, probs


x = (np.arange(2 * 4 * 8, dtype=np.float64).reshape(2, 4, 8) % 5) * 0.1
attn = Attention(8, 2, 0.01)
out, probs = attn(x)
print(out.shape, probs.shape)
print(np.round(out[0, -1], 6))
print(np.round(probs[1, 0], 4))
print(np.round(probs[..., -1, :].sum(axis=-1), 6))
print(np.all(np.triu(probs[0, 0], k=1) == 0.0))
print(np.round(out.std(axis=-1), 6))
