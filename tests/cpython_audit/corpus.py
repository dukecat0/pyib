"""Pinned CPython 3.12.3 corpus fetching, offline cache checks, discovery, and live reference runs."""
from __future__ import annotations

import ast
import hashlib
import json
import os
from pathlib import Path
import subprocess
import sys
import tarfile
import tokenize
import urllib.request

ROOT = Path(__file__).resolve().parents[2]
ARTIFACTS = ROOT / "tests/.pyib_artifacts/cpython"
DEFAULT_CORPUS = ROOT / "tests/.pyib_artifacts/Python-3.12.3"
VERSION = "3.12.3"
URL = f"https://www.python.org/ftp/python/{VERSION}/Python-{VERSION}.tar.xz"
SHA256 = "56bfef1fdfc1221ce6720e43a661e3eb41785dd914ce99698d8c7896af4bdaa1"
STAMP_FILE = ".pyib-corpus-sha256"


class CorpusMissingError(RuntimeError):
    pass


class UnsupportedOracleError(RuntimeError):
    pass


def require_cpython_312() -> None:
    """Refuse to run unless the host oracle interpreter is CPython 3.12.x on POSIX."""
    if os.name != "posix":
        raise UnsupportedOracleError(
            "CPython compatibility gate/audit requires Linux, macOS, or WSL (POSIX)."
        )
    if sys.implementation.name != "cpython" or sys.version_info[:2] != (3, 12):
        raise UnsupportedOracleError(
            f"CPython compatibility gate/audit requires CPython 3.12.x, "
            f"but running under {sys.implementation.name} "
            f"{sys.version_info[0]}.{sys.version_info[1]}.{sys.version_info[2]}."
        )


def fetch_corpus(destination: Path = DEFAULT_CORPUS) -> Path:
    """Download the pinned CPython 3.12.3 tarball, verify SHA-256, and safely extract it."""
    destination = destination.resolve()
    archive = destination.parent / f"cpython-{VERSION}.tar.xz"
    destination.parent.mkdir(parents=True, exist_ok=True)
    if not archive.exists():
        temporary = archive.with_suffix(".download")
        with urllib.request.urlopen(URL, timeout=60) as response, temporary.open("wb") as out:
            while block := response.read(1024 * 1024):
                out.write(block)
        temporary.replace(archive)
    actual_sha = hashlib.sha256(archive.read_bytes()).hexdigest()
    if actual_sha != SHA256:
        raise RuntimeError(f"Checksum mismatch for {archive}: expected {SHA256}, got {actual_sha}")
    stamp = destination / STAMP_FILE
    if not stamp.exists() or stamp.read_text(encoding="utf-8").strip() != SHA256:
        with tarfile.open(archive) as source:
            for entry in source:
                target = (destination.parent / entry.name).resolve()
                if not target.is_relative_to(destination):
                    raise RuntimeError(f"Unsafe archive path: {entry.name}")
                if not (entry.isfile() or entry.isdir()):
                    continue
                source.extract(entry, destination.parent, filter="data")
        stamp.write_text(SHA256 + "\n", encoding="utf-8")
    return destination


def require_cached_corpus(destination: Path = DEFAULT_CORPUS, require_pinned_sha: bool | None = None) -> tuple[Path, str]:
    """Strictly offline check for a cached corpus; fails with fetch guidance when absent."""
    destination = destination.resolve()
    if require_pinned_sha is None:
        require_pinned_sha = destination == DEFAULT_CORPUS.resolve()
    stamp = destination / STAMP_FILE
    if not destination.is_dir() or not stamp.is_file():
        raise CorpusMissingError(
            f"Cached CPython {VERSION} corpus not found at {destination}.\n"
            f"Run `make cpython-fetch` (or `python3.12 tests/checks/cpython_compat.py fetch`) first."
        )
    recorded = stamp.read_text(encoding="utf-8").strip()
    if not recorded:
        raise CorpusMissingError(
            f"Corrupt corpus stamp at {stamp}. Run `make cpython-fetch` to refresh the cache."
        )
    if require_pinned_sha and recorded != SHA256:
        raise CorpusMissingError(
            f"Corpus checksum mismatch at {stamp} (got {recorded}, expected {SHA256}).\n"
            f"Run `make cpython-fetch` to refresh the cached CPython {VERSION} corpus."
        )
    return destination, recorded


