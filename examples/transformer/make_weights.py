"""Write a deterministic weight file for examples/transformer/tiny_gpt.py.

Runs under ordinary CPython and needs no third-party packages. It is not part
of the compiled example: pyib never sees this file. Its only job is to produce
the text weight file that `tiny_gpt.py` reads at run time, so that the example
loads real weights from disk rather than embedding constants in its source.

Format, read by `load_tensors()` in tiny_gpt.py and deliberately dull -- one
whitespace-separated token stream, so the loader is `read()`, `split()` and a
cursor:

    pyib-tiny-gpt 1
    layout <n_layers> <n_heads> <layer_stride> <n_tensors>
    <name> <ndim> <dim0> ... <dim[ndim-1]> <value> ... <value>
    ...
    end

Values are written with repr(), which round-trips exactly through float() in
both CPython and pyib, so the weights the two runs multiply are bit-identical
and any output difference comes from the arithmetic rather than the parse.

Tensor ORDER is the interface. tiny_gpt.py addresses weights by integer index
computed from the layout line rather than by name, so the order emitted by
build() below is load bearing, and the layout line lets the reader check its own
index arithmetic against the file instead of assuming it. A name -> array dict
was the first design; it found a lifetime bug in the compiler, now fixed and
guarded by tests/cases/dict_runtime_string_keys.py, and the integer indexing was
kept because it is the cheaper lookup.
"""

import struct
import sys
from pathlib import Path

VOCAB = 16
D_MODEL = 32
N_HEADS = 4
D_HEAD = 8
N_LAYERS = 2
D_FF = 64
MAX_SEQ = 16


class Lcg:
    """A fixed 64-bit LCG, so the weights do not depend on a NumPy version.

    numpy.random's stream is a compatibility contract pyib does not implement
    (DESIGN.md's NumPy roadmap lists seeded generators as unimplemented), and
    reproducing a specific NumPy bit stream here would tie the example's
    expected output to one NumPy release. A hand-rolled generator keeps the
    weight file reproducible from this script alone.
    """

    def __init__(self, seed):
        self.state = seed & 0xFFFFFFFFFFFFFFFF

    def next_u64(self):
        self.state = (self.state * 6364136223846793005 + 1442695040888963407) & 0xFFFFFFFFFFFFFFFF
        return self.state

    def uniform(self):
        # Top 53 bits, the same construction CPython's random_random uses.
        return (self.next_u64() >> 11) * (2.0**-53)

    def normalish(self, scale):
        # Irwin-Hall with n=12: mean 6, variance 1, so (sum - 6) is a
        # unit-variance approximation of a normal. Good enough for weights
        # whose only requirement is to be fixed and well-scaled.
        total = 0.0
        for _ in range(12):
            total += self.uniform()
        return (total - 6.0) * scale


def tensor(rng, name, dims, scale):
    count = 1
    for d in dims:
        count *= d
    values = [rng.normalish(scale) for _ in range(count)]
    return (name, dims, values)


def zeros(name, dims):
    count = 1
    for d in dims:
        count *= d
    return (name, dims, [0.0] * count)


def ones(name, dims):
    count = 1
    for d in dims:
        count *= d
    return (name, dims, [1.0] * count)


# Tensors emitted per layer by build(): ln1 gain/bias, six per attention head,
# then wo, bo, ln2 gain/bias and the four MLP tensors.
LAYER_STRIDE = 2 + N_HEADS * 6 + 8


def build():
    rng = Lcg(20261123)
    out = []
    out.append(tensor(rng, "wte", [VOCAB, D_MODEL], 0.08))
    out.append(tensor(rng, "wpe", [MAX_SEQ, D_MODEL], 0.02))
    for layer in range(N_LAYERS):
        p = "h" + str(layer) + "."
        out.append(ones(p + "ln1.g", [D_MODEL]))
        out.append(zeros(p + "ln1.b", [D_MODEL]))
        # Per-head projection matrices are stored separately rather than as one
        # (D_MODEL, D_MODEL) block. pyib supports slicing only along an array's
        # leading axis, so `wq[:, h*D_HEAD:(h+1)*D_HEAD]` has no equivalent --
        # splitting the heads in the file instead keeps the model code inside
        # the supported subset. See examples/transformer/README.md.
        for head in range(N_HEADS):
            hp = p + "attn." + str(head) + "."
            out.append(tensor(rng, hp + "wq", [D_MODEL, D_HEAD], 0.12))
            out.append(tensor(rng, hp + "wk", [D_MODEL, D_HEAD], 0.12))
            out.append(tensor(rng, hp + "wv", [D_MODEL, D_HEAD], 0.12))
            out.append(zeros(hp + "bq", [D_HEAD]))
            out.append(zeros(hp + "bk", [D_HEAD]))
            out.append(zeros(hp + "bv", [D_HEAD]))
        out.append(tensor(rng, p + "attn.wo", [D_MODEL, D_MODEL], 0.10))
        out.append(zeros(p + "attn.bo", [D_MODEL]))
        out.append(ones(p + "ln2.g", [D_MODEL]))
        out.append(zeros(p + "ln2.b", [D_MODEL]))
        out.append(tensor(rng, p + "mlp.wfc", [D_MODEL, D_FF], 0.11))
        out.append(zeros(p + "mlp.bfc", [D_FF]))
        out.append(tensor(rng, p + "mlp.wproj", [D_FF, D_MODEL], 0.09))
        out.append(zeros(p + "mlp.bproj", [D_MODEL]))
    out.append(ones("lnf.g", [D_MODEL]))
    out.append(zeros("lnf.b", [D_MODEL]))
    return out


