#!/usr/bin/env python3
"""Fetch and audit a pinned CPython corpus without counting launcher/stub passes.

Run with Python 3.12 on Linux/macOS/WSL. The upstream tree and detailed results
live in .pyib_artifacts; only the compact report needs to be checked in.
"""
from __future__ import annotations

import argparse
import ast
import builtins
import concurrent.futures
import copy
from collections import Counter, defaultdict
import hashlib
import json
import os
from pathlib import Path
import re
import signal
import shutil
import subprocess
import symtable
import sys
import tarfile
import time
import tokenize
import urllib.request

ROOT = Path(__file__).resolve().parents[2]
ARTIFACTS = ROOT / "tests/.pyib_artifacts/cpython"
VERSION = "3.12.3"
URL = f"https://www.python.org/ftp/python/{VERSION}/Python-{VERSION}.tar.xz"
SHA256 = "56bfef1fdfc1221ce6720e43a661e3eb41785dd914ce99698d8c7896af4bdaa1"
DEFAULT_MODULES = "bool,int,float,complex,dict,set,tuple,list,range,str,unicode,string,bytes,builtin,grammar,opcodes,augassign,fstring,generators,exceptions,math,cmath,statistics,re,enum,csv,argparse,random,os,posixpath,pathlib,urllib"
SAFE_IMPORTS = set("math cmath re statistics string operator itertools functools collections decimal fractions struct pickle copy types sys builtins array enum csv argparse random".split())
MARKER = "PYIB_CPYTHON_OK"
PRELUDE = '''_audit_checks = 0
def _audit_check(value):
    global _audit_checks
    _audit_checks += 1
    if not value:
        raise AssertionError("upstream assertion failed")
'''


def fetch(destination: Path) -> Path:
    archive = destination.parent / f"cpython-{VERSION}.tar.xz"
    destination.parent.mkdir(parents=True, exist_ok=True)
    if not archive.exists():
        temporary = archive.with_suffix(".download")
        with urllib.request.urlopen(URL, timeout=60) as response, temporary.open("wb") as out:
            while block := response.read(1024 * 1024):
                out.write(block)
        temporary.replace(archive)
    if hashlib.sha256(archive.read_bytes()).hexdigest() != SHA256:
        raise RuntimeError(f"Checksum mismatch: {archive}")
    stamp = destination / ".pyib-corpus-sha256"
    if not stamp.exists() or stamp.read_text().strip() != SHA256:
        with tarfile.open(archive) as source:
            # Validate paths and reject links/devices, including on Python 3.12
            # versions predating extraction-filter defaults.
            for entry in source:
                target = (destination.parent / entry.name).resolve()
                if not target.is_relative_to(destination.resolve()):
                    raise RuntimeError(f"Unsafe archive path: {entry.name}")
                if not (entry.isfile() or entry.isdir()):
                    continue
                source.extract(entry, destination.parent, filter="data")
        stamp.write_text(SHA256 + "\n")
    return destination


def read_tree(path):
    with tokenize.open(path) as source:
        return ast.parse(source.read(), filename=str(path))


def inventory(corpus):
    """Inventory syntax, not dynamic test discovery: never import upstream code."""
    records = []
    for path in sorted(corpus.rglob("*.py")):
        relative = path.relative_to(corpus)
        if not ("test" in relative.parts or "tests" in relative.parts
                or any(part.startswith("test_") for part in relative.parts)):
            continue
        record = {"file": relative.as_posix()}
        try:
            tree = read_tree(path)
            record["test_definitions"] = sum(
                isinstance(node, (ast.FunctionDef, ast.AsyncFunctionDef))
                and node.name.startswith("test") for node in ast.walk(tree))
            record["imports"] = sorted({
                name for node in ast.walk(tree)
                for name in ([alias.name for alias in node.names] if isinstance(node, ast.Import)
                             else [node.module or "."] if isinstance(node, ast.ImportFrom) else [])})
            record["async_definitions"] = sum(isinstance(n, ast.AsyncFunctionDef) for n in ast.walk(tree))
        except (SyntaxError, UnicodeError) as error:
            # Invalid-syntax fixtures are deliberately part of the corpus.
            record["parse_error"] = str(error)
        records.append(record)
    return records


