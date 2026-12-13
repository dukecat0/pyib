"""A subset of the PyTorch API in plain Python over NumPy, written so that
pyib compiles it: `import minitorch as torch` in place of `import torch`.
See examples/torch_subset/README.md for what it covers."""

from minitorch import functional
from minitorch import nn
from minitorch.core import (
    DTYPES,
    Generator,
    Tensor,
    allclose,
    arange,
    argmax,
    as_tensor,
    bool_,
    cat,
    dtype,
    exp,
    eye,
    float32,
    float64,
    from_numpy,
    full,
    int64,
    is_grad_enabled,
    linspace,
    log,
    manual_seed,
    matmul,
    mean,
    narrow,
    no_grad,
    ones,
    ones_like,
    rand,
    randint,
    randn,
    relu,
    sigmoid,
    softmax,
    sqrt,
    stack,
    sum,
    tanh,
    tensor,
    tril,
    triu,
    where,
    zeros,
    zeros_like,
)

float = float32
double = float64
long = int64
bool = bool_
