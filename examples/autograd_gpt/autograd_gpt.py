"""A tiny GPT trained from scratch in pure Python, with its own autograd.

No NumPy and no imports beyond `math`: every number in the model is a
`Value`, a scalar that records the operation that made it, and `backward()`
walks that graph in reverse to fill in gradients. The model is a one-layer
decoder-only transformer (token and position embeddings, RMSNorm, causal
multi-head attention with a key/value cache, a ReLU MLP, a language-model
head). It learns to spell a short list of words one character at a time with
Adam, then samples new ones.

Every random number comes from the small LCG below, so CPython and a compiled
build start from the same weights and draw the same samples.

    python3.12 examples/autograd_gpt/autograd_gpt.py [steps]
"""
import math
import sys


# ---------------------------------------------------------------- randomness

class Rng:
    def __init__(self, seed):
        self.state = seed % 2147483648

    def next_int(self):
        self.state = (self.state * 1103515245 + 12345) % 2147483648
        return self.state

    def uniform(self):
        return (self.next_int() + 0.5) / 2147483648.0

    def gauss(self, std):
        u1 = self.uniform()
        u2 = self.uniform()
        return std * math.sqrt(-2.0 * math.log(u1)) * math.cos(2.0 * math.pi * u2)

    def choice_weighted(self, weights):
        total = 0.0
        for w in weights:
            total += w
        r = self.uniform() * total
        acc = 0.0
        for i in range(len(weights)):
            acc += weights[i]
            if r < acc:
                return i
        return len(weights) - 1


# ------------------------------------------------------------------ autograd

class Value:
    """A scalar in the computation graph.

    `children` are the inputs it was computed from and `local_grads` the
    derivative of this value with respect to each of them, so the chain rule
    in `backward` is one multiply-add per edge.
    """

    def __init__(self, data, children=(), local_grads=()):
        self.data = data
        self.grad = 0.0
        self.children = children
        self.local_grads = local_grads
        self.mark = 0

    def __add__(self, other):
        if not isinstance(other, Value):
            return Value(self.data + other, (self,), (1.0,))
        return Value(self.data + other.data, (self, other), (1.0, 1.0))

    def __radd__(self, other):
        return self + other

    def __mul__(self, other):
        if not isinstance(other, Value):
            return Value(self.data * other, (self,), (other,))
        return Value(self.data * other.data, (self, other), (other.data, self.data))

    def __rmul__(self, other):
        return self * other

    def __neg__(self):
        return self * -1.0

    def __sub__(self, other):
        return self + (-other)

    def __rsub__(self, other):
        return (-self) + other

    def __pow__(self, exponent):
        return Value(self.data ** exponent, (self,), (exponent * self.data ** (exponent - 1),))

    def __truediv__(self, other):
        if not isinstance(other, Value):
            return self * (1.0 / other)
        return self * other ** -1.0

    def exp(self):
        e = math.exp(self.data)
        return Value(e, (self,), (e,))

    def log(self):
        return Value(math.log(self.data), (self,), (1.0 / self.data,))

    def relu(self):
        if self.data > 0.0:
            return Value(self.data, (self,), (1.0,))
        return Value(0.0, (self,), (0.0,))

    def backward(self, epoch):
        """Reverse-mode sweep. `epoch` is a number no node carries yet, so a
        node is visited once per sweep without a set of seen nodes."""
        order = []
        stack = [(self, False)]
        while stack:
            node, expanded = stack.pop()
            if expanded:
                order.append(node)
                continue
            if node.mark == epoch:
                continue
            node.mark = epoch
            stack.append((node, True))
            for child in node.children:
                if child.mark != epoch:
                    stack.append((child, False))
        self.grad = 1.0
        for i in range(len(order) - 1, -1, -1):
            node = order[i]
            for j in range(len(node.children)):
                node.children[j].grad += node.local_grads[j] * node.grad


def total(values):
    acc = values[0]
    for i in range(1, len(values)):
        acc = acc + values[i]
    return acc


# --------------------------------------------------------------------- model

class Config:
    def __init__(self, vocab_size):
        self.vocab_size = vocab_size
        self.n_embd = 16
        self.n_head = 4
        self.head_dim = 4
        self.block_size = 10


def matrix(rng, rows, cols, std):
    return [[Value(rng.gauss(std)) for _ in range(cols)] for _ in range(rows)]


def linear(x, w):
    """`w` is (out, in): one dot product per output row."""
    out = []
    for row in w:
        acc = row[0] * x[0]
        for i in range(1, len(x)):
            acc = acc + row[i] * x[i]
        out.append(acc)
    return out


def rmsnorm(x):
    ms = total([xi * xi for xi in x]) / len(x)
    scale = (ms + 1e-5) ** -0.5
    return [xi * scale for xi in x]


def softmax(logits):
    peak = logits[0].data
    for v in logits:
        if v.data > peak:
            peak = v.data
    exps = [(v - peak).exp() for v in logits]
    denom = total(exps)
    return [e / denom for e in exps]