def read_tree(path: Path) -> ast.Module:
    with tokenize.open(path) as source:
        return ast.parse(source.read(), filename=str(path))


def is_test_file_path(relative: Path) -> bool:
    return (
        "test" in relative.parts
        or "tests" in relative.parts
        or any(part.startswith("test_") for part in relative.parts)
    )


def inventory(corpus: Path) -> list[dict]:
    """Inventory syntax across the entire corpus without importing upstream code."""
    records = []
    for path in sorted(corpus.rglob("*.py")):
        relative = path.relative_to(corpus)
        if not is_test_file_path(relative):
            continue
        record: dict = {"file": relative.as_posix()}
        try:
            tree = read_tree(path)
            record["test_definitions"] = sum(
                isinstance(node, (ast.FunctionDef, ast.AsyncFunctionDef))
                and node.name.startswith("test")
                for node in ast.walk(tree)
            )
            record["imports"] = sorted(
                {
                    name
                    for node in ast.walk(tree)
                    for name in (
                        [alias.name for alias in node.names]
                        if isinstance(node, ast.Import)
                        else [node.module or "."]
                        if isinstance(node, ast.ImportFrom)
                        else []
                    )
                }
            )
            record["async_definitions"] = sum(
                isinstance(n, ast.AsyncFunctionDef) for n in ast.walk(tree)
            )
        except (SyntaxError, UnicodeError) as error:
            record["parse_error"] = str(error)
        records.append(record)
    return records


def file_to_module_id(path: Path, corpus: Path) -> str:
    return path.relative_to(corpus).with_suffix("").as_posix().replace("/", ".")


def test_id_to_file(test_id: str, corpus: Path) -> Path | None:
    """Resolve a canonical test ID (<mod.path>.<Class>.<method>) back to its file in corpus."""
    parts = test_id.split(".")
    if len(parts) < 3:
        return None
    # Module path is everything before Class.method.
    mod_parts = parts[:-2]
    candidate = corpus.joinpath(*mod_parts).with_suffix(".py")
    if candidate.is_file():
        return candidate
    init_candidate = corpus.joinpath(*mod_parts, "__init__.py")
    if init_candidate.is_file():
        return init_candidate
    return None


def _base_name(node: ast.expr) -> str:
    if isinstance(node, ast.Name):
        return node.id
    if isinstance(node, ast.Attribute):
        return f"{_base_name(node.value)}.{node.attr}"
    return ""


def discover_file_tests(path: Path, corpus: Path) -> dict:
    """Statically discover TestCase subclasses, test methods, and module hooks."""
    tree = read_tree(path)
    module_id = file_to_module_id(path, corpus)
    classes: dict[str, ast.ClassDef] = {
        node.name: node for node in tree.body if isinstance(node, ast.ClassDef)
    }

    testcase_cache: dict[str, bool] = {}

    def is_testcase(name: str, visiting: set[str]) -> bool:
        if name in testcase_cache:
            return testcase_cache[name]
        if name in visiting or name not in classes:
            return False
        visiting.add(name)
        cls_node = classes[name]
        result = False
        for base in cls_node.bases:
            bname = _base_name(base)
            if bname in ("unittest.TestCase", "TestCase", "unittest.IsolatedAsyncioTestCase"):
                result = True
                break
            if bname in classes and is_testcase(bname, visiting):
                result = True
                break
        visiting.remove(name)
        testcase_cache[name] = result
        return result

    def collect_methods(name: str, visiting: set[str]) -> list[tuple[str, int]]:
        if name in visiting or name not in classes:
            return []
        visiting.add(name)
        cls_node = classes[name]
        seen: dict[str, int] = {}
        order: list[str] = []
        # Inherited methods from local base classes first.
        for base in cls_node.bases:
            bname = _base_name(base)
            if bname in classes:
                for mname, lineno in collect_methods(bname, visiting):
                    if mname not in seen:
                        order.append(mname)
                    seen[mname] = lineno
        for item in cls_node.body:
            if isinstance(item, ast.FunctionDef) and item.name.startswith("test"):
                if item.name not in seen:
                    order.append(item.name)
                seen[item.name] = item.lineno
        visiting.remove(name)
        return [(mname, seen[mname]) for mname in order]

    has_setup_module = any(
        isinstance(n, ast.FunctionDef) and n.name == "setUpModule" for n in tree.body
    )
    has_teardown_module = any(
        isinstance(n, ast.FunctionDef) and n.name == "tearDownModule" for n in tree.body
    )

    entries = []
    for node in tree.body:
        if not isinstance(node, ast.ClassDef):
            continue
        if not is_testcase(node.name, set()):
            continue
        for method_name, lineno in collect_methods(node.name, set()):
            entries.append(
                {
                    "id": f"{module_id}.{node.name}.{method_name}",
                    "file": path.relative_to(corpus).as_posix(),
                    "class": node.name,
                    "method": method_name,
                    "line": lineno,
                }
            )
    return {
        "module_id": module_id,
        "file": path.relative_to(corpus).as_posix(),
        "has_setup_module": has_setup_module,
        "has_teardown_module": has_teardown_module,
        "entries": entries,
    }