class Ineligible(Exception):
    pass


def self_call(node, name=None):
    return (isinstance(node, ast.Call) and isinstance(node.func, ast.Attribute)
            and isinstance(node.func.value, ast.Name) and node.func.value.id == "self"
            and (name is None or node.func.attr == name))


def check(value):
    return ast.Expr(ast.Call(ast.Name("_audit_check", ast.Load()), [value], []))


class Assertions(ast.NodeTransformer):
    """Adapt only basic assertions; refuse fixtures, decorators and message checks."""
    comparisons = {
        "assertEqual": ast.Eq, "assertNotEqual": ast.NotEq,
        "assertIs": ast.Is, "assertIsNot": ast.IsNot,
        "assertIn": ast.In, "assertNotIn": ast.NotIn,
        "assertGreater": ast.Gt, "assertGreaterEqual": ast.GtE,
        "assertLess": ast.Lt, "assertLessEqual": ast.LtE,
    }

    def __init__(self):
        self.serial = 0

    def evaluate(self, value):
        self.serial += 1
        name = f"_pyib_cpython_assert_arg_{self.serial}"
        return (ast.Assign([ast.Name(name, ast.Store())], value), ast.Name(name, ast.Load()))

    def visit_Expr(self, node):
        call = node.value
        if not self_call(call):
            return self.generic_visit(node)
        name = call.func.attr
        if call.keywords:
            raise Ineligible("assertion keywords/message semantics")
        if name == "fail" and len(call.args) <= 1:
            return ast.Raise(ast.Call(ast.Name("AssertionError", ast.Load()), call.args, []), None)
        if name == "assertRaises" and len(call.args) >= 2:
            # unittest evaluates call arguments before it starts catching.
            # Moving a raising argument expression inside the try would hide
            # failures in the test itself.
            assignments, values = zip(*(self.evaluate(value) for value in call.args))
            return [*assignments, self.raises(values[0], [ast.Expr(ast.Call(values[1], list(values[2:]), []))])]
        if name in self.comparisons and len(call.args) == 2:
            expression = ast.Compare(call.args[0], [self.comparisons[name]()], [call.args[1]])
        elif name in ("assertTrue", "assertFalse") and len(call.args) == 1:
            expression = call.args[0]
            if name == "assertFalse":
                expression = ast.UnaryOp(ast.Not(), expression)
        elif name in ("assertIsNone", "assertIsNotNone") and len(call.args) == 1:
            expression = ast.Compare(call.args[0], [ast.Is() if name == "assertIsNone" else ast.IsNot()], [ast.Constant(None)])
        elif name in ("assertIsInstance", "assertNotIsInstance") and len(call.args) == 2:
            expression = ast.Call(ast.Name("isinstance", ast.Load()), call.args, [])
            if name == "assertNotIsInstance":
                expression = ast.UnaryOp(ast.Not(), expression)
        else:
            raise Ineligible(f"assertion/helper {name}")
        return check(expression)

    def raises(self, exception, body):
        # try/except/else ensures unexpected exceptions still propagate and an
        # absent exception fails; only the expected catch counts as an assertion.
        return ast.Try(body, [ast.ExceptHandler(exception, None, [check(ast.Constant(True))])],
                       [ast.Raise(ast.Call(ast.Name("AssertionError", ast.Load()),
                                           [ast.Constant("expected exception was not raised")], []), None)], [])

    def visit_With(self, node):
        if len(node.items) == 1 and self_call(node.items[0].context_expr, "assertRaises"):
            call = node.items[0].context_expr
            if len(call.args) != 1 or call.keywords or node.items[0].optional_vars:
                raise Ineligible("exception context inspection")
            body = []
            for statement in node.body:
                adapted = self.visit(statement)
                body.extend(adapted if isinstance(adapted, list) else [adapted])
            assignment, exception = self.evaluate(call.args[0])
            return [assignment, self.raises(exception, body)]
        return self.generic_visit(node)