class Gpt:
    def __init__(self, config, rng):
        c = config
        self.config = c
        self.wte = matrix(rng, c.vocab_size, c.n_embd, 0.08)
        self.wpe = matrix(rng, c.block_size, c.n_embd, 0.08)
        self.wq = matrix(rng, c.n_embd, c.n_embd, 0.08)
        self.wk = matrix(rng, c.n_embd, c.n_embd, 0.08)
        self.wv = matrix(rng, c.n_embd, c.n_embd, 0.08)
        self.wo = matrix(rng, c.n_embd, c.n_embd, 0.0)
        self.fc1 = matrix(rng, 4 * c.n_embd, c.n_embd, 0.08)
        self.fc2 = matrix(rng, c.n_embd, 4 * c.n_embd, 0.0)
        self.head = matrix(rng, c.vocab_size, c.n_embd, 0.08)

    def parameters(self):
        params = []
        for m in (self.wte, self.wpe, self.wq, self.wk, self.wv, self.wo,
                  self.fc1, self.fc2, self.head):
            for row in m:
                for p in row:
                    params.append(p)
        return params

    def step(self, token, pos, keys, values):
        """Logits for the next token after `token` at `pos`. `keys` and
        `values` hold the earlier positions' projections, so attention is
        causal by construction."""
        c = self.config
        x = [t + p for t, p in zip(self.wte[token], self.wpe[pos])]
        x = rmsnorm(x)

        residual = x
        h = rmsnorm(x)
        q = linear(h, self.wq)
        keys.append(linear(h, self.wk))
        values.append(linear(h, self.wv))
        attended = []
        for head in range(c.n_head):
            lo = head * c.head_dim
            hi = lo + c.head_dim
            scores = []
            for k in keys:
                dot = q[lo] * k[lo]
                for d in range(lo + 1, hi):
                    dot = dot + q[d] * k[d]
                scores.append(dot / math.sqrt(c.head_dim))
            weights = softmax(scores)
            for d in range(lo, hi):
                acc = weights[0] * values[0][d]
                for t in range(1, len(values)):
                    acc = acc + weights[t] * values[t][d]
                attended.append(acc)
        x = [a + b for a, b in zip(linear(attended, self.wo), residual)]

        residual = x
        h = rmsnorm(x)
        h = [v.relu() for v in linear(h, self.fc1)]
        x = [a + b for a, b in zip(linear(h, self.fc2), residual)]

        return linear(x, self.head)


# ------------------------------------------------------------------ training

WORDS = [
    "amber", "basil", "cedar", "delta", "ember", "fable", "gamma", "hazel",
    "ivory", "jasper", "koala", "lemon", "mango", "nectar", "olive", "pearl",
    "quill", "raven", "sable", "tulip", "umber", "velvet", "willow", "zephyr",
]


class Adam:
    def __init__(self, params, lr):
        self.params = params
        self.lr = lr
        self.beta1 = 0.85
        self.beta2 = 0.99
        self.eps = 1e-8
        self.m = [0.0] * len(params)
        self.v = [0.0] * len(params)
        self.t = 0

    def update(self, lr):
        self.t += 1
        b1 = self.beta1
        b2 = self.beta2
        fix1 = 1.0 - b1 ** self.t
        fix2 = 1.0 - b2 ** self.t
        for i in range(len(self.params)):
            p = self.params[i]
            g = p.grad
            self.m[i] = b1 * self.m[i] + (1.0 - b1) * g
            self.v[i] = b2 * self.v[i] + (1.0 - b2) * g * g
            m_hat = self.m[i] / fix1
            v_hat = self.v[i] / fix2
            p.data -= lr * m_hat / (math.sqrt(v_hat) + self.eps)
            p.grad = 0.0


def encode(word, stoi, bos):
    return [bos] + [stoi[ch] for ch in word] + [bos]


def word_loss(model, tokens):
    keys = []
    values = []
    losses = []
    for pos in range(len(tokens) - 1):
        logits = model.step(tokens[pos], pos, keys, values)
        probs = softmax(logits)
        losses.append(-probs[tokens[pos + 1]].log())
    return total(losses) / len(losses)


def sample(model, rng, bos, itos, temperature):
    keys = []
    values = []
    token = bos
    out = ""
    for pos in range(model.config.block_size - 1):
        logits = model.step(token, pos, keys, values)
        weights = [math.exp((v.data - logits[0].data) / temperature) for v in logits]
        token = rng.choice_weighted(weights)
        if token == bos:
            break
        out += itos[token]
    return out


def main(steps):
    chars = sorted(set("".join(WORDS)))
    stoi = {ch: i for i, ch in enumerate(chars)}
    itos = {i: ch for i, ch in enumerate(chars)}
    bos = len(chars)
    config = Config(len(chars) + 1)
    rng = Rng(1337)
    model = Gpt(config, rng)
    params = model.parameters()
    print("vocab", config.vocab_size, "params", len(params))

    opt = Adam(params, 0.02)
    order = list(range(len(WORDS)))
    for step in range(steps):
        if step % len(WORDS) == 0:
            # Fisher-Yates with the LCG: the same epoch order everywhere.
            for i in range(len(order) - 1, 0, -1):
                j = rng.next_int() % (i + 1)
                order[i], order[j] = order[j], order[i]
        word = WORDS[order[step % len(WORDS)]]
        loss = word_loss(model, encode(word, stoi, bos))
        loss.backward(step + 1)
        opt.update(0.02 * (1.0 - step / steps))
        if step % 20 == 0 or step == steps - 1:
            print("step", step, word, round(loss.data, 6))

    held_out = 0.0
    for word in WORDS:
        held_out += word_loss(model, encode(word, stoi, bos)).data
    print("mean loss", round(held_out / len(WORDS), 6))
    # Every digit: the compiled build does the same float operations in the
    # same order, so this is equal, not close.
    print("mean loss repr", repr(held_out / len(WORDS)))

    samples = [sample(model, rng, bos, itos, 0.6) for _ in range(12)]
    print("samples", " ".join(samples))
    known = 0
    for s in samples:
        if s in WORDS:
            known += 1
    print("known words", known, "of", len(samples))


main(int(sys.argv[1]) if len(sys.argv) > 1 else 200)
