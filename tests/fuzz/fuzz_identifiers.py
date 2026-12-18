#!/usr/bin/env python3
"""Compare XID start/continue for every Unicode scalar against CPython.

Each output word is a lossless 32-code-point bitmap, so no classification can
hide behind a matching count or checksum. Surrogates are outside pyib's UTF-8
domain. Run with Python 3.12, matching runtime/case_tables.h's Unicode 15.0.
"""
from __future__ import annotations

import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
from harness import outputs, report


PROGRAM = '''for base in range(0, 1114112, 32):
    starts = 0
    continues = 0
    bit = 1
    for offset in range(32):
        cp = base + offset
        if cp < 55296 or cp > 57343:
            ch = chr(cp)
            if ch.isidentifier():
                starts += bit
            if ("A" + ch).isidentifier():
                continues += bit
        bit *= 2
    print(starts, continues)
'''


def main() -> int:
    got, want = outputs("fuzz_identifiers", PROGRAM)
    return report(
        got, want, "blocks of 32 code points", limit=1,
        describe=lambda block: f"U+{block * 32:04X}..U+{block * 32 + 31:04X}",
    )

if __name__ == '__main__':
    raise SystemExit(main())
