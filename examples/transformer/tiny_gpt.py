"""A decoder-only transformer forward pass inside pyib's supported subset.

The same file runs two ways, which is the whole point of the example:

    python3.12 examples/transformer/tiny_gpt.py          # ordinary NumPy
    ./target/release/pyib --jit examples/transformer/tiny_gpt.py

Both print the same lines. The first is CPython calling real NumPy; the second
is native code with no interpreter, using pyib's own ndarray descriptors and
its OpenBLAS-backed matmul. tests/transformer_compare.py runs both and diffs
them with a tolerance, because the two paths accumulate float64 sums in
different orders (DESIGN.md#matrix-products).

Architecture: a GPT-style pre-norm decoder stack -- token and position
embeddings, per-layer LayerNorm then causal multi-head self-attention then a
residual, LayerNorm then a GELU MLP then a residual, a final LayerNorm, and
logits tied to the transposed embedding matrix. Weights come from weights.txt;
run make_weights.py first to produce it.

Six things are written around pyib's current surface rather than in a style
anyone would choose freely. Each is a deliberate workaround, not an accident,
and README.md in this directory explains what each one would take to remove.

1. Attention heads are separate (D_MODEL, D_HEAD) matrices in the weight file
   instead of one fused block that gets sliced. Slicing selects the leading
   axis only, so w[:, a:b] has no equivalent, and transpose(0, 2, 1, 3) -- the
   usual way to move the head axis -- is refused, since only full axis
   reversal (.T) exists. Looping over heads and joining with
   np.concatenate(..., axis=1) needs neither.
2. The causal mask is filled by an element-assignment loop. np.tril, np.triu
   and np.where are not implemented, and neither is boolean-index assignment;
   single-element m[i, j] = v is.
3. tanh inside GELU is built from exp, and argmax is an explicit loop. Neither
   np.tanh nor np.argmax exists yet.
4. Matrix products are np.matmul(a, b), not a @ b. The @ operator is lowered
   only when the compiler can already prove an operand is an array, and a
   function parameter proves nothing, so @ is refused here while the registered
   function compiles.
5. Reductions go through module-level np.mean / np.max / np.sum rather than the
   .mean() / .max() / .sum() methods, and a few locals are re-wrapped in
   np.array(...). Same reason: method and attribute lookup needs a statically
   known array tag, which function parameters do not carry. The np.array()
   wraps are tag pins -- they buy .T and integer indexing inside a function, at
   the cost of a copy that is nothing at this size.
6. Weights are addressed by integer index, not by name. A dict of name ->
   array was the first thing tried, and it found a miscompile: the escape
   analysis did not treat a subscript store's index as retained by its
   container, so a dict's run-time-built string keys were freed under it. That
   is fixed, and tests/cases/dict_runtime_string_keys.py guards it, so this is
   now a choice rather than a workaround -- integer indexing avoids hashing 72
   names per lookup, and the tensor order is a contract worth stating. The
   index arithmetic below is checked against the layout line the weight file
   carries.

Everything else -- matmul, exp, sqrt, square, zeros, stack, concatenate,
reshape, .T, the reductions with axis/keepdims, and broadcasting -- is used
directly. Operators do work once one operand is a proven array: `x - mu`
compiles because mu came from np.mean, which is why the bodies below still read
like arithmetic rather than like a pile of function calls.
"""

import sys
from pathlib import Path

import numpy as np

VOCAB = 16
D_MODEL = 32
N_HEADS = 4
D_HEAD = 8
N_LAYERS = 2
D_FF = 64
MAX_SEQ = 16
EPS = 1e-5

