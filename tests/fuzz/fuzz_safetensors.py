#!/usr/bin/env python3
"""Differential fuzz of `safetensors.numpy.load_file` against a reference.

A `fuzz_*` harness: it generates its own corpus and reports itself, so
`run_compare.py` runs it rather than collecting it as a test.

pyib reads safetensors natively. The `safetensors` package is a Rust extension
and need not be installed here, so the CPython side uses a small pure-Python
reference -- `json` for the header, `np.frombuffer` for the data -- placed on
PYTHONPATH as `safetensors.numpy`. It follows the format rules: an 8-byte
little-endian header length, a JSON object of name -> {dtype, shape,
data_offsets}, an optional `__metadata__`, little-endian data, keys returned in
sorted order. Every dtype, F32 included, loads as itself on both sides.

Generated files vary dtype (F64, F32, F16, I64, I8, BOOL), rank 0-4 with empty
extents, header key order, data block order, names with quotes, backslashes
and non-ASCII characters (escaped with \\uXXXX, surrogate pairs included),
metadata and header padding. Failure files cover a missing file, a truncated
body, broken JSON, a header length past the end, a size mismatch and trailing
garbage; an unsupported dtype must stop pyib with a message naming it.

    python3.12 tests/fuzz_safetensors.py
    python3.12 tests/fuzz_safetensors.py --files 300 --seed 7
"""

from __future__ import annotations

import argparse
import json
import os
import random
import struct
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
PYIB = ROOT / "target" / "release" / "pyib"
# A PYIB_SANITIZE=1 build has no JIT (its runtime is not bitcode): only the
# executables run there.
JIT = os.environ.get("PYIB_SANITIZE") != "1"

REFERENCE = r'''
import json
import struct
import numpy as np

_DTYPES = {"F64": "<f8", "F32": "<f4", "F16": "<f2", "I64": "<i8", "I8": "<i1", "BOOL": "|b1"}


def load_file(filename):
    with open(str(filename), "rb") as handle:
        data = handle.read()
    if len(data) < 8:
        raise ValueError("file too short")
    (length,) = struct.unpack("<Q", data[:8])
    if length < 2 or length > 100000000 or 8 + length > len(data):
        raise ValueError("bad header length")
    try:
        header = json.loads(data[8:8 + length].decode("utf-8"))
    except Exception as error:
        raise ValueError("bad header") from error
    body = data[8 + length:]
    result = {}
    for name in sorted(key for key in header if key != "__metadata__"):
        entry = header[name]
        dtype = np.dtype(_DTYPES[entry["dtype"]])
        shape = tuple(entry["shape"])
        begin, end = entry["data_offsets"]
        count = 1
        for extent in shape:
            count *= extent
        if not 0 <= begin <= end <= len(body) or end - begin != count * dtype.itemsize:
            raise ValueError("bad offsets")
        array = np.frombuffer(body[begin:end], dtype=dtype).reshape(shape)
        result[name] = array.copy()
    return result
'''

PROGRAM = r'''
import sys
from pathlib import Path
import numpy as np
from safetensors.numpy import load_file

here = Path(sys.argv[1])
count = int(sys.argv[2])
failures = int(sys.argv[3])
for i in range(count):
    name = "model_" + str(i) + ".safetensors"
    tensors = {}
    if i % 2 == 0:
        tensors = load_file(here / name)
    else:
        tensors = load_file(str(here / name))
    print("file", i, len(tensors))
    for key in tensors:
        a = np.array(tensors[key])
        print(repr(key), a.shape, a.dtype)
        flat = a.reshape(-1)
        line = []
        for k in range(flat.size):
            line.append(repr(float(flat[k])))
        print(" ".join(line))
for i in range(failures):
    try:
        bad = load_file(here / ("bad_" + str(i) + ".safetensors"))
        print("bad", i, "loaded", len(bad))
    except ValueError:
        print("bad", i, "ValueError")
    except OSError:
        print("bad", i, "OSError")
'''

UNSUPPORTED = r'''
import sys
from safetensors.numpy import load_file
load_file(sys.argv[1])
print("loaded")
'''

