#!/usr/bin/env python3
"""Exact compiler checks for staged BigInt support, including real native GC.

Build pyib first. This runner never rebuilds it or substitutes a Python fallback.
Use --phase literals before enabling arithmetic; --aot-only for sanitizer builds.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import os
import re
from pathlib import Path
import subprocess
import sys

ROOT = Path(__file__).resolve().parent.parent
CASES = {
    "literals": ("bigint_literals.py", "bigint_gc.py"),
    "arithmetic": ("bigint_arithmetic.py",),
    "divmod": ("bigint_divmod.py", "bigint_divmod_errors.py"),
}


def run(args, env):
    return subprocess.run([str(x) for x in args], cwd=ROOT, env=env,
                          capture_output=True, timeout=120)


def signature(proc):
    return proc.returncode, proc.stdout, proc.stderr


def require_equal(actual, expected, label):
    if signature(actual) != signature(expected):
        raise AssertionError(f"{label}\nactual={signature(actual)!r}\nexpected={signature(expected)!r}")


def prove_linkage(llvm, expected, label):
    # Every fixture constructs a heap integer. Archive calls must retain this
    # external declaration; linked bitcode defines it or inlines it away.
    external_constructor = re.search(
        r"(?m)^declare\b[^@\n]*@pyib_bigint_from_decimal\(", llvm) is not None
    actual = "archive" if external_constructor else "bitcode"
    if actual != expected:
        raise AssertionError(f"{label}: requested {expected}, emitted {actual}; "
                             "refusing to count silent archive fallback as bitcode coverage")
    return {"requested": expected, "observed": actual,
            "llvm_sha256": hashlib.sha256(llvm.encode()).hexdigest()}


def implementation_hashes():
    paths = {ROOT / "build.rs", ROOT / "Cargo.toml", ROOT / "Cargo.lock"}
    for directory in ("src", "runtime", "third_party"):
        paths.update(path for path in (ROOT / directory).rglob("*")
                     if path.is_file() and path.suffix in (".rs", ".py", ".c", ".h", ".cpp"))
    return {str(path.relative_to(ROOT)): hashlib.sha256(path.read_bytes()).hexdigest()
            for path in sorted(paths)}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--pyib", type=Path, default=ROOT / "target/release/pyib")
    parser.add_argument("--phase", choices=("literals", "arithmetic", "divmod", "all"), default="all")
    parser.add_argument("--aot-only", action="store_true")
    parser.add_argument("--require-sanitizer", action="store_true")
    parser.add_argument("--output", type=Path, default=ROOT / "tests/.pyib_artifacts/bigint/compiler")
    args = parser.parse_args()
    if args.require_sanitizer and not args.aot_only:
        parser.error("--require-sanitizer requires --aot-only")
    compiler = args.pyib.resolve(strict=True)
    args.output.mkdir(parents=True, exist_ok=True)
    env = dict(os.environ)
    for key in ("PYIB_FRONTEND", "PYIB_NO_BITCODE", "PYIB_JIT_BITCODE", "PYIB_GC_STRESS",
                "PYIB_NO_OPT", "PYIB_MODULE_OPT", "PYIB_DISABLE_NEW_OPTIMIZATIONS", "PYIB_CLANG"):
        env.pop(key, None)
    env["PYIB_PYTHON"] = sys.executable
    names = [name for phase, cases in CASES.items()
             if args.phase in (phase, "all") for name in cases]
    results = []
    linkages = ("archive",) if args.require_sanitizer else ("archive", "bitcode")
    expected_count = sum((1 if name == "bigint_gc.py" else 2) * len(linkages) * 2
                         * (1 if args.aot_only else 2) for name in names)
    manifest = {"status": "in_progress", "compiler": str(compiler),
                "compiler_sha256": hashlib.sha256(compiler.read_bytes()).hexdigest(),
                "phase": args.phase, "expected_checks": expected_count,
                "implementation_source_hashes": implementation_hashes(),
                "linkage_proofs": {},
                "source_hashes": {name: hashlib.sha256((ROOT / "tests/cases" / name).read_bytes()).hexdigest()
                                  for name in names}, "checks": results}
    manifest_path = args.output / "results.json"
    try:
        for name in names:
            script = ROOT / "tests/cases" / name
            oracle = run([sys.executable, script], env)
            if oracle.returncode:
                raise AssertionError(f"CPython oracle failed for {name}: {signature(oracle)!r}")
            # The GC fixture includes generator/class syntax beyond the source
            # frontend's guaranteed subset; bytecode tests that complete scenario.
            frontends = ("bytecode",) if name == "bigint_gc.py" else ("bytecode", "source-only")
            for frontend in frontends:
                for linkage in linkages:
                    mode_env = {**env, "PYIB_FRONTEND": frontend}
                    if linkage == "archive":
                        mode_env["PYIB_NO_BITCODE"] = "1"
                    else:
                        mode_env["PYIB_JIT_BITCODE"] = "1"
                    key = f"{script.stem}-{frontend}-{linkage}"
                    binary = args.output / key
                    compiled = run([compiler, script, binary], mode_env)
                    if compiled.returncode:
                        raise AssertionError(f"{key} compilation failed: {compiled.stderr!r}")
                    if args.require_sanitizer:
                        symbols = subprocess.run(["nm", str(binary)], capture_output=True, check=True).stdout
                        if b"__asan_init" not in symbols:
                            raise AssertionError("Refusing to report an uninstrumented binary as sanitized")
                    llvm = binary.with_suffix(".ll").read_text()
                    manifest["linkage_proofs"][key] = prove_linkage(llvm, linkage, key)
                    # In bitcode mode LLVM may inline the collector completely.
                    # The opaque archive call proves placement before inlining.
                    if name == "bigint_gc.py" and linkage == "archive" and "call void @pyib_gc_safepoint(" not in llvm:
                        raise AssertionError(f"{key}: GC fixture emitted no real collection safepoint")
                    for stress in (False, True):
                        check_env = dict(mode_env)
                        if stress:
                            check_env["PYIB_GC_STRESS"] = "1"
                        require_equal(run([binary], check_env), oracle, f"{key} AOT stress={stress}")
                        results.append({"case": name, "frontend": frontend, "linkage": linkage,
                                        "mode": "aot", "gc_stress": stress})
                        if not args.aot_only:
                            actual = run([compiler, "--jit", script], check_env)
                            expected = subprocess.CompletedProcess([], oracle.returncode, oracle.stdout,
                                                                   compiled.stderr + oracle.stderr)
                            require_equal(actual, expected, f"{key} JIT stress={stress}")
                            results.append({"case": name, "frontend": frontend, "linkage": linkage,
                                            "mode": "jit", "gc_stress": stress})
        if len(results) != expected_count:
            raise AssertionError(f"Expected {expected_count} checks, collected {len(results)}")
        manifest["status"] = "complete"
    finally:
        manifest_path.write_text(json.dumps(manifest, indent=2) + "\n")
    print(f"{len(results)} exact native compiler checks passed; {manifest_path}")


if __name__ == "__main__":
    main()
