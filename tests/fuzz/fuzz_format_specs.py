#!/usr/bin/env python3
"""Differential sweep of constant f-string number format specs."""
from __future__ import annotations

import random

import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
from harness import outputs, report


SPECS = [
    ".0f", ".1f", ".2f", ".6f", "8.2f", ">10.2f", "^12.1f",
    ",", ",.1f", ",.2f", ".0%", ".1%", "+.2f", "-10.2f",
]


def build_program() -> str:
    rng = random.Random(20260817)
    values = [0.0, -0.0, 0.005, -0.005, 2.675, -2.675, 1e6, -1e6]
    values += [rng.uniform(-1e7, 1e7) for _ in range(300)]
    lines = [f'print(f"{{{value!r}:{spec}}}")' for value in values for spec in SPECS]
    return "\n".join(lines) + "\n"


def main() -> int:
    got, want = outputs("fuzz_format_specs", build_program())
    return report(got, want, "formatted values")

if __name__ == "__main__":
    raise SystemExit(main())