def globals_used(source):
    table = symtable.symtable(source, "<probe>", "exec")
    result = set()
    def collect(scope):
        for symbol in scope.get_symbols():
            if symbol.is_referenced() and symbol.is_global():
                result.add(symbol.get_name())
        for child in scope.get_children():
            collect(child)
    collect(table)
    return result


def fixture_free(owner, module, seen=None):
    """Refuse inherited setup too; an isolated body must not need a fixture."""
    seen = set() if seen is None else seen
    if owner.name in seen:
        return False
    seen.add(owner.name)
    hooks = {"setUp", "setUpClass", "tearDown", "tearDownClass", "__init__", "__new__",
             "fail", "assertRaises", "assertTrue", "assertFalse", "assertIsNone", "assertIsNotNone",
             "assertIsInstance", "assertNotIsInstance", *Assertions.comparisons}
    if owner.decorator_list or owner.keywords or any(
        isinstance(n, (ast.FunctionDef, ast.AsyncFunctionDef)) and n.name in hooks for n in owner.body):
        return False
    parents = {n.name: n for n in module.body if isinstance(n, ast.ClassDef)}
    for base in owner.bases:
        if ast.unparse(base) in ("unittest.TestCase", "TestCase", "object"):
            continue
        if not isinstance(base, ast.Name) or base.id not in parents:
            return False
        if not fixture_free(parents[base.id], module, seen.copy()):
            return False
    return True


def adapt(method, owner, module):
    module_hooks = {"setUpModule", "tearDownModule"}
    if (method.decorator_list or not fixture_free(owner, module)
            or any(isinstance(n, (ast.FunctionDef, ast.AsyncFunctionDef)) and n.name in module_hooks
                   for n in module.body)):
        raise Ineligible("decorator or class fixture")
    parameters = method.args
    if (len(parameters.args) != 1 or parameters.args[0].arg != "self" or parameters.posonlyargs
            or parameters.kwonlyargs or parameters.vararg or parameters.kwarg or parameters.defaults):
        raise Ineligible("test parameters")
    function = copy.deepcopy(method)
    if any(isinstance(n, ast.Name) and n.id.startswith("_pyib_cpython_assert_arg_") for n in ast.walk(function)):
        raise Ineligible("adapter temporary name collision")
    function.name = "_audit_test"
    function.args = ast.arguments(posonlyargs=[], args=[], kwonlyargs=[], kw_defaults=[], defaults=[])
    function.returns = None
    function = Assertions().visit(function)
    for node in ast.walk(function):
        imported_modules = ([alias.name for alias in node.names] if isinstance(node, ast.Import)
                            else [node.module or ""] if isinstance(node, ast.ImportFrom) else [])
        if any(name.split(".")[0] not in SAFE_IMPORTS for name in imported_modules):
            raise Ineligible("resource/implementation-specific import inside test")
    if any(isinstance(node, ast.Name) and node.id == "self" for node in ast.walk(function)):
        raise Ineligible("self fixture/helper")
    if not any(isinstance(n, ast.Call) and isinstance(n.func, ast.Name) and n.func.id == "_audit_check"
               for n in ast.walk(function)):
        raise Ineligible("no supported assertions")
    body = ast.unparse(ast.fix_missing_locations(function))
    required = globals_used(body) - set(dir(builtins)) - {"_audit_check", "_audit_test"}
    imports = []
    # Import only names used by the test. Do not pull in test.support or the
    # upstream runner; do not guess values for module globals or type fixtures.
    imported = set()
    for statement in module.body:
        if isinstance(statement, ast.Import):
            for alias in statement.names:
                bound = alias.asname or alias.name.split(".")[0]
                if bound in required and alias.name.split(".")[0] in SAFE_IMPORTS:
                    imports.append(ast.unparse(ast.Import([alias])))
                    imported.add(bound)
        elif isinstance(statement, ast.ImportFrom) and statement.level == 0:
            if (statement.module or "").split(".")[0] not in SAFE_IMPORTS:
                continue
            for alias in statement.names:
                bound = alias.asname or alias.name
                if bound in required:
                    imports.append(ast.unparse(ast.ImportFrom(statement.module, [alias], 0)))
                    imported.add(bound)
    required -= imported
    if required:
        raise Ineligible("module globals/helpers: " + ", ".join(sorted(required)))
    return ("\n".join(imports) + "\n" + PRELUDE + body
            + f'\n_audit_test()\nprint("{MARKER}", _audit_checks)\n')


