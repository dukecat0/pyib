#!/usr/bin/env python3
"""Validate a complete sort result and export report, summary JSON and CSV."""
import argparse
import csv
import hashlib
import json
import math
from pathlib import Path
import statistics

HERE = Path(__file__).resolve().parent


def summarize(source):
    data = json.loads(source.read_text())
    assert data["status"] == "complete", "incomplete benchmark"
    assert data["source_hashes_before"] == data["source_hashes_after"], "source changed during timing"
    assert data["binary_hash_before"] == data["binary_hash_after"], "binary changed during timing"
    assert data["correctness"]["status"] == "pass"
    assert data["correctness"]["powersort_record_stability"]
    assert len(data["cases"]) == data["planned_cases"]
    methods = data["info"]["methods"]
    keys = [(r["n"], r["distribution"]) for r in data["cases"]]
    assert len(keys) == len(set(keys)), "duplicate cases"
    count = 0
    for row in data["cases"]:
        assert row["exact_validation"]
        assert set(row["samples"]) == set(methods)
        for method in methods:
            values = row["samples"][method]
            assert len(values) == data["options"]["runs"]
            assert all(math.isfinite(x) and x > 0 for x in values)
            assert row["median_ns"][method] == statistics.median(values)
            assert math.isclose(row["speedup"][method], row["median_ns"]["pyib"] / row["median_ns"][method])
            count += len(values)
    out = source.parent
    summary = {"status": "verified", "source_result": str(source),
               "source_result_sha256": hashlib.sha256(source.read_bytes()).hexdigest(),
               "cases": len(data["cases"]), "variants": len(methods), "samples": count,
               "correctness": data["correctness"], "dependencies": data["dependencies"],
               "adoption": "Recommend a separately integrated, guarded VQSort numeric fast path; do not replace the stable general sorter."}
    controls = {"strings", "mixed_numeric"}
    large = [r for r in data["cases"] if r["n"] >= 4096 and r["distribution"] not in controls]
    summary["large_numeric"] = {
        m: {"geomean_speedup": math.exp(statistics.mean(math.log(r["speedup"][m]) for r in large)),
            "min_speedup": min(r["speedup"][m] for r in large),
            "max_speedup": max(r["speedup"][m] for r in large)} for m in methods
    }
    with (out / "results.csv").open("w", newline="") as file:
        writer = csv.writer(file)
        writer.writerow(["n", "distribution", "method", "median_ns", "min_ns", "max_ns", "pyib_over_method", "sample_count", "fallback_control"])
        for row in sorted(data["cases"], key=lambda r: (r["n"], r["distribution"])):
            for m in methods:
                writer.writerow([row["n"], row["distribution"], m, row["median_ns"][m], min(row["samples"][m]),
                                 max(row["samples"][m]), row["speedup"][m], len(row["samples"][m]), row["distribution"] in controls])
    report = [
        "# pyib x86 sorting evaluation", "",
        "## Verdict", "",
        "**Adopt SIMD as a guarded numeric fast path in a separate production change, not as a replacement for the whole stable sorter.**",
        "VQSort is the fastest tested contender on large random numeric lists on this Ryzen 5 9600X/WSL machine. x86-simd-sort is competitive or faster on the small random inputs. Existing pyib remains much faster on sorted, reversed and all-equal input.", "",
        "The conservative VQSort prototype keeps the big random/duplicate-heavy gains while routing run-like inputs to pyib. Its thresholds are experimental. It intentionally misses speedups on some nearly sorted inputs rather than destroy adaptivity. The plain SIMD adapter and naive full-scan hybrid demonstrate why a blanket replacement is not recommended.", "",
        "## Research basis", "",
        "VQSort combines SIMD partitioning and sorting-network base cases, with performance-portable implementations described by Blacher, Giesen, Sanders and Wassenberg (arXiv:2205.05982v1). The paper's speed claims are historical results, not evidence for this machine; the tables below are new local measurements.[1][6]",
        "The x86-simd-sort contenders use the pinned NumPy-hosted implementation of its AVX2 and AVX-512 static sorting API.[4]",
        "Multiway Powersort is a stable, run-adaptive merge approach designed to reduce memory transfers. We tested the authors' 2-way COPY_BOTH/COPY_SMALLER and 4-way GENERAL_BY_STAGES_SPLIT/WILLEM_TUNED configurations, not just a slow template default.[2][5]",
        "The 2026 Virtual-Memory Powersort paper instead focuses on reducing auxiliary memory while retaining much of Powersort's work efficiency. It was screened, not implemented or benchmarked in this comparison.[3]",
        "Python's sorting contract requires stable ordering of distinguishable equal-key records; an unstable numeric sorter is not a general substitute for that contract.[7]", "",
        "## Measurement", "",
        f"- {len(data['cases'])} workloads, {len(methods)} variants, {data['options']['runs']} measured rounds: **{count} sample estimates**, plus one warmup per cell.",
        f"- {data['correctness']['exact_sort_checks']} exact-result boundary/edge checks per executable; separate stable-record checks. Matching ASan/UBSan build was exercised separately (see sanitizer run artifacts).",
        "- In-worktree runtime/containers.c (not patched by this experiment), compiled with Clang 22, -O2 -march=native, no LTO. Static native VQSort target: " + data["info"]["vqsort_target"] + ".",
        "- The checkout was not pristine: prior edits and unrelated concurrent work were left intact. Recorded source hashes, rather than a clean-HEAD claim, identify the measured baseline.",
        "- Single thread, WSL affinity CPU " + str(data["options"]["cpu"]) + "; host scheduling and frequency are not locked.",
        "- Full list-sort call: eligibility scans and sort allocations included; reset, construction and exact bit/tag validation excluded. These are warm repeated calls, not CLI/compile/JIT timings or cold-cache latency.",
        "- Source and executable hashes were unchanged throughout the recorded run. Dependency revisions and commands are stored in results.json.", "",
        "## Million-element results (median milliseconds; lower is better)", "",
        "| Input | Current pyib | VQSort adapter | x86 AVX-512 adapter | 4-way numeric Powersort | Conservative VQ hybrid | Hybrid speedup |",
        "|---|---:|---:|---:|---:|---:|---:|",
    ]
    wanted = ("random_int", "random_float", "duplicates32", "nearly_sorted", "sorted", "reversed", "all_equal", "organ_pipe", "skewed_runs")
    by_key = {(r["n"], r["distribution"]): r for r in data["cases"]}
    for dist in wanted:
        row = by_key.get((1000000, dist))
        if row:
            ns = row["median_ns"]
            columns = [ns[m] / 1e6 for m in ("pyib", "vqsort", "xss_avx512", "powersort4_numeric", "hybrid_vq_conservative")]
            report.append("| " + dist + " | " + " | ".join(f"{x:.3f}" for x in columns) + f" | {row['speedup']['hybrid_vq_conservative']:.2f}x |")
    report += ["", "## Random integers at smaller sizes (median microseconds)", "",
               "| Length | pyib | VQSort | AVX2 | AVX-512 | Conservative hybrid |", "|---|---:|---:|---:|---:|---:|"]
    for n in (32, 256, 4096, 100000):
        row = by_key.get((n, "random_int"))
        if row:
            values = [row["median_ns"][m] / 1000 for m in ("pyib", "vqsort", "xss_avx2", "xss_avx512", "hybrid_vq_conservative")]
            report.append(f"| {n} | " + " | ".join(f"{v:.3f}" for v in values) + " |")
    report += ["", "## Stable contender observations", "",
               "Powersort is not an overall winner in this experiment: the four configurations trade behavior across distributions. Its strongest results warrant a separate run-scheduling study, not wholesale adoption. The current pyib path is already exceptionally cheap on monotonic and all-equal input.", "",
               "| 100,000 elements | 2-way COPY_BOTH speedup | 2-way COPY_SMALLER | 4-way stages | 4-way numeric |", "|---|---:|---:|---:|---:|"]
    for dist in ("random_int", "duplicates32", "nearly_sorted", "skewed_runs", "sorted", "reversed"):
        row = by_key.get((100000, dist))
        if row:
            values = [row["speedup"][m] for m in ("powersort2", "powersort2_half", "powersort4_stages", "powersort4_numeric")]
            report.append("| " + dist + " | " + " | ".join(f"{x:.2f}x" for x in values) + " |")
    report += ["", "## Adoption boundaries", "",
               "1. Keep the existing sorter for mixed numeric tags, strings, key=, objects, NaNs, negative zero and run-like inputs. All candidate string/mixed rows are **fallback controls**, not measured replacements for those sorting paths.",
               "2. Eligible uniform numeric values have identical bits and tags on ties (after NaN/negative-zero exclusion), so an unstable internal permutation cannot reorder distinguishable records in this representation. Do not generalize this argument to key/value or mixed-tag sorting.",
               "3. The conservative adapter samples 32 adjacent comparison directions and requires at least eight direction changes before its full eligibility scan; inputs shorter than 4096 retain pyib. This is a tested heuristic, not a universal optimal dispatch rule.",
               "4. Production needs CPU dispatch/fallback and C++17/Highway build/link/bitcode integration, followed by AOT/JIT/GC and older-CPU tests. This benchmark uses static host-target code and does not implement that integration.",
               "5. No producer-side CPython fallback is used. Non-NaN correctness uses independent stable value/tag reference sorting; NaN fallback reproduces the current native implementation only.",
               "6. Tiny-call differences of a few nanoseconds and control differences around a few percent are not strong adoption evidence. This matrix does not establish the world's fastest sorting algorithm, parallel-sort performance, or cold-call latency.", "",
               "## Reproducibility and artifacts", "", f"- Raw data: `{source.name}`", "- Full per-method matrix: `results.csv`.",
               "- Counts and aggregates: `summary.json`.", "- Candidate source/build instructions: `benchmarks/sort/README.md`.",
               "- Existing tests/cases/benchmark_sort.py is a handwritten insertion-sort/indexed-access workload, not a list.sort() performance test.", "",
               "## Pinned implementations", ""]
    for name, dependency in data["dependencies"].items():
        report.append(f"- {name}: `{dependency['commit']}`")
    report += ["", (HERE / "SOURCES.md").read_text().strip(), ""]
    (out / "REPORT.md").write_text("\n".join(report), encoding="utf-8")
    (out / "summary.json").write_text(json.dumps(summary, indent=2) + "\n")
    print(json.dumps({**summary, "large_numeric": "see summary.json"}, indent=2))
    print("Report:", out / "REPORT.md")
    print("CSV:", out / "results.csv")

if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("result", type=Path)
    args = parser.parse_args()
    summarize(args.result.resolve())
