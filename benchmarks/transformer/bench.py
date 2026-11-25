#!/usr/bin/env python3
"""Time examples/transformer/tiny_gpt.py's forward pass: CPython + NumPy vs pyib.

The example's model is a 2-layer, d_model 32 toy, which finishes in well under
a millisecond and measures mostly call overhead. This runner derives larger
models from the *same* source: it rewrites the size constants at the top of
tiny_gpt.py and make_weights.py, and swaps tiny_gpt.py's main() for a timed
loop over forward(). Nothing else in the model changes, so every config runs
exactly the code the example's differential test checks.

Weights default to the .npy form (`make_weights.py --npy`, loaded through
np.load); `--weights txt` times the text file instead.

For each config it writes the weights, compiles one native executable, and
reports per-forward-pass medians for CPython + NumPy and pyib (and an optional
preserved --baseline compiler). Weight loading, compilation and process start
are outside the forward timer; the text-weight parse is reported separately
because it is a real cost of the example's format, not of the model. Every
sample's logits checksum must agree with NumPy within a tolerance: the two
float64 paths accumulate in different orders (DESIGN.md#matrix-products).

    python3.12 benchmarks/transformer/bench.py
    python3.12 benchmarks/transformer/bench.py --configs tiny,small --runs 5
    python3.12 benchmarks/transformer/bench.py --baseline /path/to/old/pyib
    python3.12 benchmarks/transformer/bench.py --jit

Artifacts (generated sources, weights, binaries, results.json with every
sample) go under tests/.bench_artifacts/transformer/.
"""
from __future__ import annotations

import argparse
import json
import math
import os
import platform
import re
import statistics
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
EXAMPLE = ROOT / "examples" / "transformer"
MODEL = EXAMPLE / "tiny_gpt.py"
WEIGHTS = EXAMPLE / "make_weights.py"

# name: (vocab, d_model, n_heads, n_layers, d_ff, max_seq). The forward pass
# runs over a full max_seq-token context. `tiny` is the example as shipped.
CONFIGS = {
    "tiny": (16, 32, 4, 2, 64, 16),
    "small": (64, 128, 4, 4, 512, 64),
    "medium": (256, 256, 8, 2, 1024, 128),
}
CONSTANTS = ("VOCAB", "D_MODEL", "N_HEADS", "N_LAYERS", "D_FF", "MAX_SEQ")

# Rel/abs tolerance on the logits checksum. Order-of-accumulation noise on
# logits of order one is ~1e-15 per value; a wrong axis or a dropped bias moves
# the checksum by many orders of magnitude more.
TOLERANCE = 1e-9

BENCH_MAIN = '''
def main():
    started = time.time()
    path = Path(sys.argv[1])
    tensors = []
    if (path / "layout.txt").exists():
        tensors = load_npy_tensors(path)
    else:
        tensors = load_tensors(path)
    if FLOAT32:
        # A plain loop: pyib's bytecode frontend mishandles a comprehension in
        # a branch it folds away (DESIGN.md roadmap), which FLOAT32 = False is.
        converted = []
        for t in tensors:
            converted.append(t.astype(np.float32))
        tensors = converted
    loaded = time.time() - started
    reps = int(sys.argv[2])
    length = MAX_SEQ
    prompt = []
    for i in range(length):
        prompt.append((i * 7 + 3) % VOCAB)
    logits = np.array(forward(prompt, tensors))
    started = time.time()
    for _ in range(reps):
        logits = np.array(forward(prompt, tensors))
    elapsed = time.time() - started
    print(elapsed / reps)
    print(loaded)
    last = np.array(logits[length - 1])
    print(float(np.sum(logits)), float(last[0]), float(last[VOCAB - 1]))


main()
'''


def configure(source: str, config: tuple[int, ...]) -> str:
    """Rewrite the size constants; refuse a source whose constants moved."""
    values = dict(zip(CONSTANTS, config))
    values["D_HEAD"] = values["D_MODEL"] // values["N_HEADS"]
    for name, value in values.items():
        source, count = re.subn(rf"^{name} = \d+$", f"{name} = {value}", source, flags=re.M)
        if name != "D_HEAD" and count != 1:
            raise RuntimeError(f"expected one `{name} = <int>` line, found {count}")
    return source


def model_source(config: tuple[int, ...], float32: bool = False) -> str:
    source = configure(MODEL.read_text(), config)
    if float32:
        # The causal mask is the one array the model builds itself; it has to
        # be float32 too, or adding it to the scores promotes everything after.
        mask = "mask = np.zeros((length, length))"
        if source.count(mask) != 1:
            raise RuntimeError("tiny_gpt.py's causal mask line moved")
        source = source.replace(mask, "mask = np.zeros((length, length), dtype=np.float32)")
    head, marker, _ = source.partition("\ndef main():")
    if not marker:
        raise RuntimeError("tiny_gpt.py has no main() to replace")
    head = head.replace("import sys\n", "import sys\nimport time\n", 1)
    return head + "\nFLOAT32 = " + repr(float32) + "\n" + BENCH_MAIN


def weights_source(config: tuple[int, ...]) -> str:
    vocab, d_model, n_heads = config[0], config[1], config[2]
    if d_model % n_heads:
        raise RuntimeError("d_model must divide evenly into heads")
    if vocab < 1:
        raise RuntimeError("vocab must be positive")
    return configure(WEIGHTS.read_text(), config)


def run(command, timeout=1800, env=None):
    result = subprocess.run(command, capture_output=True, text=True, timeout=timeout, env=env)
    if result.returncode:
        raise RuntimeError(f"{command[0]} exited {result.returncode}:\n{result.stderr or result.stdout}")
    return result.stdout