def probes(corpus, modules, directory, catalog=None):
    records = []
    paths = ([corpus / record["file"] for record in (catalog if catalog is not None else inventory(corpus))
              if "parse_error" not in record]
             if modules == ["all"] else [corpus / "Lib/test" / f"test_{name}.py" for name in modules])
    for path in paths:
        if not path.exists():
            continue
        tree = read_tree(path)
        for owner in tree.body:
            if not isinstance(owner, ast.ClassDef):
                continue
            for method in owner.body:
                if not isinstance(method, ast.FunctionDef) or not method.name.startswith("test"):
                    continue
                module_id = path.relative_to(corpus).with_suffix("").as_posix().replace("/", ".")
                record = {"id": f"{module_id}.{owner.name}.{method.name}",
                          "file": path.relative_to(corpus).as_posix(), "line": method.lineno}
                try:
                    source = adapt(method, owner, tree)
                    probe_dir = directory / record["id"]
                    probe_dir.mkdir(parents=True, exist_ok=True)
                    script = probe_dir / "probe.py"
                    script.write_text(source, encoding="utf-8")
                    record.update(status="pending", script=str(script))
                except Ineligible as error:
                    record.update(status="adapter_blocked", reason=str(error))
                records.append(record)
    return records


def execute(command, cwd, env, timeout):
    start = time.monotonic()
    if sys.platform.startswith("linux") and shutil.which("prlimit"):
        # No preexec_fn: it is unsafe in the threaded worker pool. Bound each
        # process's address space and disable core dumps instead.
        command = ["prlimit", "--as=2147483648", "--core=0", "--", *command]
    # A process group also bounds the bytecode helper, which pyib launches.
    with subprocess.Popen(command, cwd=cwd, env=env, stdout=subprocess.PIPE,
                          stderr=subprocess.PIPE, start_new_session=True) as process:
        try:
            stdout, stderr = process.communicate(timeout=timeout)
            status = process.returncode
        except subprocess.TimeoutExpired:
            os.killpg(process.pid, signal.SIGKILL)
            stdout, stderr = process.communicate()
            status = "timeout"
    return {"returncode": status, "stdout": stdout.decode("utf-8", "replace")[-24000:],
            "stderr": stderr.decode("utf-8", "replace")[-24000:],
            "seconds": round(time.monotonic() - start, 3)}


def environment():
    env = {key: value for key, value in os.environ.items()
           if not key.startswith("PYIB_") and key not in ("PYTHONPATH", "PYTHONHOME", "PYTHONSTARTUP")}
    env.update(PYIB_STRICT="1", PYIB_FRONTEND="bytecode", PYIB_PYTHON=sys.executable,
               PYTHONHASHSEED="0", PYTHONDONTWRITEBYTECODE="1")
    return env


def reason(result):
    lines = result["stderr"].strip().splitlines()
    preferred = next((line for line in reversed(lines) if line.startswith("error:")), None)
    return (preferred or (lines[-1] if lines else str(result["returncode"])))[:700]


def native_status(reference, actual):
    if actual["returncode"] == "timeout":
        return "timeout"
    if isinstance(actual["returncode"], int) and actual["returncode"] < 0:
        return "crash"
    if "pyib: internal error:" in actual["stderr"]:
        return "internal_error"
    if any(line.startswith("error:") for line in actual["stderr"].splitlines()):
        return "compile_rejected"
    if actual["returncode"] != 0 and re.search(r"unsupported|not supported|not implemented", actual["stderr"], re.I):
        return "runtime_unsupported"
    if actual["returncode"] != 0 or actual["stdout"] != reference["stdout"]:
        return "behavior_mismatch"
    return "native_pass"


