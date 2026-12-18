"""Small shared helpers; benchmark policies and timing boundaries stay local."""
from __future__ import annotations

import hashlib
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import time

# Entry points also work as direct files, without installation or PYTHONPATH.
ROOT = Path(__file__).resolve().parents[1]
TESTS_DIR = ROOT / "tests"
sys.path.insert(0, str(TESTS_DIR / "lib"))
sys.path.insert(0, str(TESTS_DIR / "checks"))
from suite_selection import artifact_key, benchmark_programs, resolve_case  # noqa: E402


def table(rows, headers):
    widths = [len(h) for h in headers]
    for row in rows:
        for i, cell in enumerate(row):
            widths[i] = max(widths[i], len(cell))

    def line(cells):
        parts = [cells[0].ljust(widths[0])]
        parts += [cell.rjust(widths[i + 1]) for i, cell in enumerate(cells[1:])]
        return "  ".join(parts).rstrip()

    out = [line(headers), "  ".join("-" * w for w in widths)]
    out += [line(row) for row in rows]
    return "\n".join(out)


def fmt_time(seconds):
    if seconds is None:
        return "-"
    if seconds >= 1:
        return f"{seconds:.2f}s"
    if seconds >= 0.001:
        return f"{seconds * 1000:.1f}ms"
    return f"{seconds * 1e6:.0f}us"


def geomean(values):
    if not values:
        return 0.0
    product = 1.0
    for value in values:
        product *= value
    return product ** (1 / len(values))


def find_codon() -> Path | None:
    override = os.environ.get("CODON")
    if override:
        path = Path(override).expanduser()
        return path if path.exists() else None
    bundled = Path.home() / ".codon" / "bin" / "codon"
    if bundled.exists():
        return bundled
    found = shutil.which("codon")
    return Path(found) if found else None


def find_nuitka(python: str | None = "python3.12") -> list[str] | None:
    override = os.environ.get("NUITKA")
    if override:
        path = Path(override).expanduser()
        return [str(path)] if path.exists() else None
    if python:
        candidate = Path(python).expanduser()
        interp = str(candidate) if candidate.is_file() else shutil.which(python)
        if interp:
            try:
                probe = subprocess.run(
                    [interp, "-c", "import nuitka"],
                    capture_output=True,
                    timeout=15,
                )
            except (OSError, subprocess.TimeoutExpired):
                probe = None
            if probe is not None and probe.returncode == 0:
                return [interp, "-m", "nuitka"]
    found = shutil.which("nuitka")
    return [found] if found else None


def link_codon_runtime(codon: Path, directory: Path) -> None:
    """Keep Codon's @loader_path libomp dependency beside its executable."""
    lib = codon.parent.parent / "lib" / "codon" / "libomp.dylib"
    if not lib.exists():
        return
    target = directory / lib.name
    if not target.exists():
        target.symlink_to(lib)


def compiler_source_hash():
    """Include unstaged and new sources, not just the current Git commit."""
    digest = hashlib.sha256()
    paths = [ROOT / name for name in ("Cargo.toml", "Cargo.lock", "build.rs")]
    paths += [p for folder in ("src", "runtime") for p in (ROOT / folder).rglob("*") if p.is_file()]
    for path in sorted(paths):
        digest.update(str(path.relative_to(ROOT)).replace("\\", "/").encode())
        digest.update(b"\0")
        digest.update(path.read_bytes())
        digest.update(b"\0")
    return digest.hexdigest()


def command(args, env):
    """Return a checked byte-output process and launch-inclusive seconds."""
    started = time.perf_counter()
    result = subprocess.run(args, cwd=ROOT, env=env, capture_output=True, timeout=120)
    wall = time.perf_counter() - started
    if result.returncode:
        raise RuntimeError(f"{args!r} exited {result.returncode}:\n{result.stderr.decode(errors='replace')}")
    return result, wall


def timing_records(stderr: bytes) -> list[dict]:
    return [json.loads(line.removeprefix(b"pyib-timing "))
            for line in stderr.splitlines() if line.startswith(b"pyib-timing ")]