CODES = {"F64": "<f8", "F32": "<f4", "F16": "<f2", "I64": "<i8", "I8": "<i1", "BOOL": "|b1"}
NAME_PARTS = ("wte", "h.0.attn.c_attn.weight", "ln_f.bias", 'quote"d', "back\\slash",
              "café", "λ", "emoji\U0001f600", "tab\tname", "a", "z")


def tensor(np, rng: random.Random, code: str):
    ndim = rng.choice((0, 1, 1, 2, 2, 3, 4))
    shape = tuple(0 if rng.random() < 0.06 else rng.randint(1, 5) for _ in range(ndim))
    size = 1
    for extent in shape:
        size *= extent
    if code == "BOOL":
        values = [rng.random() < 0.5 for _ in range(size)]
    elif code in ("I64", "I8"):
        bound = 127 if code == "I8" else 2**40
        values = [rng.randint(-bound - 1, bound) for _ in range(size)]
    else:
        values = [rng.gauss(0, 10 ** rng.randint(-3, 3)) for _ in range(size)]
        if code == "F16":
            values = [max(-6e4, min(6e4, v)) for v in values]
    return np.array(values, dtype=np.dtype(CODES[code])).reshape(shape)


def encode(header: dict, body: bytes, rng: random.Random) -> bytes:
    text = json.dumps(header, ensure_ascii=rng.random() < 0.7).encode("utf-8")
    text += b" " * rng.choice((0, -len(text) % 8, 3))
    return struct.pack("<Q", len(text)) + text + body


def make_file(np, rng: random.Random) -> bytes:
    names = rng.sample(NAME_PARTS, rng.randint(1, 6))
    arrays = {name: tensor(np, rng, rng.choice(tuple(CODES))) for name in names}
    codes = {name: next(c for c, d in CODES.items() if np.dtype(d) == array.dtype)
             for name, array in arrays.items()}
    layout = list(arrays)
    rng.shuffle(layout)
    blobs, offsets, cursor = [], {}, 0
    for name in layout:
        raw = arrays[name].tobytes()
        offsets[name] = [cursor, cursor + len(raw)]
        blobs.append(raw)
        cursor += len(raw)
    order = list(arrays)
    rng.shuffle(order)
    header = {}
    if rng.random() < 0.5:
        header["__metadata__"] = {"format": "pt", "note": "x\"y"}
    for name in order:
        header[name] = {"dtype": codes[name], "shape": list(arrays[name].shape),
                        "data_offsets": offsets[name]}
    return encode(header, b"".join(blobs), rng)


def failure_files(np, rng: random.Random) -> list[bytes]:
    good = make_file(np, random.Random(1))
    one = np.arange(4.0)
    header = {"x": {"dtype": "F64", "shape": [4], "data_offsets": [0, 32]}}
    valid = encode(header, one.tobytes(), random.Random(2))
    text = json.dumps(header).encode()
    return [
        valid[:-8],                                                   # truncated body
        struct.pack("<Q", 9) + b'{"x": [1,' + one.tobytes(),           # broken JSON
        struct.pack("<Q", 10**6) + b"{}",                             # length past the end
        encode({"x": {"dtype": "F64", "shape": [5], "data_offsets": [0, 32]}},
               one.tobytes(), random.Random(3)),                      # size mismatch
        struct.pack("<Q", len(text) + 4) + text + b" junk" + one.tobytes(),  # trailing garbage
        b"abc",                                                       # too short
        good[:8] + good[8:].replace(b"{", b"[", 1),                    # not an object
    ]