# Weight-file layout. Tensor order is the interface with make_weights.py, and
# the file's own layout line is checked against these numbers at load time.
# Per layer: ln1 gain/bias, six tensors per attention head, then wo, bo,
# ln2 gain/bias, and the four MLP tensors.
LAYER_STRIDE = 2 + N_HEADS * 6 + 8
I_WTE = 0
I_WPE = 1
FIRST_LAYER = 2
# Offsets within one layer's block.
O_LN1_G = 0
O_LN1_B = 1
O_HEADS = 2
HEAD_STRIDE = 6
O_WQ = 0
O_WK = 1
O_WV = 2
O_BQ = 3
O_BK = 4
O_BV = 5
O_WO = O_HEADS + N_HEADS * HEAD_STRIDE
O_BO = O_WO + 1
O_LN2_G = O_WO + 2
O_LN2_B = O_WO + 3
O_WFC = O_WO + 4
O_BFC = O_WO + 5
O_WPROJ = O_WO + 6
O_BPROJ = O_WO + 7
I_LNF_G = FIRST_LAYER + N_LAYERS * LAYER_STRIDE
I_LNF_B = I_LNF_G + 1
N_TENSORS = I_LNF_B + 1

# 1 / sqrt(D_HEAD), spelled through np.sqrt because math is not in the
# supported stdlib surface.
ATTN_SCALE = 1.0 / float(np.sqrt(float(D_HEAD)))

# The alphabet the toy model is defined over. Sixteen characters, so a token id
# is also an index into this string.
ALPHABET = "abcdefghijklmnop"


def load_tensors(path):
    """Parse weights.txt into a list of ndarrays, in file order.

    The file is one whitespace-separated token stream, so this is read(),
    split() and a cursor; repr() round-trips float64 exactly through float().
    It costs parse time, which load_npy_tensors() avoids for large models.

    The layout line is checked against this module's constants, so a weight
    file written by a different make_weights.py is rejected rather than
    silently indexed wrong.
    """
    # text is bound before the `with` on purpose. A local first assigned inside
    # a with-block and read after it compiles to LOAD_FAST_CHECK, which pyib's
    # bytecode frontend does not lower, so executable mode would need
    # PYIB_FRONTEND=source. Pre-binding it keeps both frontends working.
    text = ""
    with path.open() as handle:
        text = handle.read()
    parts = text.split()
    check_layout(parts)
    cursor = 7
    tensors = []
    while cursor < len(parts):
        name = parts[cursor]
        if name == "end":
            break
        ndim = int(parts[cursor + 1])
        cursor += 2
        dims = []
        count = 1
        for axis in range(ndim):
            dim = int(parts[cursor + axis])
            dims.append(dim)
            count *= dim
        cursor += ndim
        values = [float(parts[cursor + i]) for i in range(count)]
        cursor += count
        flat = np.array(values)
        if ndim == 1:
            tensors.append(flat)
        elif ndim == 2:
            tensors.append(flat.reshape(dims[0], dims[1]))
        else:
            raise ValueError("only 1-D and 2-D tensors are supported: " + name)
    if len(tensors) != N_TENSORS:
        raise ValueError("weight file holds the wrong number of tensors")
    return tensors


def check_layout(parts):
    """Check the layout fields shared by both weight formats against this
    module's constants, so a file from a different make_weights.py is
    rejected rather than silently indexed wrong."""
    if len(parts) < 7:
        raise ValueError("weight file is empty or truncated")
    if parts[0] != "pyib-tiny-gpt" or parts[1] != "1":
        raise ValueError("not a pyib-tiny-gpt version 1 weight file")
    if parts[2] != "layout":
        raise ValueError("weight file has no layout line")
    if int(parts[3]) != N_LAYERS:
        raise ValueError("weight file layer count does not match this model")
    if int(parts[4]) != N_HEADS:
        raise ValueError("weight file head count does not match this model")
    if int(parts[5]) != LAYER_STRIDE:
        raise ValueError("weight file layer stride does not match this model")
    if int(parts[6]) != N_TENSORS:
        raise ValueError("weight file tensor count does not match this model")


def load_npy_tensors(directory):
    """Load the binary form make_weights.py --npy writes: layout.txt, then one
    .npy per tensor named by its index. np.load reads each file straight into
    the array buffer -- no text parsing -- under CPython and pyib alike."""
    layout = ""
    with (directory / "layout.txt").open() as handle:
        layout = handle.read()
    check_layout(layout.split())
    tensors = []
    for index in range(N_TENSORS):
        tensors.append(np.load(directory / (str(index) + ".npy")))
    return tensors


