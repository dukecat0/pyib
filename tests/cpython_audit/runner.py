"""Whole-module and probe native execution across all 4 pyib configurations."""
from __future__ import annotations

import hashlib
import json
import os
from pathlib import Path
import re
import secrets
import shutil
import signal
import subprocess
import sys
import time

from .corpus import ARTIFACTS, ROOT, discover_file_tests, read_tree, run_reference_file
from .normalize import normalize_output

SCAFFOLD_DIR = Path(__file__).resolve().parent / "scaffold"

CONFIGS: tuple[tuple[str, str, str], ...] = (
    ("bytecode_aot", "bytecode", "aot"),
    ("bytecode_jit", "bytecode", "jit"),
    ("source_aot", "source-only", "aot"),
    ("source_jit", "source-only", "jit"),
)

FRONTEND_CONFIGS: dict[str, tuple[str, str]] = {
    "bytecode": ("bytecode_aot", "bytecode_jit"),
    "source": ("source_aot", "source_jit"),
}

_SCAFFOLD_HASH_CACHE: str | None = None


def scaffold_digest(scaffold_dir: Path = SCAFFOLD_DIR) -> str:
    global _SCAFFOLD_HASH_CACHE
    if scaffold_dir == SCAFFOLD_DIR and _SCAFFOLD_HASH_CACHE is not None:
        return _SCAFFOLD_HASH_CACHE
    h = hashlib.sha256()
    if scaffold_dir.is_dir():
        for p in sorted(scaffold_dir.rglob("*.py")):
            h.update(p.relative_to(scaffold_dir).as_posix().encode("utf-8"))
            h.update(b"\0")
            h.update(p.read_bytes())
            h.update(b"\0")
    digest = h.hexdigest()[:16]
    if scaffold_dir == SCAFFOLD_DIR:
        _SCAFFOLD_HASH_CACHE = digest
    return digest