def write(path, tensors):
    expected = 2 + N_LAYERS * LAYER_STRIDE + 2
    if len(tensors) != expected:
        raise AssertionError(
            "build() emitted "
            + str(len(tensors))
            + " tensors but LAYER_STRIDE implies "
            + str(expected)
            + "; tiny_gpt.py's index arithmetic would be wrong"
        )
    parts = ["pyib-tiny-gpt 1"]
    parts.append(layout_line(len(tensors)))
    total = 0
    for name, dims, values in tensors:
        head = [name, str(len(dims))] + [str(d) for d in dims]
        parts.append(" ".join(head))
        parts.append(" ".join(repr(v) for v in values))
        total += len(values)
    parts.append("end")
    parts.append("")
    path.write_text("\n".join(parts), encoding="ascii")
    return total


def layout_line(count):
    return ("layout " + str(N_LAYERS) + " " + str(N_HEADS) + " " + str(LAYER_STRIDE)
            + " " + str(count))


def npy_bytes(dims, values):
    """One tensor as a .npy file (format 1.0, little-endian float64, C order).

    Written by hand with struct so this script still needs no NumPy: a magic
    string, the version, a little-endian header length, a Python dict literal
    padded so the data starts on a 64-byte boundary, then the raw doubles.
    """
    shape = "(" + "".join(str(d) + ", " for d in dims).rstrip(" ")
    if len(dims) != 1:
        shape = shape.rstrip(",")
    shape += ")"
    header = "{'descr': '<f8', 'fortran_order': False, 'shape': " + shape + ", }"
    padding = 64 - (10 + len(header) + 1) % 64
    header = header + " " * (padding % 64) + "\n"
    prefix = b"\x93NUMPY\x01\x00" + struct.pack("<H", len(header))
    return prefix + header.encode("latin1") + struct.pack("<" + str(len(values)) + "d", *values)


def write_npy(directory, tensors):
    """The same tensors as one .npy per tensor, named by index, plus the
    layout line in layout.txt so the reader can check its index arithmetic
    exactly as it does for the text format."""
    directory.mkdir(parents=True, exist_ok=True)
    (directory / "layout.txt").write_text("pyib-tiny-gpt 1\n" + layout_line(len(tensors)) + "\n",
                                          encoding="ascii")
    total = 0
    for index, (name, dims, values) in enumerate(tensors):
        (directory / (str(index) + ".npy")).write_bytes(npy_bytes(dims, values))
        total += len(values)
    return total


def main():
    here = Path(__file__).parent
    arguments = sys.argv[1:]
    npy_directory = None
    if "--npy" in arguments:
        at = arguments.index("--npy")
        if at + 1 >= len(arguments):
            raise SystemExit("--npy needs a directory")
        npy_directory = Path(arguments[at + 1])
        del arguments[at:at + 2]
    tensors = build()
    if npy_directory is not None and not arguments:
        total = write_npy(npy_directory, tensors)
        print("wrote " + str(npy_directory) + "/: " + str(len(tensors)) + " .npy tensors, "
              + str(total) + " values")
        return
    target = here / "weights.txt"
    if arguments:
        target = Path(arguments[0])
    total = write(target, tensors)
    print("wrote " + str(target) + ": " + str(len(tensors)) + " tensors, " + str(total) + " values")
    if npy_directory is not None:
        write_npy(npy_directory, tensors)
        print("wrote " + str(npy_directory) + "/: " + str(len(tensors)) + " .npy tensors")


main()
