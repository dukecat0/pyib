"""`torch.nn.functional`: the stateless half of the layers in `nn`."""

import math

import numpy as np

from minitorch.core import Tensor, rand_shape, unwrap


def relu(input):
    return Tensor(np.maximum(input.data, 0).astype(input.data.dtype))


def gelu(input, approximate="none"):
    x = input.data
    if approximate == "tanh":
        inner = math.sqrt(2.0 / math.pi) * (x + 0.044715 * x * x * x)
        return Tensor((0.5 * x * (1.0 + np.tanh(inner))).astype(x.dtype))
    return Tensor((0.5 * x * (1.0 + erf(x / math.sqrt(2.0)))).astype(x.dtype))


def erf(x):
    # Abramowitz and Stegun 7.1.26, absolute error below 1.5e-7: NumPy has
    # no erf, and float32 resolution is about the same.
    sign = np.where(x < 0, -1.0, 1.0)
    a = np.abs(x)
    t = 1.0 / (1.0 + 0.3275911 * a)
    poly = t * (0.254829592 + t * (-0.284496736 + t * (1.421413741 + t * (-1.453152027 + t * 1.061405429))))
    return sign * (1.0 - poly * np.exp(-a * a))


def silu(input):
    x = input.data
    return Tensor((x / (1.0 + np.exp(-x))).astype(x.dtype))


def sigmoid(input):
    return input.sigmoid()


def tanh(input):
    return input.tanh()


def softmax(input, dim):
    return input.softmax(dim)


def log_softmax(input, dim):
    return input.log_softmax(dim)


def linear(input, weight, bias=None):
    out = np.matmul(input.data, weight.data.T)
    if bias is not None:
        out = out + bias.data
    return Tensor(out)


def layer_norm(input, normalized_shape, weight=None, bias=None, eps=1e-05):
    x = input.data
    axes = len(normalized_shape)
    flat = x.reshape(x.shape[:x.ndim - axes] + (-1,))
    mean = flat.mean(axis=-1, keepdims=True)
    centered = flat - mean
    var = (centered * centered).mean(axis=-1, keepdims=True)
    out = (centered / np.sqrt(var + eps)).reshape(x.shape)
    if weight is not None:
        out = out * weight.data
    if bias is not None:
        out = out + bias.data
    return Tensor(out.astype(x.dtype))


def embedding(input, weight):
    return Tensor(weight.data[input.data])


def dropout(input, p=0.5, training=True):
    if not training or p == 0.0:
        return input
    keep = rand_shape(input.data.shape).data >= p
    return Tensor((np.where(keep, input.data, 0) / (1.0 - p)).astype(input.data.dtype))


def one_hot(input, num_classes):
    out = np.zeros(input.data.shape + (num_classes,), dtype=np.int64)
    flat = out.reshape(-1, num_classes)
    labels = input.data.reshape(-1)
    for i in range(labels.shape[0]):
        flat[i, int(labels[i])] = 1
    return Tensor(flat.reshape(out.shape))


def cross_entropy(input, target):
    logp = input.log_softmax(-1).data
    labels = target.data
    total = 0.0
    for i in range(labels.shape[0]):
        total = total - float(logp[i, int(labels[i])])
    return Tensor(np.array(total / labels.shape[0], dtype=logp.dtype))


def mse_loss(input, target):
    diff = input.data - unwrap(target)
    return Tensor(np.array((diff * diff).mean(), dtype=input.data.dtype))


def scaled_dot_product_attention(query, key, value, attn_mask=None, is_causal=False):
    scale = 1.0 / math.sqrt(query.data.shape[-1])
    scores = np.matmul(query.data, np.swapaxes(key.data, -1, -2)) * scale
    if is_causal:
        length = scores.shape[-1]
        future = np.arange(length).reshape(1, length) > np.arange(scores.shape[-2]).reshape(-1, 1)
        scores = np.where(future, -np.inf, scores)
    if attn_mask is not None:
        scores = np.where(attn_mask.data, scores, -np.inf)
    weights = Tensor(scores.astype(query.data.dtype)).softmax(-1)
    return Tensor(np.matmul(weights.data, value.data))
