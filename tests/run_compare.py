#!/usr/bin/env python3
"""The differential suite: every program in tests/ compiled, run beside CPython.

Tests are independent -- separate processes, and artifacts namespaced by the
program's stem -- so they run concurrently. The default worker count is the
CPU count capped at 8, which is where the suite stops getting faster on this
project's own hardware (the work is subprocess spawns, not GIL-bound Python);
`PYIB_TEST_JOBS=n` overrides it, and `PYIB_TEST_JOBS=1` restores the old
serial behaviour. Results print in file order regardless of finish order, so
a red run reads the same as it always did.

The one thing that must stay ahead of the pool is the `cargo build`: every
worker assumes the compiler binary exists.
"""
from __future__ import annotations

import os
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor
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

    Only one exists now -- the emitter is gone, so the IR path is *the*
    compiler -- but keeping the shape lets a second one be added back without
    touching the comparison logic.
    """

    name: str
    # Appended to the artifact name so distinct builds do not overwrite each
    # other -- comparing them means having both on disk at once.
    suffix: str
    env: dict[str, str]


BACKENDS = (
    Backend("ir", "", {}),
)

# Not a `fuzz_*` harness -- it compares a compiled program against a ceiling
# rather than against CPython -- but it runs the same way: it generates its own
# programs and reports itself. See DESIGN.md#memory.
MEMORY_HARNESS = "memory_growth.py"


def backend_env(backend: Backend) -> dict[str, str]:
    """The environment for one backend."""
    env = dict(os.environ)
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
    return os.environ.get("PYIB_PYTHON") or sys.executable


def job_count() -> int:
    """Workers for the pool: `PYIB_TEST_JOBS`, else CPUs capped at 8.

    Beyond eight the suite measures nothing faster here -- clang links are the
    long pole and they are already machine-saturated -- while more workers
    make an OOM kill likelier on the bigger fuzz programs.
    """
    override = os.environ.get("PYIB_TEST_JOBS", "")
    if override:
        try:
            return max(1, int(override))
        except ValueError:
            print(f"ignoring non-numeric PYIB_TEST_JOBS={override!r}", file=sys.stderr)
    return min(os.cpu_count() or 4, 8)


@dataclass(frozen=True)
class Context:
    """What every worker needs; read-only, so it crosses threads freely."""

    pyib_bin: Path
    artifacts_dir: Path
    python_exe: str
    project_root: Path


def run_test(test: Path, ctx: Context) -> tuple[list[str], list[str]]:
    """Compile and compare one program.

    Returns the lines to print and any failure reports. Nothing here writes
    outside its own namespace: the artifact name is the program's stem, and
    the tests that touch the filesystem do so under their own /tmp paths.
    """
    tests_dir = Path(__file__).resolve().parent
    label = (
        test.name
        if test.parent == tests_dir
        else f"{test.parent.name}/{test.name}"
    )
    stem = test.stem if test.parent == tests_dir else test.parent.name
    failures: list[str] = []

    # CPython resolves imports relative to the script's own directory, so a
    # multi-module test has to run from there.
    expected = run_command([ctx.python_exe, str(test)], test.parent)

    outputs: dict[str, RunResult] = {}

    for backend in BACKENDS:
        compiled_bin = ctx.artifacts_dir / (stem + backend.suffix)
        compile_result = run_command(
            [str(ctx.pyib_bin), str(test), str(compiled_bin)],
            ctx.project_root,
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

        outputs[backend.name] = run_command([str(compiled_bin)], ctx.project_root)

        # The same binary again, collecting at every safepoint.
        #
        # DESIGN.md#memory Layer 2 only runs when allocation passes a threshold, so
        # on a test that allocates a handful of values it would never run at
        # all -- and a collector the suite never exercises is a collector
        # whose bugs ship. `PYIB_GC_STRESS` collects at every safepoint
        # instead, which turns "frees something still live" into a wrong
        # answer on the very next line rather than into a rare one.
        #
        # The string-key benchmark retains one million entries. Scanning the
        # growing map every iteration is quadratic under stress, so stress its
        # same operations at a bounded size; the full workload above still runs.
        stress_bin = compiled_bin
        stress_expected = outputs[backend.name]
        if test.name == "benchmark_string_keys.py":
            stress_source = ctx.artifacts_dir / (stem + backend.suffix + "_stress.py")
            source = test.read_text(encoding="utf-8")
            assert "RECORDS = 1000000" in source
            stress_source.write_text(
                source.replace("RECORDS = 1000000", "RECORDS = 2000"),
                encoding="utf-8",
            )
            stress_bin = stress_source.with_suffix("")
            stress_compile = run_command(
                [str(ctx.pyib_bin), str(stress_source), str(stress_bin)],
                ctx.project_root,
                env=backend_env(backend),
            )
            if stress_compile.returncode != 0:
                failures.append("\n".join([
                    f"[FAIL] {label}: stress compiler failed",
                    *describe("compiler", stress_compile),
                ]))
                continue
            stress_expected = run_command([ctx.python_exe, str(stress_source)], ctx.project_root)
        stressed = run_command(
            [str(stress_bin)],
            ctx.project_root,
            env={**os.environ, "PYIB_GC_STRESS": "1"},
        )
        if stressed != stress_expected:
            failures.append(
                "\n".join(
                    [
                        f"[FAIL] {label} [PYIB_GC_STRESS=1]: "
                        "collecting changed the answer",
                        *describe("expected", stress_expected),
                        *describe("collecting at every safepoint", stressed),
                    ]
                )
            )

    divergent = [name for name, run in outputs.items() if run != expected]
    if divergent:
        headline = f"[FAIL] {label}: output mismatch ({', '.join(divergent)})"
        report = [headline, *describe("cpython", expected)]
        for backend in BACKENDS:
            run = outputs.get(backend.name)
            if run is None:
                continue
            verdict = "differs" if run != expected else "matches cpython"
            report += describe(f"{backend.name} ({verdict})", run)
        failures.append("\n".join(report))
        return [f"==> {label}", *report], failures

    verdict = "PASS (" + ", ".join(b.name for b in BACKENDS) + ")"
    if len(outputs) == len(BACKENDS):
        return [f"==> {label}", verdict], failures
    # Every backend failed to compile; the failure reports carry the detail.
    return [f"==> {label}"], failures


def run_harness(harness: Path, backend: Backend, ctx: Context) -> tuple[int, str, str]:
    """Run one self-reporting harness; returns (exit status, stdout, stderr)."""
    result = run_command(
        [ctx.python_exe, str(harness)], ctx.project_root, env=backend_env(backend)
    )
    return result.returncode, result.stdout.rstrip(), result.stderr.rstrip()


def main() -> int:
    script_path = Path(__file__).resolve()
    tests_dir = script_path.parent
    project_root = tests_dir.parent

    pyib_bin = project_root / "target" / "release" / "pyib"
    artifacts_dir = tests_dir / ".pyib_artifacts"
    artifacts_dir.mkdir(exist_ok=True)

    python_exe = pick_python()
    # All child harnesses and bytecode extraction use this same interpreter.
    os.environ["PYIB_PYTHON"] = python_exe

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
        # Compiles the corpus through the *other* frontend and reports its
        # coverage, so it is a harness over these tests rather than one of them.
        "source_frontend.py",
        "run_jit.py",
        "bytecode_versions.py",
        "bench_jit.py",
        "bench_numpy_matmul.py",
        "bench_frontend.py",
        "bench_architecture.py",
        "architecture_checks.py",
        "bench_summary.py",
        "bench_compare.py",
        "bench_memory.py",
        # Times runtime primitives against CPython's and builds its own C
        # driver to do it; there is no pyib program here to diff. See the
        # file's header.
        "bench_runtime.py",
        # Times pyib against its own PYIB_PGO=1 builds; it compiles nothing
        # worth diffing. See the file's header.
        "bench_pgo.py",
        MEMORY_HARNESS,
        # Asserts exit codes and stderr rather than stdout, so it cannot be a
        # differential test -- see the file's header.
        "unguarded_errors.py",
        # A coverage probe against Codon's benchmark corpus, not a fixed-output
        # test: it fetches, adapts and compiles its own programs and reports
        # the count that run. See the file's header.
        "codon_compare.py",
        # Pinned upstream coverage audit; explicitly opt in to its download and
        # broad compatibility scan with `make cpython-audit`.
        "cpython_compat.py",
        # Reads the emitted `.ll` rather than running anything: asserts every
        # alloca is in an entry block. See the file's header.
        "ir_entry_allocas.py",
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
    ctx = Context(pyib_bin, artifacts_dir, python_exe, project_root)
    workers = job_count()
    print(f"Running {len(tests)} tests across {workers} workers...")

    # `map` yields in submission order, so the transcript reads the same as
    # the serial suite did -- file order -- while everything behind the first
    # unfinished test keeps running.
    with ThreadPoolExecutor(max_workers=workers) as pool:
        for lines, test_failures in pool.map(lambda t: run_test(t, ctx), tests):
            for line in lines:
                print(line)
            failures.extend(test_failures)

    if failures:
        print("\nMismatches found:")
        print("\n\n".join(failures))
    else:
        print("\nAll tests matched CPython output.")

    # Harnesses generate their own corpus, so they report themselves rather
    # than producing a fixed expected output. Each compiles its own programs by
    # invoking pyib. They run even when a fixed test failed -- a stack or table
    # limit shows up in a fuzzer long before any hand-written test crosses it,
    # and skipping them on a red suite is exactly how that run gets lost.
    #
    # Concurrent like the tests, for the same reason: each writes only under
    # its own name in .pyib_artifacts/. Their transcripts are held until their
    # turn in file order, so the output does not interleave mid-report.
    status = 1 if failures else 0
    plans = [
        (harness, backend)
        for harness in [
            *sorted(tests_dir.glob("fuzz_*.py")),
            tests_dir / MEMORY_HARNESS,
            tests_dir / "unguarded_errors.py",
            tests_dir / "run_jit.py",
            tests_dir / "bytecode_versions.py",
            tests_dir / "native_packages" / "test_packages.py",
            tests_dir / "native_packages" / "test_terminal.py",
            tests_dir / "native_packages" / "test_descriptors.py",
            tests_dir / "native_packages" / "test_builtin_types.py",
            tests_dir / "native_packages" / "test_string_subclasses.py",
            tests_dir / "native_packages" / "test_keyword_defaults.py",
            tests_dir / "native_packages" / "test_dataclasses.py",
            # The external-corpus coverage probe: reports the count of Codon's
            # benchmarks that compile, run and match CPython. See its header.
            tests_dir / "codon_compare.py",
            # DESIGN.md stage 6's measurement: how much of the corpus the source
            # frontend reaches, and whether what it reaches still matches CPython.
            tests_dir / "source_frontend.py",
            # An IR ratchet, not a differential test: an alloca outside an entry
            # block is a per-iteration stack allocation, which is a crash on a
            # big enough input and invisible on everything smaller.
            tests_dir / "ir_entry_allocas.py",
            tests_dir / "architecture_checks.py",
            tests_dir / "numpy_support" / "check_backend.py",
        ]
        for backend in BACKENDS
    ]
    with ThreadPoolExecutor(max_workers=workers) as pool:
        for (harness, backend), (returncode, transcript, err) in zip(
            plans, pool.map(lambda plan: run_harness(plan[0], plan[1], ctx), plans)
        ):
            print(f"\n==> {harness.name} [{backend.name}]")
            print(transcript)
            if returncode != 0:
                print(err, file=sys.stderr)
                status = 1
    return status


if __name__ == "__main__":
    raise SystemExit(main())
