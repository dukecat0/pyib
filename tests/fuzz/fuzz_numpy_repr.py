#!/usr/bin/env python3
"""Drive `runtime/array_format.c` against numpy directly.

A `fuzz_*` harness: it generates its own corpus and reports itself, so
`run_compare.py` runs it rather than collecting it as a test.

The C formatter takes doubles and returns bytes, so it can be checked without a
tag, an array table, or a compiled program -- which is the whole reason it is
its own file. This compiles it with a small `main`, feeds it the corpus
`numpy_support/repr_model.py` defines, and diffs against `str(np.array(...))`.

Needs numpy importable. Skips with a note rather than failing when it is not,
because a missing numpy is a machine that cannot run this check, not a
regression in the thing being checked.
"""

from __future__ import annotations

import os
import struct
import subprocess
import sys
import tempfile
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
from native_toolchain import compiler_command, runtime_include_flags

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "numpy_support"))
from repr_model import corpus  # noqa: E402

ROOT = Path(__file__).resolve().parents[2]

# Reads a line of `count` doubles as raw little-endian bytes, prints the
# formatted array, repeats. Binary on stdin so no decimal round trip can be
# blamed for a mismatch.
DRIVER = r"""
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

size_t pyib_array_format_scratch(size_t count);
size_t pyib_array_format_f64(const double *values, size_t count, void *scratch,
                             char *out, size_t cap);

int main(void) {
    for (;;) {
        uint32_t count;
        if (fread(&count, sizeof count, 1, stdin) != 1) {
            return 0;
        }
        double *values = malloc(count * sizeof(double) + 1);
        if (count && fread(values, sizeof(double), count, stdin) != count) {
            return 1;
        }
        void *scratch = malloc(pyib_array_format_scratch(count) + 1);
        size_t need = pyib_array_format_f64(values, count, scratch, NULL, 0);
        char *out = malloc(need + 1);
        pyib_array_format_f64(values, count, scratch, out, need + 1);
        uint32_t len = (uint32_t)strlen(out);
        fwrite(&len, sizeof len, 1, stdout);
        fwrite(out, 1, len, stdout);
        fflush(stdout);
        free(out);
        free(scratch);
        free(values);
    }
}
"""


def build(tmp: Path) -> Path:
    driver = tmp / "driver.c"
    driver.write_text("#include <stdint.h>\n" + DRIVER)
    binary = tmp / "array_format_check"
    # `CFLAGS` so the same check runs under sanitizers:
    #   CFLAGS="-fsanitize=address,undefined -fno-sanitize-recover=all" ...
    compiler = compiler_command(default="cc")
    result = subprocess.run(
        [
            *compiler,
            "-std=c11",
            "-O1",
            "-Wall",
            "-Wextra",
            "-Werror",
            *os.environ.get("CFLAGS", "").split(),
            *runtime_include_flags(ROOT),
            str(ROOT / "runtime" / "numpy" / "array_format.c"),
            str(driver),
            "-lm",
            "-o",
            str(binary),
        ],
        capture_output=True,
        text=True,
    )
    if result.returncode != 0:
        print(result.stderr.rstrip(), file=sys.stderr)
        raise SystemExit("array_format.c did not compile")
    return binary


def main() -> int:
    try:
        import numpy as np
    except ImportError:
        print("fuzz_numpy_repr: numpy not importable; skipped")
        return 0

    cases = corpus(30000, seed=7)

    with tempfile.TemporaryDirectory() as tmpdir:
        binary = build(Path(tmpdir))
        process = subprocess.Popen(
            [str(binary)], stdin=subprocess.PIPE, stdout=subprocess.PIPE
        )
        assert process.stdin and process.stdout

        mismatches = 0
        for values in cases:
            array = np.array(values, dtype=np.float64)
            payload = list(array)
            process.stdin.write(struct.pack("<I", len(payload)))
            process.stdin.write(struct.pack(f"<{len(payload)}d", *payload))
            process.stdin.flush()

            length = struct.unpack("<I", process.stdout.read(4))[0]
            actual = process.stdout.read(length).decode()
            expected = str(array)
            if expected != actual:
                mismatches += 1
                if mismatches <= 8:
                    print(f"MISMATCH {values!r}")
                    print(f"   numpy {expected!r}")
                    print(f"       C {actual!r}")

        process.stdin.close()
        process.wait()

    total = len(cases)
    print(
        f"fuzz_numpy_repr: {total - mismatches}/{total} arrays match "
        f"numpy {np.__version__}"
    )
    return 1 if mismatches else 0


if __name__ == "__main__":
    sys.exit(main())
