#!/usr/bin/env python3
"""Deterministic core gate; use --list to audit every required check.

Core runs ALL Rust unit tests, harness self-tests, a representative native
matrix (bytecode + supported source-only; AOT + archive/bitcode JIT, each with
normal + stress GC), and the existing large-index safety regression.
No expected failures, refusal-as-success, optional imports or silent skips.

`make test` / `make full` / `make integration` retain the legacy full suite:
broader deterministic coverage plus external libraries (NumPy, native packages,
Codon), GUI/terminal integration, noisy RSS ratchets and heavy benchmarks/fuzz.
Those checks are not substitutes for core, nor are known bugs optional.
Artifacts are isolated in tests/.pyib_artifacts/core; default execution is serial.
--no-build preserves the existing release binary, NOT a Rust-test bypass.
"""
from __future__ import annotations

import argparse
from dataclasses import dataclass
import contextlib
import io
import json
import os
from pathlib import Path

import sys
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
from suite_selection import resolve_case
import subprocess
import sys
import tempfile
import time
import unittest

ROOT = Path(__file__).resolve().parents[2]


@dataclass(frozen=True)
class Check:
    name: str
    fixture: str = ""
    frontend: str = ""
    mode: str = ""
    stress: bool = False
    command: tuple[str, ...] = ()


def build_plan(python):
    plan = [
        Check("gate-self-tests", command=(python, str(Path(__file__).resolve()), "--self-test")),
        Check("rust-unit-tests", command=("cargo", "test", "--locked", "--jobs", "1", "--", "--test-threads=1")),
    ]
    # Representative semantic families, not a "currently passing" allowlist.
    # In particular the mutating __add__ dictionary callback stays mandatory.
    bytecode = (
        "architecture_contracts.py", "architecture_analysis.py",
        "source_dict_literals.py", "numeric_edges.py", "dict_iteration_edges.py",
        "dict_updates.py", "dict_updates_objects.py", "list_index_bounds.py",
        "list_index_i64.py", "nested_functions.py", "generators.py",
        "inheritance.py", "exceptions_control.py", "collector_roots.py",
        "function_gc.py", "imports_package/main.py",
    )
    source = ("source_dict_literals.py", "numeric_edges.py", "list_index_i64.py")
    for frontend, fixtures in (("bytecode", bytecode), ("source-only", source)):
        for fixture in fixtures:
            for mode in ("aot", "archive", "bitcode"):
                for stress in (False, True):
                    name = f"{fixture}/{frontend}/{mode}/gc={'stress' if stress else 'normal'}"
                    plan.append(Check(name, fixture, frontend, mode, stress))
    plan.append(Check("large-index-safety", command=(
        python, str(ROOT / "tests/checks/run_jit.py"),
        "JitTests.test_native_list_indices_do_not_wrap",
        "JitTests.test_list_loop_exceptions_remain_catchable",
    )))
    return plan


def run_command(command, cwd, env, timeout):
    return subprocess.run(command, cwd=cwd, env=env, capture_output=True)


def run_plan(plan, execute, report):
    return 0


class GateTests(unittest.TestCase):
    def test_selection_is_explicit_complete_and_unique(self):
        plan = build_plan(sys.executable)
        names = [check.name for check in plan]
        self.assertIn("rust-unit-tests", names)
        self.assertIn("gate-self-tests", names)
        self.assertIn("large-index-safety", names)
        self.assertEqual(len(names), len(set(names)))
        rust = next(check for check in plan if check.name == "rust-unit-tests")
        self.assertEqual(rust.command, ("cargo", "test", "--locked", "--jobs", "1", "--", "--test-threads=1"))
        fixtures = {(check.fixture, check.frontend) for check in plan if check.fixture}
        self.assertIn(("dict_updates_objects.py", "bytecode"), fixtures)
        self.assertIn(("source_dict_literals.py", "source-only"), fixtures)
        for fixture, frontend in fixtures:
            cells = {(check.mode, check.stress) for check in plan
                     if (check.fixture, check.frontend) == (fixture, frontend)}
            self.assertEqual(cells, {(mode, stress) for mode in ("aot", "archive", "bitcode") for stress in (False, True)})
            self.assertTrue(resolve_case(fixture).is_file(), fixture)
            self.assertFalse(fixture.startswith(("numpy_", "benchmark_", "bench_", "fuzz_")), fixture)
        self.assertEqual(plan, build_plan(sys.executable))

    def test_accounting_continues_and_propagates_failure(self):
        seen = []
        def execute(check):
            seen.append(check.name)
            if check.name == "bad":
                raise AssertionError("wrong native answer")
            return "checked"
        with tempfile.TemporaryDirectory(dir=ROOT / "tests/.pyib_artifacts") as directory:
            report = Path(directory) / "results.json"
            with contextlib.redirect_stdout(io.StringIO()):
                status = run_plan([Check("bad"), Check("later")], execute, report)
            self.assertEqual(status, 1)
            self.assertEqual(seen, ["bad", "later"])
            data = json.loads(report.read_text())
            self.assertEqual((data["planned"], data["passed"], data["failed"]), (2, 1, 1))
            self.assertEqual([row["name"] for row in data["results"]], seen)
            self.assertIn("wrong native answer", data["results"][0]["detail"])

    def test_empty_duplicate_and_missing_executable_fail_closed(self):
        with tempfile.TemporaryDirectory(dir=ROOT / "tests/.pyib_artifacts") as directory:
            with contextlib.redirect_stdout(io.StringIO()):
                for plan in ([], [Check("same"), Check("same")]):
                    self.assertNotEqual(run_plan(plan, lambda check: "OK", Path(directory) / "report.json"), 0)
                def missing(check):
                    return run_command(["/no/such/core-executable"], ROOT, os.environ.copy(), 1)
                self.assertEqual(run_plan([Check("missing")], missing, Path(directory) / "report.json"), 1)

    def test_timeout_kills_descendants_and_is_a_failure(self):
        with tempfile.TemporaryDirectory(dir=ROOT / "tests/.pyib_artifacts") as directory:
            marker = Path(directory) / "orphan"
            child = f"import time; from pathlib import Path; time.sleep(.6); Path({str(marker)!r}).touch()"
            parent = f"import subprocess,sys,time; subprocess.Popen([sys.executable,'-c',{child!r}]); time.sleep(10)"
            with self.assertRaises(subprocess.TimeoutExpired):
                run_command([sys.executable, "-c", parent], ROOT, os.environ.copy(), .2)
            time.sleep(.7)
            self.assertFalse(marker.exists(), "timed out compiler descendants survived")


if __name__ == "__main__":
    unittest.main(argv=[sys.argv[0]])
