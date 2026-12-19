"""CLI entry points for cpython-fetch, cpython-gate, and cpython-audit."""
from __future__ import annotations

import argparse
from collections import Counter, defaultdict
import concurrent.futures
import json
from pathlib import Path
import subprocess
import sys

from .baselines import baseline_paths, read_baseline, write_baseline
from .corpus import (
    ARTIFACTS,
    DEFAULT_CORPUS,
    ROOT,
    SHA256,
    URL,
    VERSION,
    CorpusMissingError,
    UnsupportedOracleError,
    discover_file_tests,
    fetch_corpus,
    inventory,
    require_cached_corpus,
    require_cpython_312,
    test_id_to_file,
)
from .runner import (
    CONFIGS,
    FRONTEND_CONFIGS,
    SCAFFOLD_DIR,
    check_framework_readiness,
    evaluate_file_all_configs,
    file_sha256,
)

DEFAULT_BASELINE_DIR = Path(__file__).resolve().parent
DEFAULT_SUMMARY = ROOT / "tests/checks/cpython_compatibility_summary.json"
DEFAULT_PYIB = ROOT / "target/release/pyib"


def _write_json(path: Path, data: dict) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(data, indent=2, sort_keys=True) + "\n", encoding="utf-8")


def _resolve_module_paths(corpus: Path, module_specs: list[str], catalog: list[dict] | None = None) -> list[Path]:
    paths: list[Path] = []
    seen: set[Path] = set()
    for spec in module_specs:
        spec = spec.strip()
        if not spec:
            continue
        if spec == "all":
            cat = catalog if catalog is not None else inventory(corpus)
            for rec in cat:
                if "parse_error" in rec:
                    continue
                p = corpus / rec["file"]
                if p.is_file() and p not in seen:
                    seen.add(p)
                    paths.append(p)
            continue
        # Accept relative path, `test_foo`, or `foo`.
        candidates = [
            corpus / spec,
            corpus / "Lib/test" / spec,
            corpus / "Lib/test" / f"{spec}.py",
            corpus / "Lib/test" / f"test_{spec}.py",
        ]
        found = next((c for c in candidates if c.is_file()), None)
        if found is not None and found not in seen:
            seen.add(found)
            paths.append(found)
    return paths


def cmd_fetch(args: argparse.Namespace) -> int:
    corpus = fetch_corpus(args.corpus)
    print(f"Cached CPython {VERSION} corpus at {corpus} (sha256={SHA256})")
    return 0


def _evaluate_files_parallel(
    file_to_ids: dict[Path, list[str]],
    corpus: Path,
    corpus_sha: str,
    pyib_bin: Path,
    pyib_sha: str,
    cache_root: Path,
    scaffold_dir: Path,
    jobs: int,
    timeout: float,
    allow_probes: bool,
) -> list[dict]:
    items = sorted(file_to_ids.items(), key=lambda kv: kv[0].as_posix())
    if jobs <= 1 or len(items) <= 1:
        return [
            evaluate_file_all_configs(
                path=p,
                corpus=corpus,
                corpus_sha=corpus_sha,
                test_ids=tids,
                pyib_bin=pyib_bin,
                pyib_sha=pyib_sha,
                cache_root=cache_root,
                scaffold_dir=scaffold_dir,
                timeout=timeout,
                allow_probes=allow_probes,
            )
            for p, tids in items
        ]

    results: list[dict] = []
    with concurrent.futures.ThreadPoolExecutor(max_workers=jobs) as pool:
        futures = {
            pool.submit(
                evaluate_file_all_configs,
                path=p,
                corpus=corpus,
                corpus_sha=corpus_sha,
                test_ids=tids,
                pyib_bin=pyib_bin,
                pyib_sha=pyib_sha,
                cache_root=cache_root,
                scaffold_dir=scaffold_dir,
                timeout=timeout,
                allow_probes=allow_probes,
            ): p
            for p, tids in items
        }
        for future in concurrent.futures.as_completed(futures):
            results.append(future.result())
    results.sort(key=lambda r: r["file"])
    return results


def _frontend_native_pass(test_record: dict, frontend_key: str) -> bool:
    cfgs = FRONTEND_CONFIGS[frontend_key]
    return all(
        test_record["configs"].get(cfg, {}).get("status") == "native_pass"
        for cfg in cfgs
    )


def _frontend_platform_skip(test_record: dict, frontend_key: str) -> bool:
    cfgs = FRONTEND_CONFIGS[frontend_key]
    return any(
        test_record["configs"].get(cfg, {}).get("status") == "platform_skip"
        for cfg in cfgs
    )