_REF_RUNNER_CODE = r"""
import contextlib
import importlib.util
import io
import json
import os
import sys
import unittest

corpus_dir, file_path, module_id, result_path = sys.argv[1:5]
selected_ids = sys.argv[5:]

# Put corpus Lib and the file's directory on sys.path so relative/local imports resolve,
# while keeping CPython's own stdlib intact.
lib_dir = os.path.join(corpus_dir, "Lib")
file_dir = os.path.dirname(file_path)
for p in (file_dir, lib_dir):
    if os.path.isdir(p) and p not in sys.path:
        sys.path.insert(0, p)

# Disable all optional regrtest resources unconditionally.
try:
    import test.support as _support
    _support.use_resources = []
except Exception:
    pass

spec = importlib.util.spec_from_file_location("_pyib_ref_mod", file_path)
mod = importlib.util.module_from_spec(spec)
try:
    spec.loader.exec_module(mod)
except unittest.SkipTest as exc:
    records = {
        tid: {"id": tid, "outcome": "skip", "detail": str(exc), "stdout": "", "stderr": ""}
        for tid in selected_ids
    }
    with open(result_path, "w", encoding="utf-8") as fh:
        json.dump({"status": "ok", "records": records}, fh)
    raise SystemExit(0)
except Exception as exc:
    with open(result_path, "w", encoding="utf-8") as fh:
        json.dump({"status": "import_error", "error": f"{type(exc).__name__}: {exc}", "records": {}}, fh)
    raise SystemExit(0)

loader = unittest.defaultTestLoader
discovered = {}
suite = loader.loadTestsFromModule(mod)

def walk(s):
    for item in s:
        if isinstance(item, unittest.TestSuite):
            walk(item)
        else:
            cls_name = item.__class__.__name__
            mname = getattr(item, "_testMethodName", "")
            tid = f"{module_id}.{cls_name}.{mname}"
            discovered[tid] = item

walk(suite)

target_ids = selected_ids if selected_ids else sorted(discovered.keys())
records = {}

class SingleResult(unittest.TestResult):
    def __init__(self):
        super().__init__()
        self.outcome = "pass"
        self.detail = ""

    def addFailure(self, test, err):
        self.outcome = "fail"
        self.detail = str(err[1])

    def addError(self, test, err):
        self.outcome = "error"
        self.detail = f"{err[0].__name__}: {err[1]}"

    def addSkip(self, test, reason):
        self.outcome = "skip"
        self.detail = str(reason)

    def addExpectedFailure(self, test, err):
        self.outcome = "expected_failure"
        self.detail = ""

    def addUnexpectedSuccess(self, test):
        self.outcome = "unexpected_success"
        self.detail = ""

for tid in target_ids:
    test_case = discovered.get(tid)
    if test_case is None:
        # Handle classes skipped at class level or missing dynamically.
        parts = tid.split(".")
        cls_obj = getattr(mod, parts[-2], None) if len(parts) >= 2 else None
        if cls_obj is not None and getattr(cls_obj, "__unittest_skip__", False):
            records[tid] = {
                "id": tid,
                "outcome": "skip",
                "detail": str(getattr(cls_obj, "__unittest_skip_why__", "")),
                "stdout": "",
                "stderr": "",
            }
        else:
            records[tid] = {
                "id": tid,
                "outcome": "missing",
                "detail": "test not discovered by CPython unittest",
                "stdout": "",
                "stderr": "",
            }
        continue
    out_buf = io.StringIO()
    err_buf = io.StringIO()
    res = SingleResult()
    one_suite = unittest.TestSuite([test_case])
    with contextlib.redirect_stdout(out_buf), contextlib.redirect_stderr(err_buf):
        one_suite.run(res)
    records[tid] = {
        "id": tid,
        "outcome": res.outcome,
        "detail": res.detail,
        "stdout": out_buf.getvalue(),
        "stderr": err_buf.getvalue(),
    }

with open(result_path, "w", encoding="utf-8") as fh:
    json.dump({"status": "ok", "records": records}, fh)
"""


