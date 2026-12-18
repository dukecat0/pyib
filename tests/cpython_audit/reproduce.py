#!/usr/bin/env python3
"""Small upstream-derived cases, compared with CPython in both native modes."""
import argparse
import hashlib
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "checks"))
from cpython_compat import ARTIFACTS, ROOT, environment, execute, write_json

CASES = {
    "recursive_repr": "a = []\na.append(a)\nprint(repr(a))\n",
    "range_repr": "print(repr(range(1)))\n",
    "reraise_without_handler": "try:\n    raise\nexcept RuntimeError as error:\n    print(str(error))\n",
    "round_overflow": "try:\n    print(round(1.6e308, -308))\nexcept OverflowError:\n    print('OverflowError')\n",
    "huge_right_shift": "def f(n):\n    return 5 >> n, -5 >> n, 0 << n\nprint(f(1152921504606846976))\n",
    "negative_shift_count": "def f(n):\n    return 5 >> n\ntry:\n    print(f(-1))\nexcept ValueError as error:\n    print(str(error))\n",
    "dict_mutation": "d = {1: 1}\ntry:\n    for i in d:\n        d[i + 1] = 1\n    print('NO_ERROR')\nexcept RuntimeError:\n    print('RuntimeError')\n",
    "empty_dict_reverse": "print(list(reversed({})))\n",
    "bytes_str_regex": "import re\ntry:\n    print(re.match(b'a', 'a'))\nexcept TypeError:\n    print('TypeError')\n",
    "invalid_exception_matcher": "try:\n    try:\n        raise ValueError\n    except 42:\n        pass\nexcept TypeError:\n    print('TypeError')\n",
}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--pyib", type=Path, default=ROOT / "target/release/pyib")
    parser.add_argument("--fail-on-gaps", action="store_true")
    args = parser.parse_args()
    if sys.version_info[:2] != (3, 12) or sys.platform == "win32":
        parser.error("Use Python 3.12 on Linux/macOS/WSL.")
    binary = args.pyib.resolve()
    env = environment()
    results = []
    for name, source in CASES.items():
        directory = ARTIFACTS / "reproductions" / name
        directory.mkdir(parents=True, exist_ok=True)
        script = directory / "case.py"
        script.write_text(source, encoding="utf-8")
        executable = directory / "case"
        reference = execute([sys.executable, "-S", str(script)], directory, env, 15)
        if reference["returncode"] != 0:
            raise RuntimeError(f"CPython control failed for {name}: {reference}")
        jit = execute([str(binary), "--jit", str(script)], directory, env, 15)
        compiled = execute([str(binary), str(script), str(executable)], directory, env, 30)
        aot = execute([str(executable)], directory, env, 15) if compiled["returncode"] == 0 else compiled
        compact = lambda r: {key: r[key] for key in ("returncode", "stdout", "stderr")}
        record = {"name": name, "source": source, "reference": compact(reference),
                  "jit": compact(jit), "aot": compact(aot), "compiled": compiled["returncode"] == 0}
        record["matches"] = {mode: record[mode] == record["reference"] for mode in ("jit", "aot")}
        results.append(record)
        print(f"{name}: {record['matches']}", flush=True)
    write_json(ROOT / "tests/cpython_audit/reproductions.json",
               {"pyib_sha256": hashlib.sha256(binary.read_bytes()).hexdigest(), "cases": results})
    return int(args.fail_on_gaps and any(not all(r["matches"].values()) for r in results))


if __name__ == "__main__":
    raise SystemExit(main())
