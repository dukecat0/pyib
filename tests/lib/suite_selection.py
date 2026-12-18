"""Native input programs shared by test and benchmark runners.

Only cases/*.py and cases/*/main.py are compilable inputs. Helpers, Python
unittests and orchestration stay outside that directory, so discovery never
needs a growing list of harness names to exclude.
"""
from __future__ import annotations

import argparse
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
TESTS_DIR = ROOT / "tests"
CASES_DIR = TESTS_DIR / "cases"
ARTIFACTS_DIR = TESTS_DIR / ".pyib_artifacts"
BENCHMARKS_DIR = ROOT / "benchmarks"


def resolve_case(case_id: str) -> Path:
    path = CASES_DIR / case_id
    if not path.is_file():
        raise FileNotFoundError(f"native test case not found: {path}")
    return path


def case_id(program: Path, cases_dir: Path = CASES_DIR) -> str:
    return program.relative_to(cases_dir).as_posix()


def artifact_key(program: Path, cases_dir: Path = CASES_DIR) -> str:
    identity = case_id(program, cases_dir)
    if identity.endswith("/main.py"):
        identity = identity.removesuffix("/main.py")
    else:
        identity = identity.removesuffix(".py")
    return identity.replace("/", "__")


def discover_programs(cases_dir: Path = CASES_DIR) -> list[Path]:
    if not cases_dir.is_dir():
        raise FileNotFoundError(f"native test corpus not found: {cases_dir}")
    programs = sorted(cases_dir.glob("*.py")) + sorted(cases_dir.glob("*/main.py"))
    keys: dict[str, Path] = {}
    for program in programs:
        key = artifact_key(program, cases_dir)
        if key in keys:
            raise ValueError(f"duplicate artifact key {key!r}: {keys[key]} and {program}")
        keys[key] = program
    return programs


def benchmark_programs(use_all: bool = False, pattern: str | None = None) -> list[Path]:
    programs = (discover_programs() if use_all else
                sorted(CASES_DIR.glob("benchmark_*.py")) + [resolve_case("fib.py")])
    if pattern:
        programs = [p for p in programs if pattern in p.name]
    return programs


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--benchmarks", action="store_true", help="list only default benchmark inputs")
    parser.add_argument("--records", action="store_true", help="print case ID, source and artifact key as TSV")
    args = parser.parse_args()
    programs = benchmark_programs() if args.benchmarks else discover_programs()
    for program in programs:
        print(f"{case_id(program)}\t{program}\t{artifact_key(program)}" if args.records else program)


if __name__ == "__main__":
    main()
