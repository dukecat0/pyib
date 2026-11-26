"""GPT-2 inference on a real Hugging Face checkpoint, inside pyib's subset.

    python3.12 examples/gpt2/prepare.py <checkpoint> /tmp/gpt2-prep
    python3.12 examples/gpt2/gpt2.py <checkpoint> /tmp/gpt2-prep        # CPython
    ./target/release/pyib --jit examples/gpt2/gpt2.py <checkpoint> /tmp/gpt2-prep

The same file is the implementation and its own reference, as in
examples/transformer: CPython runs it on real NumPy, pyib compiles it to native
code on its own ndarray kernels, and tests/gpt2_compare.py diffs the two (and,
when torch and transformers are installed, both against GPT2LMHeadModel).

The model follows transformers' GPT2LMHeadModel: token + position embeddings,
then per block LayerNorm -> causal multi-head attention -> residual and
LayerNorm -> tanh-GELU MLP -> residual, a final LayerNorm, and logits from the
tied embedding matrix. Classes mirror the HF module tree (GPT2Model, GPT2Block,
GPT2Attention, GPT2MLP) and tensors keep their HF names.

The weights come straight from the checkpoint's model.safetensors, through
safetensors.numpy.load_file -- native in pyib, the real package under CPython.
Tensors keep their stored dtype, so a float32 checkpoint (the Hub's) runs the
whole pass in float32 and a float64 one in float64. The hyperparameters come
from the checkpoint's config.json, through `json.load`. prepare.py supplies
the one thing the program cannot produce for itself yet, the tokenized
prompt. README.md lists every such workaround and what would remove it.
"""

import json
import sys
from pathlib import Path

import numpy as np
from safetensors.numpy import load_file

TOP_K = 10
NEW_TOKENS = 10