def layer_norm(x, gain, bias):
    """Pre-norm LayerNorm over the trailing axis.

    var is the mean of the centred squares rather than x.var(...): the
    implemented reductions are sum, mean, min, max, any and all, so variance is
    spelled out. Broadcasting a (T, 1) statistic against (T, D) aligns trailing
    axes, which is supported.
    """
    mu = np.mean(x, axis=1, keepdims=True)
    centred = x - mu
    var = np.mean(np.square(centred), axis=1, keepdims=True)
    return centred / np.sqrt(var + EPS) * gain + bias


def softmax_rows(scores):
    """Row-wise softmax, max-shifted so exp never overflows.

    An overflowing kernel is a named refusal in pyib rather than an inf, so the
    shift is load-bearing here, not just good practice.
    """
    peak = np.max(scores, axis=1, keepdims=True)
    weights = np.exp(scores - peak)
    return weights / np.sum(weights, axis=1, keepdims=True)


def causal_mask(length):
    """An additive (length, length) mask: 0 on and below the diagonal, -1e30 above.

    Filled by assignment because np.tril, np.triu, np.where and boolean-index
    assignment are all unimplemented. Only the one-off mask pays for this; the
    attention arithmetic itself stays vectorised. -1e30 underflows exp to
    exactly 0.0 after the softmax shift, and underflow is ignored on both paths.
    """
    mask = np.zeros((length, length))
    for i in range(length):
        for j in range(length):
            if j > i:
                mask[i, j] = -1.0e30
    return mask


def attention(x, tensors, base, mask):
    """Causal multi-head self-attention, one head at a time.

    The per-head loop replaces the usual reshape-and-permute: with only full
    axis reversal available, there is no way to move a head axis into place, so
    each head keeps its own 2-D projection and the results are joined along
    axis 1 at the end. For a 4-head, 8-wide model the four separate GEMMs cost
    less than the gathers a permutation would need anyway.
    """
    heads = []
    for head in range(N_HEADS):
        h = base + O_HEADS + head * HEAD_STRIDE
        q = np.matmul(x, tensors[h + O_WQ]) + tensors[h + O_BQ]
        # k alone is re-wrapped: k.T is the one attribute access in this
        # function, and the sum's inferred tag is not enough to resolve it.
        k = np.array(np.matmul(x, tensors[h + O_WK]) + tensors[h + O_BK])
        v = np.matmul(x, tensors[h + O_WV]) + tensors[h + O_BV]
        scores = np.matmul(q, k.T) * ATTN_SCALE + mask
        heads.append(np.matmul(softmax_rows(scores), v))
    joined = np.concatenate(heads, axis=1)
    return np.matmul(joined, tensors[base + O_WO]) + tensors[base + O_BO]


def gelu(x):
    """The tanh approximation of GELU, with tanh written through exp.

    tanh(z) = 2 / (1 + exp(-2z)) - 1 is exact in real arithmetic and uses only
    implemented ufuncs. The first product is np.multiply rather than x * x so
    the chain starts from a proven array; after that the operators carry the
    tag themselves.
    """
    square = np.multiply(x, x)
    cubic = square * x
    z = (cubic * 0.044715 + x) * 0.7978845608028654
    tanh_z = 2.0 / (1.0 + np.exp(np.multiply(z, -2.0))) - 1.0
    return (1.0 + tanh_z) * 0.5 * x


def mlp(x, tensors, base):
    pre = np.matmul(x, tensors[base + O_WFC]) + tensors[base + O_BFC]
    hidden = gelu(pre)
    return np.matmul(hidden, tensors[base + O_WPROJ]) + tensors[base + O_BPROJ]