def run_probe(record, binary, env, timeout):
    script = Path(record["script"])
    reference = execute([sys.executable, "-S", str(script)], script.parent, env, timeout)
    record["reference"] = reference
    marker = re.search(rf"^{MARKER} ([1-9][0-9]*)$", reference["stdout"], re.M)
    if reference["returncode"] != 0 or not marker:
        record.update(status="reference_blocked", reason=reason(reference))
        return record
    actual = execute([str(binary), "--jit", str(script)], script.parent, env, timeout)
    record["native"] = actual
    status = native_status(reference, actual)
    record.update(status=status, assertions=int(marker[1]), reason=reason(actual) if status != "native_pass" else "")
    return record


def entrypoints(corpus):
    directory = corpus / "Lib/test"
    return sorted(list(directory.glob("test_*.py")) + list(directory.glob("test_*/__init__.py")))


def run_module(path, corpus, binary, env, timeout, directory):
    relative = path.relative_to(corpus).as_posix()
    folder = directory / relative.removesuffix(".py")
    folder.mkdir(parents=True, exist_ok=True)
    output = folder / "lowered"
    ir = output.with_suffix(".ll")
    ir.unlink(missing_ok=True)
    result = execute([str(binary), str(path), str(output)], folder,
                     {**env, "PYIB_CLANG": "/bin/false", "PYIB_NO_BITCODE": "1"}, timeout)
    status = "lowering_completed" if ir.exists() else (
        "timeout" if result["returncode"] == "timeout" else
        "crash" if isinstance(result["returncode"], int) and result["returncode"] < 0 else "compile_rejected")
    # Do not execute unmodified suites: resource-heavy/CPython-only cases and
    # zero-test runner exits cannot establish native compatibility.
    return {"file": relative, "status": status, "reason": reason(result), "native": result}


def pooled(items, worker, jobs, label):
    results = []
    with concurrent.futures.ThreadPoolExecutor(max_workers=jobs) as pool:
        futures = [pool.submit(worker, item) for item in items]
        for future in concurrent.futures.as_completed(futures):
            results.append(future.result())
            if len(results) % 50 == 0 or len(results) == len(items):
                print(f"{label}: {len(results)}/{len(items)} {dict(Counter(r['status'] for r in results))}", flush=True)
    return results