class GPT2Config:
    def __init__(self, n_layer, n_head, n_embd, vocab_size, n_ctx, eps):
        self.n_layer = n_layer
        self.n_head = n_head
        self.n_embd = n_embd
        self.vocab_size = vocab_size
        self.n_ctx = n_ctx
        self.eps = eps
        self.d_head = n_embd // n_head
        self.scale = 1.0 / float(np.sqrt(float(n_embd // n_head)))


def read_text(path):
    # Bound before the `with`: a local first assigned inside a with-block and
    # read after it compiles to LOAD_FAST_CHECK, which the bytecode frontend
    # does not lower.
    text = ""
    with path.open() as handle:
        text = handle.read()
    return text


def load_config(checkpoint):
    """GPT2Config from the checkpoint's config.json, refusing the variants this
    file does not implement rather than running them wrongly."""
    config = {}
    with (checkpoint / "config.json").open() as handle:
        config = json.load(handle)
    model_type = config.get("model_type", "gpt2")
    if model_type != "gpt2":
        raise ValueError("not a GPT-2 checkpoint: model_type " + str(model_type))
    activation = config.get("activation_function", "gelu_new")
    if activation != "gelu_new" and activation != "gelu_pytorch_tanh":
        raise ValueError("only the tanh GELU is implemented, not " + str(activation))
    if not config.get("tie_word_embeddings", True):
        raise ValueError("only a tied output head is implemented")
    n_embd = config["n_embd"]
    n_head = config["n_head"]
    if n_embd % n_head != 0:
        raise ValueError("n_embd is not a multiple of n_head")
    n_ctx = config.get("n_positions", config.get("n_ctx", 1024))
    return GPT2Config(config["n_layer"], n_head, n_embd, config["vocab_size"], n_ctx,
                      float(config.get("layer_norm_epsilon", 1e-5)))


def load_prompt(directory):
    return [int(field) for field in read_text(directory / "prompt.txt").split()]


class Loader:
    """Hands out a checkpoint's tensors by their HF names.

    GPT2LMHeadModel checkpoints prefix every name with `transformer.`; the ones
    on the Hub for openai-community/gpt2 do not. Both work. Only a tied output
    head is implemented, which is GPT-2's: an `lm_head.weight` of its own is
    refused rather than ignored.
    """

    def __init__(self, path):
        self.weights = load_file(str(path))
        self.prefix = ""
        if "transformer.wte.weight" in self.weights:
            self.prefix = "transformer."
        if "lm_head.weight" in self.weights:
            raise ValueError("an untied lm_head.weight is not supported")
        self.count = 0

    def get(self, name):
        self.count += 1
        return self.weights[self.prefix + name]


class LayerNorm:
    def __init__(self, loader, prefix, eps):
        self.weight = loader.get(prefix + ".weight")
        self.bias = loader.get(prefix + ".bias")
        self.eps = eps

    def forward(self, x):
        mu = np.mean(x, axis=1, keepdims=True)
        centred = x - mu
        var = np.mean(np.square(centred), axis=1, keepdims=True)
        return centred / np.sqrt(var + self.eps) * self.weight + self.bias


class Linear:
    """HF's Conv1D: the weight is stored (in, out), so the product is x @ W."""

    def __init__(self, loader, prefix):
        self.weight = loader.get(prefix + ".weight")
        self.bias = loader.get(prefix + ".bias")

    def forward(self, x):
        return np.matmul(x, self.weight) + self.bias


class GPT2Attention:
    """One fused projection to q, k and v, as HF stores and runs it, then each
    head's columns sliced out of the (T, 3 * n_embd) result.

    Each head's keys and values are kept (a KV cache), so generating a token
    runs one new position through the model instead of the whole sequence."""

    def __init__(self, loader, prefix, config):
        self.c_attn = Linear(loader, prefix + ".c_attn")
        self.c_proj = Linear(loader, prefix + ".c_proj")
        self.n_head = config.n_head
        self.n_embd = config.n_embd
        self.d_head = config.d_head
        self.scale = config.scale
        self.k_cache = []
        self.v_cache = []

    def forward(self, x, mask):
        """Causal attention over a whole prompt; starts a fresh cache."""
        qkv = self.c_attn.forward(x)
        self.k_cache = []
        self.v_cache = []
        heads = []
        for head in range(self.n_head):
            lo = head * self.d_head
            hi = lo + self.d_head
            q = qkv[:, lo:hi]
            k = qkv[:, self.n_embd + lo:self.n_embd + hi]
            v = qkv[:, 2 * self.n_embd + lo:2 * self.n_embd + hi]
            self.k_cache.append(k)
            self.v_cache.append(v)
            scores = np.matmul(q, k.T) * self.scale + mask
            heads.append(np.matmul(softmax_rows(scores), v))
        return self.c_proj.forward(np.concatenate(heads, axis=1))

    def step(self, x):
        """Attention for one new position, x of shape (1, n_embd). Its key and
        value join the cache, and its query attends to every cached position
        -- all of them at or before it, so there is nothing to mask."""
        qkv = self.c_attn.forward(x)
        heads = []
        for head in range(self.n_head):
            lo = head * self.d_head
            hi = lo + self.d_head
            q = qkv[:, lo:hi]
            k = np.concatenate([self.k_cache[head], qkv[:, self.n_embd + lo:self.n_embd + hi]], axis=0)
            v = np.concatenate([self.v_cache[head], qkv[:, 2 * self.n_embd + lo:2 * self.n_embd + hi]],
                               axis=0)
            self.k_cache[head] = k
            self.v_cache[head] = v
            scores = np.matmul(q, k.T) * self.scale
            heads.append(np.matmul(softmax_rows(scores), v))
        return self.c_proj.forward(np.concatenate(heads, axis=1))


class GPT2MLP:
    def __init__(self, loader, prefix):
        self.c_fc = Linear(loader, prefix + ".c_fc")
        self.c_proj = Linear(loader, prefix + ".c_proj")

    def forward(self, x):
        return self.c_proj.forward(gelu_new(self.c_fc.forward(x)))


class GPT2Block:
    def __init__(self, loader, prefix, config):
        self.ln_1 = LayerNorm(loader, prefix + ".ln_1", config.eps)
        self.attn = GPT2Attention(loader, prefix + ".attn", config)
        self.ln_2 = LayerNorm(loader, prefix + ".ln_2", config.eps)
        self.mlp = GPT2MLP(loader, prefix + ".mlp")

    def forward(self, x, mask):
        x = x + self.attn.forward(self.ln_1.forward(x), mask)
        return x + self.mlp.forward(self.ln_2.forward(x))

    def step(self, x):
        x = x + self.attn.step(self.ln_1.forward(x))
        return x + self.mlp.forward(self.ln_2.forward(x))


class GPT2LMHeadModel:
    def __init__(self, checkpoint, config):
        loader = Loader(checkpoint / "model.safetensors")
        self.config = config
        self.wte = loader.get("wte.weight")
        self.wpe = loader.get("wpe.weight")
        self.h = []
        for i in range(config.n_layer):
            self.h.append(GPT2Block(loader, "h." + str(i), config))
        self.ln_f = LayerNorm(loader, "ln_f", config.eps)
        self.tensor_count = loader.count
        self.length = 0

    def prefill(self, tokens):
        """Run the prompt, filling every layer's KV cache, and return the
        logits for the token after it: the last position only, since greedy
        decoding reads nothing else and the vocabulary product is the largest
        matmul in the model."""
        length = len(tokens)
        if length < 1:
            raise ValueError("need at least one token")
        if length > self.config.n_ctx:
            raise ValueError("sequence longer than the position table")
        # Integer indexing yields a row; there is no fancy indexing, so the
        # embedding lookup is a list of rows joined by np.stack.
        rows = [self.wte[token] for token in tokens]
        x = np.stack(rows) + self.wpe[0:length]
        mask = causal_mask(length)
        for block in self.h:
            x = block.forward(x, mask)
        self.length = length
        return self.logits(self.ln_f.forward(x), length - 1)

    def step(self, token):
        """Append one token after a prefill and return the logits for the one
        after it. Only the new position runs through the model."""
        if self.length >= self.config.n_ctx:
            raise ValueError("sequence longer than the position table")
        x = np.stack([self.wte[token]]) + self.wpe[self.length:self.length + 1]
        for block in self.h:
            x = block.step(x)
        self.length += 1
        return self.logits(self.ln_f.forward(x), 0)

    def logits(self, x, row):
        # The tied head. `.T` is a view in both runtimes, and pyib's matmul
        # reads a transposed contiguous operand in place rather than gathering
        # a 309 MB copy of the table on every call.
        return np.matmul(x[row], self.wte.T)


def softmax_rows(scores):
    peak = np.max(scores, axis=1, keepdims=True)
    weights = np.exp(scores - peak)
    return weights / np.sum(weights, axis=1, keepdims=True)


def causal_mask(length):
    """Additive mask, 0 on and below the diagonal and -1e30 above. Filled by
    assignment: there is no np.tril or np.where.

    float32, because adding a float64 mask to float32 scores would promote the
    whole forward pass to float64 (see gelu_new). Both values are exact in
    float32, and a float32 mask leaves float64 scores float64."""
    mask = np.zeros((length, length), dtype=np.float32)
    for i in range(length):
        for j in range(i + 1, length):
            mask[i, j] = -1.0e30
    return mask


def gelu_new(x):
    """GPT-2's tanh GELU. tanh is written through exp: there is no np.tanh.

    It is tanh(|z|) = (1 - e) / (1 + e) with e = exp(-2|z|), and the sign put
    back from z >= 0. examples/transformer's 2 / (1 + exp(-2z)) - 1 is the
    same function, but real GPT-2 activations reach |z| in the hundreds, where
    exp(-2z) overflows: NumPy returns inf with a RuntimeWarning (and the right
    answer), while pyib stops, since it does not implement floating-point
    warnings. exp(-2|z|) only ever underflows to 0, which both sides ignore.

    Every step keeps x's dtype. `np.multiply(z >= 0.0, 2.0)` would not: a bool
    array times a Python float is float64, and once one activation is float64
    every later product with a float32 weight converts the weight to float64
    first -- 309 MB for the vocabulary table on each call. Multiplying the
    bools by `two`, an array of x's dtype, keeps a float32 pass float32.
    """
    cubic = np.multiply(x, x) * x
    z = (cubic * 0.044715 + x) * 0.7978845608028654
    e = np.exp(np.abs(z) * -2.0)
    two = z * 0.0 + 2.0
    sign = np.multiply(z >= 0.0, two) - 1.0
    tanh_z = (1.0 - e) / (1.0 + e) * sign
    return (1.0 + tanh_z) * 0.5 * x


def top_k(row, width, k):
    """The k largest entries of a 1-D array as ([ids], [values]), descending,
    ties to the lower id like np.argmax. A scan, because there is no argmax or
    argsort; it compiles to a native loop."""
    ids = []
    values = []
    for i in range(width):
        value = float(row[i])
        if len(values) < k or value > values[len(values) - 1]:
            pos = len(values)
            while pos > 0 and values[pos - 1] < value:
                pos -= 1
            values.insert(pos, value)
            ids.insert(pos, i)
            if len(values) > k:
                values.pop()
                ids.pop()
    return (ids, values)


def join_ids(ids):
    return " ".join([str(i) for i in ids])


def main():
    if len(sys.argv) < 3:
        sys.stderr.write("usage: gpt2.py <checkpoint dir> <directory written by prepare.py> [new tokens]\n")
        return
    checkpoint = Path(sys.argv[1])
    prepared = Path(sys.argv[2])
    if not (prepared / "prompt.txt").exists():
        sys.stderr.write("missing " + str(prepared / "prompt.txt") + "; run prepare.py first\n")
        return
    config = load_config(checkpoint)
    prompt = load_prompt(prepared)
    model = GPT2LMHeadModel(checkpoint, config)

    print("config " + str(config.n_layer) + "L " + str(config.n_head) + "H n_embd="
          + str(config.n_embd) + " vocab=" + str(config.vocab_size))
    print("tensors " + str(model.tensor_count))
    print("prompt " + join_ids(prompt))

    new_tokens = NEW_TOKENS
    if len(sys.argv) > 3:
        new_tokens = int(sys.argv[3])

    best = top_k(model.prefill(prompt), config.vocab_size, TOP_K)
    ids = best[0]
    values = best[1]
    for rank in range(len(ids)):
        print("top " + str(rank) + " " + str(ids[rank]) + " " + str(values[rank]))

    # Greedy decoding through the cache: the prefill's best token first, then
    # one step per token, each feeding the token just chosen.
    generated = []
    if new_tokens > 0 and len(prompt) < config.n_ctx:
        generated.append(ids[0])
    while len(generated) < new_tokens and len(prompt) + len(generated) < config.n_ctx:
        step = top_k(model.step(generated[len(generated) - 1]), config.vocab_size, 1)
        generated.append(step[0][0])
    print("greedy " + join_ids(generated))


main()