def forward(tokens, tensors):
    """Embed, run the decoder stack, and return logits for every position."""
    length = len(tokens)
    if length < 1:
        raise ValueError("need at least one token")
    if length > MAX_SEQ:
        raise ValueError("sequence longer than the position table")
    # np.array re-wraps pin the array tag a list read does not carry, which is
    # what makes wte[token], wpe[0:length] and wte.T below compile.
    wte = np.array(tensors[I_WTE])
    wpe = np.array(tensors[I_WPE])
    # Integer indexing a 2-D array yields a row view; np.stack joins the rows
    # into (T, D_MODEL). There is no fancy indexing, so wte[tokens] -- the
    # usual embedding lookup -- is not available.
    rows = [wte[token] for token in tokens]
    x = np.stack(rows) + wpe[0:length]
    mask = causal_mask(length)
    for layer in range(N_LAYERS):
        base = FIRST_LAYER + layer * LAYER_STRIDE
        normed = layer_norm(x, tensors[base + O_LN1_G], tensors[base + O_LN1_B])
        x = x + attention(normed, tensors, base, mask)
        normed = layer_norm(x, tensors[base + O_LN2_G], tensors[base + O_LN2_B])
        x = x + mlp(normed, tensors, base)
    x = layer_norm(x, tensors[I_LNF_G], tensors[I_LNF_B])
    # Tied output head. .T reverses every axis, which for a 2-D array is
    # exactly the transpose wanted.
    return np.matmul(x, wte.T)


def argmax_row(row, width):
    """Index of the largest element of a 1-D array.

    np.argmax is unimplemented. Indexing a 1-D array gives a NumPy scalar and
    float() extracts a Python float, so this is an ordinary scan -- which is
    native code under pyib rather than an interpreted loop.
    """
    values = np.array(row)
    best = 0
    best_value = float(values[0])
    for i in range(1, width):
        value = float(values[i])
        if value > best_value:
            best_value = value
            best = i
    return best


def greedy(tokens, tensors, count):
    """Extend tokens by count greedily, re-running the forward pass each step.

    No KV cache: caching would need to slice and append along a non-leading
    axis. Recomputing the prefix is O(T^2) work for a 16-token context, which
    is not the part of this example worth optimising.
    """
    out = []
    for token in tokens:
        out.append(token)
    for _ in range(count):
        if len(out) >= MAX_SEQ:
            break
        logits = np.array(forward(out, tensors))
        out.append(argmax_row(logits[len(out) - 1], VOCAB))
    return out


def decode(tokens):
    return "".join([ALPHABET[token] for token in tokens])


def main():
    here = Path(sys.argv[0]).parent
    weight_path = here / "weights.txt"
    if len(sys.argv) > 1:
        weight_path = Path(sys.argv[1])
    if not weight_path.exists():
        sys.stderr.write("missing " + str(weight_path) + "; run make_weights.py first\n")
        return
    # A directory holding layout.txt is the .npy form; anything else is the
    # text file. Chosen here rather than in a helper returning either list:
    # the element type ("a list of arrays") is proven per call, and a helper
    # returning one of two calls' results leaves the weights untyped. That
    # still runs -- untyped arrays dispatch at run time -- but typed weights
    # keep the faster typed paths.
    tensors = []
    if (weight_path / "layout.txt").exists():
        tensors = load_npy_tensors(weight_path)
    else:
        tensors = load_tensors(weight_path)

    prompt = [3, 1, 4, 1, 5, 9, 2, 6]
    print("config " + str(N_LAYERS) + "L " + str(N_HEADS) + "H d_model=" + str(D_MODEL))
    print("tensors " + str(len(tensors)))
    print("prompt " + decode(prompt))

    logits = np.array(forward(prompt, tensors))
    last = np.array(logits[len(prompt) - 1])
    for i in range(VOCAB):
        print("logit " + str(i) + " " + str(float(last[i])))

    probs = np.array(softmax_rows(logits))
    final = np.array(probs[len(prompt) - 1])
    print("prob_sum " + str(float(np.sum(final))))
    print("next " + str(argmax_row(last, VOCAB)))

    extended = greedy(prompt, tensors, 6)
    print("greedy " + decode(extended))


# Called directly rather than through sys.exit(main()): sys.exit is not in
# pyib's supported sys surface, and the comparison harness checks stdout.
main()