def cmd_gate(args: argparse.Namespace) -> int:
    try:
        require_cpython_312()
        corpus, corpus_sha = require_cached_corpus(args.corpus)
    except (UnsupportedOracleError, CorpusMissingError) as exc:
        print(f"error: {exc}", file=sys.stderr)
        return 2

    pyib_bin = args.pyib.resolve()
    if not pyib_bin.is_file():
        print(f"error: pyib binary not found at {pyib_bin}. Build first: cargo build --release", file=sys.stderr)
        return 2

    pyib_sha = file_sha256(pyib_bin)
    bpaths = baseline_paths(args.baseline_dir)
    baselines = {fe: set(read_baseline(path)) for fe, path in bpaths.items()}

    # Collect every baseline ID + any extra modules requested for candidate discovery.
    file_to_ids: dict[Path, list[str]] = defaultdict(list)
    missing_files: list[str] = []
    all_baseline_ids = sorted(baselines["bytecode"] | baselines["source"])
    for tid in all_baseline_ids:
        fpath = test_id_to_file(tid, corpus)
        if fpath is None:
            missing_files.append(tid)
        elif tid not in file_to_ids[fpath]:
            file_to_ids[fpath].append(tid)

    if args.modules:
        extra_paths = _resolve_module_paths(corpus, args.modules.split(","))
        for fpath in extra_paths:
            meta = discover_file_tests(fpath, corpus)
            for entry in meta["entries"]:
                tid = entry["id"]
                if tid not in file_to_ids[fpath]:
                    file_to_ids[fpath].append(tid)

    file_results = _evaluate_files_parallel(
        file_to_ids=file_to_ids,
        corpus=corpus,
        corpus_sha=corpus_sha,
        pyib_bin=pyib_bin,
        pyib_sha=pyib_sha,
        cache_root=args.cache_dir,
        scaffold_dir=args.scaffold,
        jobs=args.jobs,
        timeout=args.timeout,
        allow_probes=not args.no_probes,
    )

    all_tests: dict[str, dict] = {}
    for fres in file_results:
        all_tests.update(fres["tests"])

    regressions: dict[str, list[dict]] = {"bytecode": [], "source": []}
    new_passes: dict[str, list[str]] = {"bytecode": [], "source": []}
    ignored_skips: dict[str, list[str]] = {"bytecode": [], "source": []}
    passed_counts: dict[str, int] = {"bytecode": 0, "source": 0}
    out_of_scope_ids: set[str] = set()

    for tid in missing_files:
        for fe in ("bytecode", "source"):
            if tid in baselines[fe]:
                regressions[fe].append({"id": tid, "reason": "test file missing from cached corpus"})

    for tid, rec in sorted(all_tests.items()):
        if any(rec["configs"].get(c, {}).get("status") == "out_of_scope" for c, _, _ in CONFIGS):
            out_of_scope_ids.add(tid)
        for fe in ("bytecode", "source"):
            is_base = tid in baselines[fe]
            if _frontend_platform_skip(rec, fe):
                if is_base:
                    ignored_skips[fe].append(tid)
                continue
            if _frontend_native_pass(rec, fe):
                passed_counts[fe] += 1
                if not is_base:
                    new_passes[fe].append(tid)
            elif is_base:
                cfgs = FRONTEND_CONFIGS[fe]
                details = {
                    cfg: {
                        "status": rec["configs"].get(cfg, {}).get("status", "missing"),
                        "reason": rec["configs"].get(cfg, {}).get("reason", ""),
                    }
                    for cfg in cfgs
                }
                regressions[fe].append({"id": tid, "configs": details})

    has_regressions = bool(regressions["bytecode"] or regressions["source"])

    if args.update_baseline and not has_regressions:
        for fe in ("bytecode", "source"):
            updated = baselines[fe] | set(new_passes[fe])
            write_baseline(bpaths[fe], updated)

    summary = {
        "corpus": str(corpus),
        "corpus_sha256": corpus_sha,
        "python": sys.version,
        "pyib_sha256": pyib_sha,
        "baselines": {fe: len(baselines[fe]) for fe in ("bytecode", "source")},
        "native_passes": passed_counts,
        "ignored_platform_skips": ignored_skips,
        "out_of_scope": sorted(out_of_scope_ids),
        "new_passes": new_passes,
        "regressions": regressions,
        "updated_baselines": bool(args.update_baseline and not has_regressions),
        "tests": all_tests,
    }
    if args.json:
        _write_json(args.json, summary)

    print(
        f"cpython-gate: bytecode={passed_counts['bytecode']}/{len(baselines['bytecode'])} "
        f"source={passed_counts['source']}/{len(baselines['source'])} "
        f"platform_skips=(bc:{len(ignored_skips['bytecode'])}, src:{len(ignored_skips['source'])}) "
        f"out_of_scope={len(out_of_scope_ids)}"
    )
    for fe in ("bytecode", "source"):
        if new_passes[fe]:
            print(f"  new {fe} native passes ({len(new_passes[fe])}):")
            for tid in new_passes[fe][:25]:
                print(f"    + {tid}")
            if len(new_passes[fe]) > 25:
                print(f"    ... and {len(new_passes[fe]) - 25} more (run with --update-baseline to ratchet)")
        if regressions[fe]:
            print(f"  REGRESSIONS in {fe} ({len(regressions[fe])}):", file=sys.stderr)
            for reg in regressions[fe]:
                print(f"    - {reg['id']}: {reg.get('configs') or reg.get('reason')}", file=sys.stderr)

    if has_regressions:
        return 1
    return 0