def run(command, env=None):
    return subprocess.run(command, capture_output=True, text=True, timeout=600, env=env)


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--files", type=int, default=120)
    parser.add_argument("--seed", type=int, default=20261124)
    options = parser.parse_args()
    try:
        import numpy as np
    except ImportError:
        print("fuzz_safetensors: numpy not importable; skipped")
        return 0
    if not PYIB.exists():
        print(f"fuzz_safetensors: {PYIB} not built")
        return 1
    with tempfile.TemporaryDirectory(prefix="pyib-safetensors-") as temp:
        directory = Path(temp)
        shim = directory / "shim" / "safetensors"
        shim.mkdir(parents=True)
        (shim / "__init__.py").write_text("")
        (shim / "numpy.py").write_text(REFERENCE)
        rng = random.Random(options.seed)
        for index in range(options.files):
            (directory / f"model_{index}.safetensors").write_bytes(make_file(np, rng))
        bad = failure_files(np, rng)
        for index, payload in enumerate(bad):
            (directory / f"bad_{index}.safetensors").write_bytes(payload)
        failures = len(bad) + 1  # bad_<len(bad)> is never written: missing file
        script = directory / "load_all.py"
        script.write_text(PROGRAM)
        arguments = [str(directory), str(options.files), str(failures)]
        reference_env = dict(os.environ, PYTHONPATH=str(directory / "shim"))
        expected = run([sys.executable, str(script), *arguments], env=reference_env)
        if expected.returncode:
            print("fuzz_safetensors: reference run failed\n" + expected.stderr)
            return 1
        env = dict(os.environ, PYIB_PYTHON=sys.executable)
        mismatches = []
        for frontend in ("bytecode", "source"):
            frontend_env = dict(env, PYIB_FRONTEND=frontend)
            binary = directory / f"load_all_{frontend}"
            built = run([str(PYIB), str(script), str(binary)], env=frontend_env)
            if built.returncode:
                print(f"fuzz_safetensors: {frontend} compile failed\n{built.stderr}")
                return 1
            modes = [("aot", [str(binary), *arguments])]
            # A PYIB_SANITIZE=1 build has no JIT (its runtime is not bitcode).
            if JIT:
                modes.append(("jit", [str(PYIB), "--jit", str(script), *arguments]))
            for mode, command in modes:
                actual = run(command, env=frontend_env)
                if actual.returncode or actual.stdout != expected.stdout:
                    want, got = expected.stdout.splitlines(), actual.stdout.splitlines()
                    first = next((i for i, (w, g) in enumerate(zip(want, got)) if w != g),
                                 min(len(want), len(got)))
                    mismatches.append(
                        f"{frontend}/{mode} differs at line {first + 1} (exit {actual.returncode})\n"
                        f"  expected: {(want[first] if first < len(want) else '<end>')[:200]}\n"
                        f"  actual:   {(got[first] if first < len(got) else '<end>')[:200]}"
                        + (f"\n  stderr:   {actual.stderr.strip().splitlines()[-1][:200]}"
                           if actual.stderr.strip() else ""))
        # A dtype pyib cannot store stops the program, naming it.
        unsupported = directory / "bf16.safetensors"
        unsupported.write_bytes(encode({"w": {"dtype": "BF16", "shape": [2], "data_offsets": [0, 4]}},
                                       b"\x00\x00\x80\x3f", random.Random(4)))
        refusal = directory / "refuse.py"
        refusal.write_text(UNSUPPORTED)
        if JIT:
            stopped = run([str(PYIB), "--jit", str(refusal), str(unsupported)], env=env)
        else:
            refusing = directory / "refuse"
            built = run([str(PYIB), str(refusal), str(refusing)], env=env)
            stopped = run([str(refusing), str(unsupported)], env=env) if built.returncode == 0 else built
        if stopped.returncode == 0 or "safetensors dtype BF16 is not supported" not in stopped.stderr:
            mismatches.append(f"BF16 was not refused by name (exit {stopped.returncode}): "
                              f"{stopped.stdout.strip()} {stopped.stderr.strip()[-200:]}")
        if mismatches:
            for line in mismatches:
                print("fuzz_safetensors: " + line)
            return 1
        tensors = sum(1 for line in expected.stdout.splitlines() if line.startswith("'"))
        print(f"fuzz_safetensors: {options.files} files ({tensors} tensors) and {failures} failure "
              f"cases match in 4 runs; BF16 refused by name")
        return 0


if __name__ == "__main__":
    sys.exit(main())
