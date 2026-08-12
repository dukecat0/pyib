#!/usr/bin/env python3
from __future__ import annotations

import os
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


@dataclass(frozen=True)
class Backend:
    """One way of compiling a program.

    The compiler picks its path from the environment, so a suite run only ever
    exercised whichever one the caller happened to set. Naming both here lets a
    single invocation compile every test twice and say which path is wrong.
    """

    name: str
    # Appended to the artifact name so the two builds do not overwrite each
    # other -- comparing them means having both on disk at once.
    suffix: str
    env: dict[str, str]


BACKENDS = (
    Backend("emitter", "", {}),
    Backend("ir", ".ir", {"PYIB_USE_IR": "1"}),
)

# Not a `fuzz_*` harness -- it compares a compiled program against a ceiling
# rather than against CPython -- but it runs the same way: it generates its own
# programs and reports itself. See MEMORY.md.
MEMORY_HARNESS = "memory_growth.py"


def backend_env(backend: Backend) -> dict[str, str]:
    """The environment for one backend, with the other's settings removed.

    `PYIB_USE_IR=1 python3 tests/run_compare.py` is how the IR path used to be
    run, and inheriting that would compile the "emitter" build through the IR
    too -- two identical runs reported as agreement.
    """
    env = {k: v for k, v in os.environ.items() if k != "PYIB_USE_IR"}
    env.update(backend.env)
    return env


def run_command(
    args: list[str], cwd: Path, env: dict[str, str] | None = None
) -> RunResult:
    proc = subprocess.run(
        args,
        cwd=str(cwd),
        capture_output=True,
        text=True,
        encoding="utf-8",
        errors="replace",
        env=env,
    )
    return RunResult(proc.returncode, proc.stdout, proc.stderr)


def describe(label: str, result: RunResult) -> list[str]:
    lines = [f"--- {label}: exit {result.returncode} ---"]
    for stream, text in (("stdout", result.stdout), ("stderr", result.stderr)):
        text = text.rstrip()
        lines.append(f"{stream}: (empty)" if not text else f"{stream}:\n{text}")
    return lines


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
    harnesses = {
        script_path.name,
        "bench_summary.py",
        "bench_compare.py",
        MEMORY_HARNESS,
    }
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

        stem = test.stem if test.parent == tests_dir else test.parent.name
        outputs: dict[str, RunResult] = {}

        for backend in BACKENDS:
            compiled_bin = artifacts_dir / (stem + backend.suffix)
            compile_result = run_command(
                [str(pyib_bin), str(test), str(compiled_bin)],
                project_root,
                env=backend_env(backend),
            )

            if compile_result.returncode != 0:
                failures.append(
                    "\n".join(
                        [
                            f"[FAIL] {label} [{backend.name}]: compiler failed",
                            f"compiler exit: {compile_result.returncode}",
                            "compiler stdout:",
                            compile_result.stdout.rstrip(),
                            "compiler stderr:",
                            compile_result.stderr.rstrip(),
                        ]
                    )
                )
                continue

            outputs[backend.name] = run_command([str(compiled_bin)], project_root)

            # The same binary again, collecting at every safepoint.
            #
            # MEMORY.md Layer 2 only runs when allocation passes a threshold, so
            # on a test that allocates a handful of values it would never run at
            # all -- and a collector the suite never exercises is a collector
            # whose bugs ship. `PYIB_GC_STRESS` collects at every safepoint
            # instead, which turns "frees something still live" into a wrong
            # answer on the very next line rather than into a rare one.
            #
            # No recompilation: it is a runtime switch, so this costs one extra
            # run of a program that already exists. Only the IR path emits
            # safepoints, so only the IR path is worth re-running.
            if backend.name == "ir":
                stressed = run_command(
                    [str(compiled_bin)],
                    project_root,
                    env={**os.environ, "PYIB_GC_STRESS": "1"},
                )
                if stressed != outputs[backend.name]:
                    failures.append(
                        "\n".join(
                            [
                                f"[FAIL] {label} [ir, PYIB_GC_STRESS=1]: "
                                "collecting changed the answer",
                                *describe("without collection", outputs[backend.name]),
                                *describe("collecting at every safepoint", stressed),
                            ]
                        )
                    )

        divergent = [name for name, run in outputs.items() if run != expected]
        # The two backends are meant to be the same compiler reached two ways,
        # so disagreeing with *each other* is a stronger statement than either
        # comparison against CPython: it says the IR path changed a program's
        # meaning, whichever of the two CPython agrees with.
        built = [outputs[b.name] for b in BACKENDS if b.name in outputs]
        backends_disagree = len(built) == len(BACKENDS) and built[0] != built[1]

        if backends_disagree:
            headline = f"[FAIL] {label}: the backends disagree with each other"
        elif divergent:
            headline = f"[FAIL] {label}: output mismatch ({', '.join(divergent)})"
        else:
            if len(outputs) == len(BACKENDS):
                print("PASS (" + ", ".join(b.name for b in BACKENDS) + ")")
            continue

        report = [headline, *describe("cpython", expected)]
        for backend in BACKENDS:
            run = outputs.get(backend.name)
            if run is None:
                continue
            verdict = "differs" if run != expected else "matches cpython"
            report += describe(f"{backend.name} ({verdict})", run)
        failures.append("\n".join(report))

    if failures:
        print("\nMismatches found:")
        print("\n\n".join(failures))
        return 1

    print("\nAll tests matched CPython output.")

    # Harnesses generate their own corpus, so they report themselves rather
    # than producing a fixed expected output. Each compiles its own programs by
    # invoking pyib, so the backend is chosen the same way: by the environment
    # they inherit. The memory harness runs per backend for that reason too --
    # what a program allocates is a property of the code emitted for it, so a
    # path that allocated differently would otherwise go unmeasured.
    status = 0
    for harness in [*sorted(tests_dir.glob("fuzz_*.py")), tests_dir / MEMORY_HARNESS]:
        for backend in BACKENDS:
            print(f"\n==> {harness.name} [{backend.name}]")
            result = run_command(
                [python_exe, str(harness)], project_root, env=backend_env(backend)
            )
            print(result.stdout.rstrip())
            if result.returncode != 0:
                print(result.stderr.rstrip(), file=sys.stderr)
                status = 1
    return status


if __name__ == "__main__":
    raise SystemExit(main())