def cmd_audit(args: argparse.Namespace) -> int:
    try:
        require_cpython_312()
        if args.fetch:
            corpus = fetch_corpus(args.corpus)
            corpus_sha = SHA256
        else:
            corpus, corpus_sha = require_cached_corpus(args.corpus)
    except (UnsupportedOracleError, CorpusMissingError) as exc:
        print(f"error: {exc}", file=sys.stderr)
        return 2

    catalog = inventory(corpus)
    args.cache_dir.mkdir(parents=True, exist_ok=True)
    _write_json(args.cache_dir / "inventory.json", {"files": catalog})

    summary: dict = {
        "upstream": {"version": VERSION, "url": URL, "sha256": corpus_sha},
        "python": sys.version,
        "inventory": {
            "python_test_files": len(catalog),
            "syntactic_test_definitions": sum(r.get("test_definitions", 0) for r in catalog),
            "parse_error_fixtures": sum("parse_error" in r for r in catalog),
        },
    }
    if args.inventory_only:
        _write_json(args.summary, summary)
        return 0

    pyib_bin = args.pyib.resolve()
    if not pyib_bin.is_file():
        print(f"error: pyib binary not found at {pyib_bin}. Build first: cargo build --release", file=sys.stderr)
        return 2
    pyib_sha = file_sha256(pyib_bin)

    target_paths = _resolve_module_paths(corpus, args.modules.split(","), catalog=catalog)
    file_to_ids: dict[Path, list[str]] = {}
    for fpath in target_paths:
        meta = discover_file_tests(fpath, corpus)
        if meta["entries"]:
            file_to_ids[fpath] = [e["id"] for e in meta["entries"]]

    file_results = _evaluate_files_parallel(
        file_to_ids=file_to_ids,
        corpus=corpus,
        corpus_sha=corpus_sha,
        pyib_bin=pyib_bin,
        pyib_sha=pyib_sha,
        cache_root=args.cache_dir,
        scaffold_dir=args.scaffold,
        jobs=args.jobs,
        timeout=args.timeout,
        allow_probes=not args.no_probes,
    )

    all_tests: dict[str, dict] = {}
    whole_module_by_file: dict[str, dict] = {}
    for fres in file_results:
        whole_module_by_file[fres["file"]] = fres["whole_module"]
        all_tests.update(fres["tests"])

    config_counts: dict[str, dict[str, int]] = {}
    for cfg_name, _, _ in CONFIGS:
        counts = Counter(
            rec["configs"].get(cfg_name, {}).get("status", "missing")
            for rec in all_tests.values()
        )
        config_counts[cfg_name] = dict(counts)

    eligible_bytecode = sorted(
        tid for tid, rec in all_tests.items()
        if not _frontend_platform_skip(rec, "bytecode") and _frontend_native_pass(rec, "bytecode")
    )
    eligible_source = sorted(
        tid for tid, rec in all_tests.items()
        if not _frontend_platform_skip(rec, "source") and _frontend_native_pass(rec, "source")
    )
    out_of_scope = sorted(
        tid for tid, rec in all_tests.items()
        if any(rec["configs"].get(c, {}).get("status") == "out_of_scope" for c, _, _ in CONFIGS)
    )

    framework_readiness = []
    if not args.skip_framework_readiness:
        framework_readiness = check_framework_readiness(
            corpus=corpus,
            pyib_bin=pyib_bin,
            cache_root=args.cache_dir,
            timeout=min(args.timeout, 20.0),
        )

    try:
        git_rev = subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=ROOT, text=True).strip()
    except Exception:
        git_rev = ""

    summary.update(
        pyib_sha256=pyib_sha,
        git_revision=git_rev,
        evaluated_files=len(file_results),
        evaluated_tests=len(all_tests),
        configs=config_counts,
        whole_module_files=whole_module_by_file,
        eligible_for_baseline={
            "bytecode": eligible_bytecode,
            "source": eligible_source,
        },
        out_of_scope=out_of_scope,
        framework_readiness=framework_readiness,
    )
    _write_json(args.summary, summary)
    _write_json(args.cache_dir / "audit_tests.json", all_tests)
    print(
        json.dumps(
            {
                "evaluated_files": len(file_results),
                "evaluated_tests": len(all_tests),
                "configs": config_counts,
                "eligible_for_baseline": {
                    "bytecode": len(eligible_bytecode),
                    "source": len(eligible_source),
                },
                "out_of_scope": len(out_of_scope),
                "framework_readiness_ready": sum(
                    1 for item in framework_readiness if item["status"] == "ready"
                ),
                "framework_readiness_total": len(framework_readiness),
            },
            indent=2,
        )
    )
    print(f"Summary: {args.summary}")
    return 0


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        prog="cpython_compat",
        description="CPython 3.12.3 whole-module compatibility fetch, gate, and audit.",
    )
    sub = parser.add_subparsers(dest="command")

    p_fetch = sub.add_parser("fetch", help="Download, verify, and extract pinned CPython 3.12.3 corpus.")
    p_fetch.add_argument("--corpus", type=Path, default=DEFAULT_CORPUS)
    p_fetch.set_defaults(func=cmd_fetch)

    p_gate = sub.add_parser("gate", help="Run ratcheting baseline regression gate across all 4 configs.")
    p_gate.add_argument("--corpus", type=Path, default=DEFAULT_CORPUS)
    p_gate.add_argument("--pyib", type=Path, default=DEFAULT_PYIB)
    p_gate.add_argument("--baseline-dir", type=Path, default=DEFAULT_BASELINE_DIR)
    p_gate.add_argument("--cache-dir", type=Path, default=ARTIFACTS)
    p_gate.add_argument("--scaffold", type=Path, default=SCAFFOLD_DIR)
    p_gate.add_argument("--modules", default="", help="Optional extra comma-separated test modules to evaluate for new passes.")
    p_gate.add_argument("--jobs", type=int, default=4)
    p_gate.add_argument("--timeout", type=float, default=45.0)
    p_gate.add_argument("--no-probes", action="store_true")
    p_gate.add_argument("--update-baseline", action="store_true")
    p_gate.add_argument("--json", type=Path, default=None)
    p_gate.set_defaults(func=cmd_gate)

    p_audit = sub.add_parser("audit", help="Run 4-configuration whole-module + probe audit and framework readiness check.")
    p_audit.add_argument("--corpus", type=Path, default=DEFAULT_CORPUS)
    p_audit.add_argument("--pyib", type=Path, default=DEFAULT_PYIB)
    p_audit.add_argument("--cache-dir", type=Path, default=ARTIFACTS)
    p_audit.add_argument("--scaffold", type=Path, default=SCAFFOLD_DIR)
    p_audit.add_argument("--modules", default="all", help="'all' or comma-separated test module names/paths.")
    p_audit.add_argument("--jobs", type=int, default=4)
    p_audit.add_argument("--timeout", type=float, default=45.0)
    p_audit.add_argument("--summary", type=Path, default=DEFAULT_SUMMARY)
    p_audit.add_argument("--fetch", action="store_true", help="Fetch corpus if missing before auditing.")
    p_audit.add_argument("--inventory-only", action="store_true")
    p_audit.add_argument("--no-probes", action="store_true")
    p_audit.add_argument("--skip-framework-readiness", action="store_true")
    p_audit.set_defaults(func=cmd_audit)

    return parser


def main(argv: list[str] | None = None) -> int:
    argv = list(sys.argv[1:] if argv is None else argv)
    if not argv or argv[0].startswith("-"):
        argv = ["audit", *argv]
    parser = build_parser()
    args = parser.parse_args(argv)
    return args.func(args)


if __name__ == "__main__":
    raise SystemExit(main())