def _ref_cache_file(cache_root: Path, corpus_sha: str, rel_file: str) -> Path:
    ver_key = hashlib.sha256(f"{corpus_sha}:{sys.version}".encode("utf-8")).hexdigest()[:16]
    file_key = hashlib.sha256(rel_file.encode("utf-8")).hexdigest()[:16]
    return cache_root / "ref_cache" / ver_key / f"{file_key}.json"


def run_reference_file(
    path: Path,
    corpus: Path,
    corpus_sha: str,
    test_ids: list[str],
    cache_root: Path = ARTIFACTS,
    timeout: float = 30.0,
) -> dict[str, dict]:
    """Run (or load cached) live CPython 3.12 reference outcomes and captured stdout/stderr."""
    rel = path.relative_to(corpus).as_posix()
    cache_path = _ref_cache_file(cache_root, corpus_sha, rel)
    cached: dict[str, dict] = {}
    if cache_path.is_file():
        try:
            blob = json.loads(cache_path.read_text(encoding="utf-8"))
            if (
                blob.get("corpus_sha") == corpus_sha
                and blob.get("python_version") == sys.version
                and blob.get("file") == rel
            ):
                cached = blob.get("records", {})
        except Exception:
            cached = {}

    missing = [tid for tid in test_ids if tid not in cached]
    if not missing and test_ids:
        return {tid: cached[tid] for tid in test_ids}

    cache_path.parent.mkdir(parents=True, exist_ok=True)
    tmp_out = cache_path.with_suffix(".tmp.json")
    module_id = file_to_module_id(path, corpus)
    env = {
        k: v
        for k, v in os.environ.items()
        if not k.startswith("PYIB_") and k not in ("PYTHONPATH", "PYTHONHOME", "PYTHONSTARTUP")
    }
    env.update(PYTHONHASHSEED="0", PYTHONDONTWRITEBYTECODE="1")
    cmd = [
        sys.executable,
        "-c",
        _REF_RUNNER_CODE,
        str(corpus),
        str(path),
        module_id,
        str(tmp_out),
        *(missing if test_ids else []),
    ]
    try:
        proc = subprocess.run(cmd, env=env, capture_output=True, text=True, timeout=timeout)
    except subprocess.TimeoutExpired:
        for tid in missing:
            cached[tid] = {
                "id": tid,
                "outcome": "timeout",
                "detail": "reference timed out",
                "stdout": "",
                "stderr": "",
            }
        return {tid: cached[tid] for tid in test_ids} if test_ids else cached

    if tmp_out.is_file():
        payload = json.loads(tmp_out.read_text(encoding="utf-8"))
        tmp_out.unlink(missing_ok=True)
        if payload.get("status") == "ok":
            cached.update(payload.get("records", {}))
        else:
            err = payload.get("error", f"exit {proc.returncode}")
            for tid in missing:
                cached[tid] = {
                    "id": tid,
                    "outcome": "import_error",
                    "detail": err,
                    "stdout": "",
                    "stderr": "",
                }
    else:
        err = (proc.stderr or proc.stdout or f"exit {proc.returncode}").strip()[:400]
        for tid in missing:
            cached[tid] = {
                "id": tid,
                "outcome": "import_error",
                "detail": err,
                "stdout": "",
                "stderr": "",
            }

    cache_path.write_text(
        json.dumps(
            {
                "corpus_sha": corpus_sha,
                "python_version": sys.version,
                "file": rel,
                "records": cached,
            },
            indent=2,
            sort_keys=True,
        )
        + "\n",
        encoding="utf-8",
    )
    if test_ids:
        return {tid: cached[tid] for tid in test_ids}
    return cached