def parse(stdout: str):
    lines = stdout.splitlines()
    return float(lines[0]), float(lines[1]), [float(x) for x in lines[2].split()]


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--pyib", type=Path, default=ROOT / "target/release/pyib")
    parser.add_argument("--baseline", type=Path, help="a preserved pyib compiler to compare against")
    parser.add_argument("--configs", default=",".join(CONFIGS))
    parser.add_argument("--runs", type=int, default=7, help="fresh-process samples per mode")
    parser.add_argument("--jit", action="store_true", help="also time pyib --jit")
    parser.add_argument("--weights", choices=("npy", "txt"), default="npy",
                        help="weight format: one .npy per tensor via np.load (default) or the text file")
    parser.add_argument("--dtype", choices=("float64", "float32"), default="float64",
                        help="run the model in float64 (as written) or float32")
    parser.add_argument("--output", type=Path, default=ROOT / "tests/.bench_artifacts/transformer")
    options = parser.parse_args()
    if options.runs < 1:
        parser.error("--runs must be positive")
    names = [name for name in options.configs.split(",") if name]
    unknown = [name for name in names if name not in CONFIGS]
    if unknown:
        parser.error(f"unknown configs {unknown}; choose from {list(CONFIGS)}")

    import numpy as np

    directory = options.output.resolve()
    directory.mkdir(parents=True, exist_ok=True)
    env = dict(os.environ, PYIB_STRICT="1", PYIB_PYTHON=sys.executable)
    compilers = {"pyib": options.pyib.resolve()}
    if options.baseline:
        compilers["before"] = options.baseline.resolve()
    results = {}
    report = {
        "python": sys.version, "numpy": np.__version__, "platform": platform.platform(),
        "compilers": {k: str(v) for k, v in compilers.items()}, "tolerance": TOLERANCE,
        "thread_env": {k: os.environ[k] for k in ("OMP_NUM_THREADS", "OPENBLAS_NUM_THREADS",
                       "VECLIB_MAXIMUM_THREADS", "MKL_NUM_THREADS") if k in os.environ},
        "results": results,
    }

    for name in names:
        config = CONFIGS[name]
        work = directory / name
        work.mkdir(exist_ok=True)
        script = work / "bench_gpt.py"
        script.write_text(model_source(config, options.dtype == "float32"))
        maker = work / "make_weights.py"
        maker.write_text(weights_source(config))
        if options.weights == "npy":
            weights = work / "weights_npy"
            run([sys.executable, str(maker), "--npy", str(weights)])
        else:
            weights = work / "weights.txt"
            run([sys.executable, str(maker), str(weights)])

        commands = {"numpy": [sys.executable, str(script)]}
        for mode, compiler in compilers.items():
            binary = work / mode
            run([str(compiler), str(script), str(binary)], env=env)
            commands[mode] = [str(binary)]
            if options.jit and mode == "pyib":
                commands["jit"] = [str(compiler), "--jit", str(script)]

        def measure(mode, reps):
            return parse(run(commands[mode] + [str(weights), str(reps)], env=env))

        pilots = {mode: measure(mode, 1) for mode in commands}
        expected = pilots["numpy"][2]

        # float32 products may sum in a different order than NumPy's BLAS.
        tolerance = 1e-4 if options.dtype == "float32" else TOLERANCE

        def check(mode, actual):
            if len(actual) != len(expected) or not all(
                math.isclose(a, e, rel_tol=tolerance, abs_tol=tolerance) for a, e in zip(actual, expected)
            ):
                raise AssertionError(f"{name}/{mode}: checksum {actual} != NumPy {expected}")

        for mode, (_, _, checksum) in pilots.items():
            check(mode, checksum)
        # Enough passes per process to cover ~0.3 s, at least three, so one
        # cold first call does not dominate a sample.
        reps = {mode: max(3, min(10000, int(0.3 / max(pilot[0], 1e-6)))) for mode, pilot in pilots.items()}
        forward = {mode: [] for mode in commands}
        loading = {mode: [] for mode in commands}
        for iteration in range(options.runs):
            order = list(commands)
            order = order[iteration % len(order):] + order[:iteration % len(order)]
            for mode in order:
                elapsed, loaded, checksum = measure(mode, reps[mode])
                check(mode, checksum)
                forward[mode].append(elapsed)
                loading[mode].append(loaded)
        medians = {mode: statistics.median(values) for mode, values in forward.items()}
        load_medians = {mode: statistics.median(values) for mode, values in loading.items()}
        results[name] = {
            "config": dict(zip(CONSTANTS, config)), "weights": options.weights,
            "reps": reps, "checksum": expected,
            "forward_seconds": forward, "load_seconds": loading,
            "median_forward_seconds": medians, "median_load_seconds": load_medians,
        }
        (directory / "results.json").write_text(json.dumps(report, indent=2) + "\n")
        vocab, d_model, heads, layers, d_ff, seq = config
        print(f"{name}: {layers}L {heads}H d_model={d_model} d_ff={d_ff} vocab={vocab} T={seq}"
              f"  [{options.weights} weights, {options.dtype}]")
        for mode in commands:
            ratio = medians["numpy"] / medians[mode]
            print(f"  {mode:7} forward {medians[mode] * 1e3:10.3f} ms"
                  f"  ({ratio:5.2f}x NumPy)  load {load_medians[mode] * 1e3:9.1f} ms", flush=True)


if __name__ == "__main__":
    main()
