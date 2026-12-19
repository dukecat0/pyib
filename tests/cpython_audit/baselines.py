"""Sorted plain-text baseline storage and ratcheting helpers."""
from __future__ import annotations

from pathlib import Path

BYTECODE_BASELINE = "baseline_bytecode.txt"
SOURCE_BASELINE = "baseline_source.txt"


def read_baseline(path: Path) -> list[str]:
    if not path.is_file():
        return []
    lines = [
        line.strip()
        for line in path.read_text(encoding="utf-8").splitlines()
        if line.strip()
    ]
    return sorted(set(lines))


def write_baseline(path: Path, test_ids: set[str] | list[str]) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    ordered = sorted(set(item.strip() for item in test_ids if item.strip()))
    content = "".join(f"{item}\n" for item in ordered)
    path.write_text(content, encoding="utf-8")


def baseline_paths(baseline_dir: Path) -> dict[str, Path]:
    return {
        "bytecode": baseline_dir / BYTECODE_BASELINE,
        "source": baseline_dir / SOURCE_BASELINE,
    }