def file_sha256(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


def execute_bounded(
    command: list[str],
    cwd: Path,
    env: dict[str, str],
    timeout: float,
) -> dict:
    start = time.monotonic()
    cmd = list(command)
    if sys.platform.startswith("linux") and shutil.which("prlimit"):
        cmd = ["prlimit", "--as=2147483648", "--core=0", "--", *cmd]
    with subprocess.Popen(
        cmd,
        cwd=cwd,
        env=env,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        start_new_session=True,
    ) as process:
        try:
            stdout, stderr = process.communicate(timeout=timeout)
            status: int | str = process.returncode
        except subprocess.TimeoutExpired:
            os.killpg(process.pid, signal.SIGKILL)
            stdout, stderr = process.communicate()
            status = "timeout"
    return {
        "returncode": status,
        "stdout": stdout.decode("utf-8", "replace")[-64000:],
        "stderr": stderr.decode("utf-8", "replace")[-64000:],
        "seconds": round(time.monotonic() - start, 3),
    }


def base_pyib_env(
    frontend: str,
    strict: bool,
    package_paths: list[Path] | None = None,
    stdlib_path: Path | None = None,
) -> dict[str, str]:
    env = {
        k: v
        for k, v in os.environ.items()
        if not k.startswith("PYIB_") and k not in ("PYTHONPATH", "PYTHONHOME", "PYTHONSTARTUP")
    }
    env.update(
        PYIB_FRONTEND=frontend,
        PYIB_PYTHON=sys.executable,
        PYTHONHASHSEED="0",
        PYTHONDONTWRITEBYTECODE="1",
    )
    if strict:
        env["PYIB_STRICT"] = "1"
    if package_paths:
        env["PYIB_PACKAGE_PATH"] = os.pathsep.join(str(p) for p in package_paths if p.exists())
    if stdlib_path is not None and stdlib_path.exists():
        env["PYIB_STDLIB_PATH"] = str(stdlib_path)
    return env


def first_error_reason(result: dict) -> str:
    lines = result.get("stderr", "").strip().splitlines()
    preferred = next((line for line in reversed(lines) if line.startswith("error:")), None)
    if preferred:
        return preferred[:700]
    unsupported = next(
        (line for line in reversed(lines) if "is not supported" in line or "pyib:" in line),
        None,
    )
    if unsupported:
        return unsupported[:700]
    return (lines[-1] if lines else str(result.get("returncode")))[:700]


def classify_failure_from_process(result: dict) -> tuple[str, str]:
    rc = result.get("returncode")
    stderr = result.get("stderr", "")
    if rc == "timeout":
        return "timeout", "timed out"
    if isinstance(rc, int) and rc < 0:
        return "crash", f"killed by signal {-rc}"
    if "pyib: internal error:" in stderr:
        return "internal_error", first_error_reason(result)
    if any(line.startswith("error:") for line in stderr.splitlines()):
        return "compile_rejected", first_error_reason(result)
    if rc != 0 and re.search(r"is not supported|unsupported|not supported|not implemented", stderr, re.I):
        return "runtime_unsupported", first_error_reason(result)
    return "error", first_error_reason(result)


def split_marked_stream(stream: str, nonce: str) -> tuple[dict[str, str], str | None]:
    """Extract per-test captured stream slices between START/END nonce markers.

    Returns (captured_by_id, last_started_without_end).
    """
    start_pat = re.compile(rf"\n?__PYIB_AUDIT_START_{re.escape(nonce)} ([^\n]+?)__\n")
    end_pat = re.compile(rf"\n__PYIB_AUDIT_END_{re.escape(nonce)} ([^\n]+?)__\n")
    captured: dict[str, str] = {}
    pos = 0
    unfinished: str | None = None
    while True:
        sm = start_pat.search(stream, pos)
        if not sm:
            break
        tid = sm.group(1)
        body_start = sm.end()
        em = end_pat.search(stream, body_start)
        if not em or em.group(1) != tid:
            captured[tid] = stream[body_start:]
            unfinished = tid
            break
        captured[tid] = stream[body_start:em.start()]
        pos = em.end()
    return captured, unfinished


def generate_driver_source(path: Path, corpus: Path, meta: dict) -> str:
    """Generate a whole-module driver importing the unmodified upstream test module."""
    mod_name = path.stem
    lines = [
        "import unittest",
        f"import {mod_name} as _mod",
        "",
        "def _noop():",
        "    pass",
        "",
    ]
    cls_hooks: dict[str, tuple[str, str]] = {}
    cls_idx = 0
    entry_lines = []
    for idx, entry in enumerate(meta["entries"]):
        cls = entry["class"]
        mname = entry["method"]
        tid = entry["id"]
        if cls not in cls_hooks:
            sc = f"_sc_{cls_idx}"
            tc = f"_tc_{cls_idx}"
            lines.append(f"def {sc}():")
            lines.append(f"    _mod.{cls}.setUpClass()")
            lines.append(f"def {tc}():")
            lines.append(f"    _mod.{cls}.tearDownClass()")
            cls_hooks[cls] = (sc, tc)
            cls_idx += 1
        sc, tc = cls_hooks[cls]
        lines.append(f"def _f_{idx}():")
        lines.append(f"    return _mod.{cls}({mname!r})")
        lines.append(f"def _t_{idx}(case):")
        lines.append(f"    case.{mname}()")
        entry_lines.append(f"    ({tid!r}, {cls!r}, {sc}, {tc}, _f_{idx}, _t_{idx}),")

    set_up_mod = "_noop"
    tear_down_mod = "_noop"
    if meta.get("has_setup_module"):
        lines.append("def _mod_setup():")
        lines.append("    _mod.setUpModule()")
        set_up_mod = "_mod_setup"
    if meta.get("has_teardown_module"):
        lines.append("def _mod_teardown():")
        lines.append("    _mod.tearDownModule()")
        tear_down_mod = "_mod_teardown"

    lines.append("")
    lines.append("unittest._run_driver([")
    lines.extend(entry_lines)
    lines.append(f"], {set_up_mod}, {tear_down_mod})")
    return "\n".join(lines) + "\n"


def _package_paths_for_file(path: Path, corpus: Path, scaffold_dir: Path) -> list[Path]:
    paths = [scaffold_dir, path.parent]
    lib_dir = corpus / "Lib"
    if lib_dir.is_dir():
        paths.append(lib_dir)
    return paths


def _compile_whole_module_aot(
    driver_path: Path,
    driver_source: str,
    upstream_path: Path,
    pyib_bin: Path,
    pyib_sha: str,
    frontend: str,
    pkg_paths: list[Path],
    cache_root: Path,
    scaffold_dir: Path,
    timeout: float,
) -> tuple[Path | None, dict | None]:
    """Compile (or reuse cached) non-strict whole-module AOT executable."""
    key_hash = hashlib.sha256()
    key_hash.update(pyib_sha.encode("utf-8"))
    key_hash.update(frontend.encode("utf-8"))
    key_hash.update(driver_source.encode("utf-8"))
    key_hash.update(upstream_path.read_bytes())
    key_hash.update(scaffold_digest(scaffold_dir).encode("utf-8"))
    cache_key = key_hash.hexdigest()[:24]

    bin_dir = cache_root / "bins"
    bin_dir.mkdir(parents=True, exist_ok=True)
    binary = bin_dir / f"{upstream_path.stem}_{frontend}_{cache_key}"
    if binary.is_file() and os.access(binary, os.X_OK):
        return binary, None

    env = base_pyib_env(frontend, strict=False, package_paths=pkg_paths)
    tmp_bin = bin_dir / f".tmp_{upstream_path.stem}_{frontend}_{cache_key}_{os.getpid()}"
    res = execute_bounded([str(pyib_bin), str(driver_path), str(tmp_bin)], bin_dir, env, timeout)
    if res["returncode"] == 0 and tmp_bin.is_file():
        tmp_bin.replace(binary)
        return binary, None
    tmp_bin.unlink(missing_ok=True)
    tmp_bin.with_suffix(".ll").unlink(missing_ok=True)
    return None, res


def _run_batch_with_trap_isolation(
    exec_prefix: list[str],
    cwd: Path,
    base_env: dict[str, str],
    test_ids: list[str],
    work_dir: Path,
    timeout: float,
) -> tuple[dict[str, dict], dict | None]:
    """Run test_ids against an already-compiled binary (or JIT), resuming after any trap.

    Returns (results_by_id, compile_failure_if_entire_compile_failed).
    """
    remaining = list(test_ids)
    results: dict[str, dict] = {}
    attempt = 0

    while remaining:
        attempt += 1
        nonce = secrets.token_hex(6)
        res_file = work_dir / f"res_{os.getpid()}_{attempt}_{nonce}.jsonl"
        res_file.unlink(missing_ok=True)
        run_env = dict(
            base_env,
            PYIB_AUDIT_NONCE=nonce,
            PYIB_AUDIT_RESULT_FILE=str(res_file),
        )
        proc = execute_bounded([*exec_prefix, *remaining], cwd, run_env, timeout)

        # Parse any completed JSONL records from this invocation.
        completed_ids: list[str] = []
        raw_records: dict[str, dict] = {}
        if res_file.is_file():
            for line in res_file.read_text(encoding="utf-8", errors="replace").splitlines():
                line = line.strip()
                if not line:
                    continue
                try:
                    rec = json.loads(line)
                    tid = rec["id"]
                    raw_records[tid] = rec
                    completed_ids.append(tid)
                except Exception:
                    continue
            res_file.unlink(missing_ok=True)

        out_by_id, unfinished_out = split_marked_stream(proc["stdout"], nonce)
        err_by_id, unfinished_err = split_marked_stream(proc["stderr"], nonce)

        # If nothing ran at all and stderr has a compile error (`error:`), the module itself failed to compile.
        if not completed_ids and unfinished_out is None and unfinished_err is None:
            status, detail = classify_failure_from_process(proc)
            if status == "compile_rejected":
                return {}, proc

        for tid in completed_ids:
            rec = raw_records[tid]
            results[tid] = {
                "id": tid,
                "outcome": rec.get("outcome", "error"),
                "detail": rec.get("detail", ""),
                "stdout": out_by_id.get(tid, ""),
                "stderr": err_by_id.get(tid, ""),
                "source": "whole_module",
            }

        remaining = [tid for tid in remaining if tid not in results]
        if not remaining:
            break

        # A test trapped, timed out, or crashed before writing its JSONL record.
        culprit = unfinished_out or unfinished_err or remaining[0]
        if culprit not in remaining:
            culprit = remaining[0]
        status, detail = classify_failure_from_process(proc)
        results[culprit] = {
            "id": culprit,
            "outcome": status,
            "detail": detail,
            "stdout": out_by_id.get(culprit, ""),
            "stderr": err_by_id.get(culprit, proc["stderr"]),
            "source": "whole_module",
        }
        remaining = [tid for tid in remaining if tid != culprit]

    return results, None


def run_whole_module_config(
    path: Path,
    corpus: Path,
    test_ids: list[str],
    pyib_bin: Path,
    pyib_sha: str,
    frontend: str,
    mode: str,
    cache_root: Path = ARTIFACTS,
    scaffold_dir: Path = SCAFFOLD_DIR,
    timeout: float = 45.0,
) -> tuple[bool, dict[str, dict], str]:
    """Run whole-module native tests for one (frontend, mode) configuration.

    Returns (compiled_ok, native_results_by_id, compile_error_reason).
    """
    meta = discover_file_tests(path, corpus)
    available_ids = {e["id"] for e in meta["entries"]}
    selected = [tid for tid in test_ids if tid in available_ids] if test_ids else [e["id"] for e in meta["entries"]]
    if not selected:
        return False, {}, "no TestCase methods discovered"

    driver_source = generate_driver_source(path, corpus, meta)
    drivers_dir = cache_root / "drivers"
    drivers_dir.mkdir(parents=True, exist_ok=True)
    driver_key = hashlib.sha256(
        (path.relative_to(corpus).as_posix() + "\0" + driver_source).encode("utf-8")
    ).hexdigest()[:16]
    driver_path = drivers_dir / f"drv_{path.stem}_{driver_key}.py"
    if not driver_path.is_file() or driver_path.read_text(encoding="utf-8") != driver_source:
        driver_path.write_text(driver_source, encoding="utf-8")

    pkg_paths = _package_paths_for_file(path, corpus, scaffold_dir)
    work_dir = cache_root / "work"
    work_dir.mkdir(parents=True, exist_ok=True)

    if mode == "aot":
        binary, err_proc = _compile_whole_module_aot(
            driver_path=driver_path,
            driver_source=driver_source,
            upstream_path=path,
            pyib_bin=pyib_bin,
            pyib_sha=pyib_sha,
            frontend=frontend,
            pkg_paths=pkg_paths,
            cache_root=cache_root,
            scaffold_dir=scaffold_dir,
            timeout=timeout,
        )
        if binary is None:
            reason = first_error_reason(err_proc or {})
            return False, {}, reason
        run_env = base_pyib_env(frontend, strict=False, package_paths=pkg_paths)
        results, compile_err = _run_batch_with_trap_isolation(
            [str(binary)], work_dir, run_env, selected, work_dir, timeout
        )
        if compile_err is not None:
            return False, {}, first_error_reason(compile_err)
        return True, results, ""

    # JIT mode: non-strict whole-module compilation + execution.
    jit_env = base_pyib_env(frontend, strict=False, package_paths=pkg_paths)
    results, compile_err = _run_batch_with_trap_isolation(
        [str(pyib_bin), "--jit", str(driver_path)],
        work_dir,
        jit_env,
        selected,
        work_dir,
        timeout,
    )
    if compile_err is not None:
        return False, {}, first_error_reason(compile_err)
    return True, results, ""


def run_probe_for_id(
    path: Path,
    corpus: Path,
    test_id: str,
    pyib_bin: Path,
    pyib_sha: str,
    frontend: str,
    mode: str,
    cache_root: Path = ARTIFACTS,
    timeout: float = 20.0,
) -> dict:
    """Fallback strict-mode single-method probe for files that cannot run whole-module."""
    # Reuse the verified AST adapter from cpython_compat.
    checks_dir = ROOT / "tests/checks"
    if str(checks_dir) not in sys.path:
        sys.path.insert(0, str(checks_dir))
    import cpython_compat as compat  # noqa: PLC0415

    parts = test_id.split(".")
    if len(parts) < 3:
        return {"id": test_id, "outcome": "adapter_blocked", "detail": "invalid test id", "stdout": "", "stderr": "", "source": "probe"}
    cls_name, method_name = parts[-2], parts[-1]
    try:
        tree = read_tree(path)
    except Exception as exc:
        return {"id": test_id, "outcome": "adapter_blocked", "detail": str(exc), "stdout": "", "stderr": "", "source": "probe"}

    owner = next((n for n in tree.body if isinstance(n, __import__("ast").ClassDef) and n.name == cls_name), None)
    if owner is None:
        return {"id": test_id, "outcome": "adapter_blocked", "detail": "class not found", "stdout": "", "stderr": "", "source": "probe"}
    method = next((n for n in owner.body if isinstance(n, __import__("ast").FunctionDef) and n.name == method_name), None)
    if method is None:
        return {"id": test_id, "outcome": "adapter_blocked", "detail": "method not found", "stdout": "", "stderr": "", "source": "probe"}

    try:
        source = compat.adapt(method, owner, tree)
    except compat.Ineligible as exc:
        return {"id": test_id, "outcome": "adapter_blocked", "detail": str(exc), "stdout": "", "stderr": "", "source": "probe"}

    probe_dir = cache_root / "probes_4cfg" / hashlib.sha256(test_id.encode("utf-8")).hexdigest()[:16]
    probe_dir.mkdir(parents=True, exist_ok=True)
    script = probe_dir / "probe.py"
    script.write_text(source, encoding="utf-8")

    # Run strict probe under CPython 3.12 first to confirm the probe itself passes cleanly.
    env = base_pyib_env(frontend, strict=True)
    ref = execute_bounded([sys.executable, "-S", str(script)], probe_dir, env, timeout)
    marker_re = re.compile(rf"^{compat.MARKER} ([1-9][0-9]*)$", re.M)
    if ref["returncode"] != 0 or not marker_re.search(ref["stdout"]):
        return {
            "id": test_id,
            "outcome": "reference_blocked",
            "detail": first_error_reason(ref),
            "stdout": ref["stdout"],
            "stderr": ref["stderr"],
            "source": "probe",
        }

    if mode == "aot":
        bin_path = probe_dir / f"probe_{frontend}_{pyib_sha[:10]}"
        if not (bin_path.is_file() and os.access(bin_path, os.X_OK)):
            built = execute_bounded([str(pyib_bin), str(script), str(bin_path)], probe_dir, env, timeout)
            if built["returncode"] != 0 or not bin_path.is_file():
                status, detail = classify_failure_from_process(built)
                return {"id": test_id, "outcome": status, "detail": detail, "stdout": "", "stderr": built["stderr"], "source": "probe"}
        actual = execute_bounded([str(bin_path)], probe_dir, env, timeout)
    else:
        actual = execute_bounded([str(pyib_bin), "--jit", str(script)], probe_dir, env, timeout)

    status = compat.native_status(ref, actual)
    # Strip the probe marker line from captured stdout so probe output matches real test stdout.
    clean_out = marker_re.sub("", actual["stdout"]).strip("\n")
    clean_ref = marker_re.sub("", ref["stdout"]).strip("\n")
    if status == "native_pass":
        # Re-verify stdout & stderr with global normalizer.
        if normalize_output(clean_out) == normalize_output(clean_ref) and normalize_output(actual["stderr"]) == normalize_output(ref["stderr"]):
            return {"id": test_id, "outcome": "pass", "detail": "", "stdout": clean_out, "stderr": actual["stderr"], "source": "probe", "probe_ref_stdout": clean_ref, "probe_ref_stderr": ref["stderr"]}
        return {"id": test_id, "outcome": "behavior_mismatch", "detail": "normalized output mismatch", "stdout": clean_out, "stderr": actual["stderr"], "source": "probe"}
    return {"id": test_id, "outcome": status, "detail": first_error_reason(actual), "stdout": clean_out, "stderr": actual["stderr"], "source": "probe"}


def classify_outcome(
    ref_record: dict,
    native_record: dict,
    extra_paths: tuple[str, ...] = (),
) -> tuple[str, str]:
    """Classify one test ID's result for a single configuration against the CPython 3.12 oracle."""
    ref_outcome = ref_record.get("outcome", "missing")
    nat_outcome = native_record.get("outcome", "error")

    # 1. Platform skip in reference run -> ignored by gate, excluded from native pass counts.
    if ref_outcome == "skip":
        return "platform_skip", ref_record.get("detail", "")

    if ref_outcome not in ("pass", "expected_failure"):
        return "reference_blocked", f"reference outcome: {ref_outcome} ({ref_record.get('detail', '')})"

    # 2. Upstream CPython-only / impl_detail self-skip -> out-of-scope (separate from passes & gaps).
    if nat_outcome == "out_of_scope":
        return "out_of_scope", native_record.get("detail", "")

    # 3. Non-implementation skip under pyib when reference passed -> gap!
    if nat_outcome == "skip":
        return "gap_unexpected_skip", native_record.get("detail", "")

    # 4. Direct compile/trap/crash/timeout/internal errors.
    if nat_outcome in (
        "compile_rejected",
        "runtime_unsupported",
        "crash",
        "timeout",
        "internal_error",
        "adapter_blocked",
        "reference_blocked",
    ):
        return nat_outcome, native_record.get("detail", "")

    # 5. Outcome must match reference (`pass` == `pass`, `expected_failure` == `expected_failure`).
    if nat_outcome != ref_outcome:
        return "behavior_mismatch", f"expected {ref_outcome}, got {nat_outcome}: {native_record.get('detail', '')}"

    # 6. Globally normalized stdout and stderr must both match.
    ref_out = native_record.get("probe_ref_stdout", ref_record.get("stdout", ""))
    ref_err = native_record.get("probe_ref_stderr", ref_record.get("stderr", ""))
    nat_out = native_record.get("stdout", "")
    nat_err = native_record.get("stderr", "")

    norm_ref_out = normalize_output(ref_out, extra_paths)
    norm_nat_out = normalize_output(nat_out, extra_paths)
    if norm_nat_out != norm_ref_out:
        return "behavior_mismatch", f"stdout mismatch: ref={norm_ref_out!r} native={norm_nat_out!r}"

    norm_ref_err = normalize_output(ref_err, extra_paths)
    norm_nat_err = normalize_output(nat_err, extra_paths)
    if norm_nat_err != norm_ref_err:
        return "behavior_mismatch", f"stderr mismatch: ref={norm_ref_err!r} native={norm_nat_err!r}"

    return "native_pass", ""


def evaluate_file_all_configs(
    path: Path,
    corpus: Path,
    corpus_sha: str,
    test_ids: list[str],
    pyib_bin: Path,
    pyib_sha: str,
    cache_root: Path = ARTIFACTS,
    scaffold_dir: Path = SCAFFOLD_DIR,
    timeout: float = 45.0,
    allow_probes: bool = True,
) -> dict:
    """Evaluate all requested test IDs in `path` across all 4 configurations.

    Whole-module results completely supersede probe results for any file that
    compiles whole-module in a given frontend.
    """
    meta = discover_file_tests(path, corpus)
    target_ids = list(test_ids) if test_ids else [e["id"] for e in meta["entries"]]
    if not target_ids:
        return {"file": path.relative_to(corpus).as_posix(), "tests": {}, "whole_module": {}}

    ref_records = run_reference_file(path, corpus, corpus_sha, target_ids, cache_root=cache_root, timeout=timeout)
    extra_paths = (str(corpus), str(ROOT), str(cache_root), str(path.parent))

    whole_module_status: dict[str, dict] = {}
    per_test: dict[str, dict] = {
        tid: {
            "id": tid,
            "file": path.relative_to(corpus).as_posix(),
            "reference_outcome": ref_records.get(tid, {}).get("outcome", "missing"),
            "configs": {},
        }
        for tid in target_ids
    }

    for frontend_key, cfg_names in FRONTEND_CONFIGS.items():
        pyib_fe = "bytecode" if frontend_key == "bytecode" else "source-only"
        fe_whole_ok = {}
        fe_results: dict[str, dict[str, dict]] = {}
        for cfg_name in cfg_names:
            mode = "aot" if cfg_name.endswith("_aot") else "jit"
            compiled_ok, nat_map, err = run_whole_module_config(
                path=path,
                corpus=corpus,
                test_ids=target_ids,
                pyib_bin=pyib_bin,
                pyib_sha=pyib_sha,
                frontend=pyib_fe,
                mode=mode,
                cache_root=cache_root,
                scaffold_dir=scaffold_dir,
                timeout=timeout,
            )
            fe_whole_ok[cfg_name] = compiled_ok
            fe_results[cfg_name] = nat_map
            whole_module_status[cfg_name] = {
                "compiled": compiled_ok,
                "reason": err,
                "count": len(nat_map),
            }

        # Precedence rule: if whole-module compiled for this frontend (either AOT or JIT),
        # whole-module results supersede probes for all test IDs in this file for this frontend.
        whole_supersedes = any(fe_whole_ok.values())
        for cfg_name in cfg_names:
            mode = "aot" if cfg_name.endswith("_aot") else "jit"
            compiled_ok = fe_whole_ok[cfg_name]
            nat_map = fe_results[cfg_name]
            for tid in target_ids:
                ref_rec = ref_records.get(tid, {"id": tid, "outcome": "missing", "detail": "", "stdout": "", "stderr": ""})
                if whole_supersedes:
                    if compiled_ok and tid in nat_map:
                        nat_rec = nat_map[tid]
                    else:
                        nat_rec = {
                            "id": tid,
                            "outcome": "compile_rejected",
                            "detail": whole_module_status[cfg_name]["reason"],
                            "stdout": "",
                            "stderr": "",
                            "source": "whole_module",
                        }
                elif allow_probes:
                    nat_rec = run_probe_for_id(
                        path=path,
                        corpus=corpus,
                        test_id=tid,
                        pyib_bin=pyib_bin,
                        pyib_sha=pyib_sha,
                        frontend=pyib_fe,
                        mode=mode,
                        cache_root=cache_root,
                        timeout=min(timeout, 20.0),
                    )
                else:
                    nat_rec = {
                        "id": tid,
                        "outcome": "compile_rejected",
                        "detail": whole_module_status[cfg_name]["reason"],
                        "stdout": "",
                        "stderr": "",
                        "source": "whole_module",
                    }

                status, reason = classify_outcome(ref_rec, nat_rec, extra_paths=extra_paths)
                per_test[tid]["configs"][cfg_name] = {
                    "status": status,
                    "reason": reason,
                    "source": nat_rec.get("source", "whole_module"),
                    "native_outcome": nat_rec.get("outcome", ""),
                }

    return {
        "file": path.relative_to(corpus).as_posix(),
        "whole_module": whole_module_status,
        "tests": per_test,
    }


def check_framework_readiness(
    corpus: Path,
    pyib_bin: Path,
    cache_root: Path = ARTIFACTS,
    timeout: float = 20.0,
) -> list[dict]:
    """Attempt strict compilation of upstream Lib/unittest and Lib/test/support modules.

    Reports each module as 'ready' (compiles strictly and passes parity smoke check)
    or 'blocked' with its first compiler error so scaffold strangler replacement can
    be tracked module by module.
    """
    lib_dir = corpus / "Lib"
    targets: list[tuple[str, Path]] = []
    for pkg_rel in ("unittest", "test/support"):
        pkg_dir = lib_dir / pkg_rel
        if not pkg_dir.is_dir():
            continue
        for py_file in sorted(pkg_dir.glob("*.py")):
            if py_file.name == "__init__.py":
                mod_name = pkg_rel.replace("/", ".")
            else:
                mod_name = pkg_rel.replace("/", ".") + "." + py_file.stem
            targets.append((mod_name, py_file))

    check_dir = cache_root / "framework_readiness"
    check_dir.mkdir(parents=True, exist_ok=True)
    report: list[dict] = []

    for mod_name, py_file in targets:
        probe = check_dir / f"check_{mod_name.replace('.', '_')}.py"
        probe.write_text(f"import {mod_name}\nprint('OK')\n", encoding="utf-8")
        per_fe: dict[str, dict] = {}
        for fe_key, pyib_fe in (("bytecode", "bytecode"), ("source", "source-only")):
            # Strict compilation directly against upstream Lib/ WITHOUT the scaffold!
            env = base_pyib_env(pyib_fe, strict=True, stdlib_path=lib_dir)
            res = execute_bounded([str(pyib_bin), "--jit", str(probe)], check_dir, env, timeout)
            if res["returncode"] == 0 and res["stdout"].strip() == "OK":
                per_fe[fe_key] = {"status": "ready", "reason": ""}
            else:
                per_fe[fe_key] = {"status": "blocked", "reason": first_error_reason(res)}
        overall = "ready" if all(v["status"] == "ready" for v in per_fe.values()) else "blocked"
        report.append(
            {
                "module": mod_name,
                "file": py_file.relative_to(corpus).as_posix(),
                "status": overall,
                "frontends": per_fe,
            }
        )
    return report
