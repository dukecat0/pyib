#!/usr/bin/env python3
from __future__ import annotations

import shutil
import subprocess
import sys
from dataclasses import dataclass
from pathlib import Path


@dataclass
class RunResult:
    returncode: int
    stdout: str
    stderr: str


def run_command(args: list[str], cwd: Path) -> RunResult:
    proc = subprocess.run(
        args,
        cwd=str(cwd),
        capture_output=True,
        text=True,
        encoding="utf-8",
        errors="replace",
    )
    return RunResult(proc.returncode, proc.stdout, proc.stderr)


def pick_python() -> str:
    for candidate in ("python3", "python"):
        if shutil.which(candidate):
            return candidate
    raise RuntimeError("No python interpreter found in PATH (tried python3, python)")


def main() -> int:
    script_path = Path(__file__).resolve()
    tests_dir = script_path.parent
    project_root = tests_dir.parent

    pyib_bin = project_root / "target" / "release" / "pyib"
    artifacts_dir = tests_dir / ".pyib_artifacts"
    artifacts_dir.mkdir(exist_ok=True)

    python_exe = pick_python()

    print("Building pyib (release)...")
    build_result = run_command(["cargo", "build", "--release"], project_root)
    if build_result.returncode != 0:
        print("Build failed:")
        print(build_result.stdout, end="")
        print(build_result.stderr, end="", file=sys.stderr)
        return 2

    if not pyib_bin.exists():
        print(f"Expected compiler binary not found: {pyib_bin}", file=sys.stderr)
        return 2

    # Single-file tests sit directly in tests/. A multi-module test is a
    # subdirectory with a main.py; its siblings are imported, not compiled on
    # their own, so they must not be picked up as tests themselves. `fuzz_*.py`
    # are harnesses that generate and check their own programs, run separately
    # below rather than compiled as tests.
    #
    # The rest of the harnesses are named, because they have nothing in common
    # to match on. They are ordinary Python that imports whatever it needs, so
    # compiling them is not a meaningful test -- it just reports the first
    # unsupported import.
    harnesses = {script_path.name, "bench_summary.py"}
    tests = sorted(
        p
        for p in tests_dir.glob("*.py")
        if p.name not in harnesses and not p.name.startswith("fuzz_")
    )
    tests += sorted(tests_dir.glob("*/main.py"))

    if not tests:
        print("No Python test files found.")
        return 0

    failures: list[str] = []

    for test in tests:
        label = (
            test.name
            if test.parent == tests_dir
            else f"{test.parent.name}/{test.name}"
        )
        print(f"\n==> {label}")

        # CPython resolves imports relative to the script's own directory, so a
        # multi-module test has to run from there.
        expected = run_command([python_exe, str(test)], test.parent)

        compiled_bin = artifacts_dir / (
            test.stem if test.parent == tests_dir else test.parent.name
        )
        compile_result = run_command([str(pyib_bin), str(test), str(compiled_bin)], project_root)

        if compile_result.returncode != 0:
            failures.append(
                "\n".join(
                    [
                        f"[FAIL] {label}: compiler failed",
                        f"compiler exit: {compile_result.returncode}",
                        "compiler stdout:",
                        compile_result.stdout.rstrip(),
                        "compiler stderr:",
                        compile_result.stderr.rstrip(),
                    ]
                )
            )
            continue

        actual = run_command([str(compiled_bin)], project_root)

        differs = (
            expected.returncode != actual.returncode
            or expected.stdout != actual.stdout
            or expected.stderr != actual.stderr
        )

        if differs:
            failures.append(
                "\n".join(
                    [
                        f"[FAIL] {label}: output mismatch",
                        f"python exit:   {expected.returncode}",
                        f"compiled exit: {actual.returncode}",
                        "--- python stdout ---",
                        expected.stdout.rstrip(),
                        "--- compiled stdout ---",
                        actual.stdout.rstrip(),
                        "--- python stderr ---",
                        expected.stderr.rstrip(),
                        "--- compiled stderr ---",
                        actual.stderr.rstrip(),
                    ]
                )
            )
        else:
            print("PASS")

    if failures:
        print("\nMismatches found:")
        print("\n\n".join(failures))
        return 1

    print("\nAll tests matched CPython output.")

    # Differential harnesses generate their own corpus, so they report
    # themselves rather than producing a fixed expected output.
    status = 0
    for harness in sorted(tests_dir.glob("fuzz_*.py")):
        print(f"\n==> {harness.name}")
        result = run_command([python_exe, str(harness)], project_root)
        print(result.stdout.rstrip())
        if result.returncode != 0:
            print(result.stderr.rstrip(), file=sys.stderr)
            status = 1
    return status


if __name__ == "__main__":
    raise SystemExit(main())