def write_json(path, value):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(value, indent=2, sort_keys=True) + "\n", encoding="utf-8")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--corpus", type=Path, default=ROOT / f"tests/.pyib_artifacts/Python-{VERSION}")
    parser.add_argument("--pyib", type=Path, default=ROOT / "target/release/pyib")
    parser.add_argument("--probe-modules", default="all",
                        help="all corpus files (default), or comma-separated test_ module suffixes")
    parser.add_argument("--skip-modules", action="store_true")
    parser.add_argument("--inventory-only", action="store_true")
    parser.add_argument("--jobs", type=int, default=4)
    parser.add_argument("--timeout", type=float, default=15)
    parser.add_argument("--summary", type=Path, default=ROOT / "tests/checks/cpython_compatibility_summary.json")
    parser.add_argument("--fail-on-gaps", action="store_true")
    args = parser.parse_args()
    if sys.version_info[:2] != (3, 12) or os.name != "posix":
        parser.error("Run with Python 3.12 on Linux/macOS/WSL, like the compiler.")
    if args.jobs < 1 or args.timeout <= 0:
        parser.error("jobs and timeout must be positive")
    corpus = fetch(args.corpus.resolve())
    ARTIFACTS.mkdir(parents=True, exist_ok=True)
    catalog = inventory(corpus)
    write_json(ARTIFACTS / "inventory.json", catalog)
    summary = {"upstream": {"version": VERSION, "url": URL, "sha256": SHA256},
               "python": sys.version, "inventory": {"python_test_files": len(catalog),
               "syntactic_test_definitions": sum(r.get("test_definitions", 0) for r in catalog),
               "parse_error_fixtures": sum("parse_error" in r for r in catalog)},
               "limitations": ["Inventory counts source definitions, not dynamically generated or inherited unittest cases.",
                               "Whole modules are checked for strict lowering only; lowering is not a test pass.",
                               "Probes adapt eligible complete method bodies, not fixtures or whole upstream suites.",
                               "CPython-only APIs, unavailable resources and adapter exclusions are not native passes."]}
    print(summary["inventory"], flush=True)
    if args.inventory_only:
        write_json(args.summary, summary)
        return 0
    binary = args.pyib.resolve()
    if not binary.is_file():
        parser.error("Build first: cargo build --release")
    env = environment()
    # Validate positive and negative controls before a missing toolchain or an
    # accidental interpreter launcher can turn thousands of cases into fake data.
    control = ARTIFACTS / "control.py"
    control.write_text('print("NATIVE_CONTROL")\n', encoding="utf-8")
    positive = execute([str(binary), "--jit", str(control)], ARTIFACTS, env, args.timeout)
    control.write_text('import unittest\nprint("MUST_NOT_RUN")\n', encoding="utf-8")
    negative = execute([str(binary), "--jit", str(control)], ARTIFACTS, env, args.timeout)
    if positive["returncode"] != 0 or positive["stdout"] != "NATIVE_CONTROL\n" or negative["returncode"] == 0:
        raise RuntimeError(f"Native audit controls failed: {positive!r}, {negative!r}")
    summary.update(pyib_sha256=hashlib.sha256(binary.read_bytes()).hexdigest(),
                   git_revision=subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=ROOT, text=True).strip(),
                   settings={"jobs": args.jobs, "timeout": args.timeout, "probe_modules": args.probe_modules,
                             "strict": True, "frontend": "bytecode", "mode": "jit",
                             "memory_limit_bytes": 2147483648 if sys.platform.startswith("linux") and shutil.which("prlimit") else None},
                   controls={"positive": positive, "negative": negative})
    module_results = []
    if not args.skip_modules:
        module_results = pooled(entrypoints(corpus), lambda p: run_module(p, corpus, binary, env, args.timeout,
                                ARTIFACTS / "modules"), args.jobs, "modules")
    write_json(ARTIFACTS / "modules.json", module_results)
    candidates = probes(corpus, args.probe_modules.split(","), ARTIFACTS / "probes", catalog)
    blocked = [r for r in candidates if r["status"] != "pending"]
    results = pooled([r for r in candidates if r["status"] == "pending"],
                     lambda r: run_probe(r, binary, env, args.timeout), args.jobs, "probes") + blocked
    results.sort(key=lambda r: r["id"])
    write_json(ARTIFACTS / "probes.json", results)
    groups = defaultdict(Counter)
    for record in results:
        groups[record["file"]][record["status"]] += 1
    summary.update(module_lowering=dict(Counter(r["status"] for r in module_results)),
                   probes=dict(Counter(r["status"] for r in results)), by_file=dict(groups),
                   passed=[{"id": r["id"], "line": r["line"], "assertions": r["assertions"]}
                           for r in results if r["status"] == "native_pass"],
                   mismatches=[{"id": r["id"], "line": r["line"], "status": r["status"], "reason": r["reason"]}
                               for r in results if r["status"] in ("behavior_mismatch", "internal_error", "crash", "timeout")],
                   blocked_imports=dict(Counter(match[1] for r in module_results
                                      if (match := re.search(r"cannot import '([^']+)'", r["reason"])))),
                   common_module_blockers=Counter(r["reason"] for r in module_results).most_common(15),
                   common_probe_blockers=Counter(r.get("reason", "") for r in results
                                                 if r["status"] == "compile_rejected").most_common(25))
    write_json(args.summary, summary)
    print(json.dumps({"modules": summary["module_lowering"], "probes": summary["probes"]}, indent=2))
    print(f"Summary: {args.summary}\nDetailed records: {ARTIFACTS}")
    gaps = any(r["status"] != "native_pass" for r in results) or any(r["status"] != "lowering_completed" for r in module_results)
    return int(args.fail_on_gaps and gaps)


if __name__ == "__main__":
    raise SystemExit(main())
