#!/usr/bin/env python3
"""Unsupported BigInt consumers must refuse, never calculate with heap ids."""
from __future__ import annotations
import argparse
import itertools
import json
import os
from pathlib import Path
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tests/checks"))
from check_bigint import prove_linkage
BIG = "123456789012345678901234567890"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--case", action="append", help="case names (repeatable)")
    parser.add_argument("--matrix", action="store_true")
    parser.add_argument("--report", type=Path)
    options = parser.parse_args()
    compiler = Path(os.environ.get("PYIB_TEST_COMPILER", ROOT / "target/release/pyib"))
    out = ROOT / "tests/.pyib_artifacts/bigint/refusals"
    out.mkdir(parents=True, exist_ok=True)
    sources = {f"binary_{i}": f"def f(a,b):\n    return a {op} b\nprint(f({BIG},2))\n"
               for i, op in enumerate(("/", "//", "%", "**", "<<", ">>", "&", "|", "^", "<", ">", "<=", ">="))}
    sources.update({
        "mixed_float": f"def f(a,b):\n    return a+b\nprint(f({BIG},0.5))\n",
        "index": f"i={BIG}\nprint([1,2][i])\n",
        "index_store": f"i={BIG}\nxs=[1,2]\nxs[i]=3\nprint(xs)\n",
        "range": f"n={BIG}\nprint(range(n))\n",
        "abs": f"n=-{BIG}\nprint(abs(n))\n",
        "dict_key": f"n={BIG}\nprint({{n:1}})\n",
        "set_key": f"n={BIG}\nprint({{n}})\n",
        "ordering": f"n={BIG}\nprint(sorted([n,0]))\n",
        "stdlib": f"import math\nn={BIG}\nprint(math.sin(n))\n",
        "conversion": f"n={BIG}\nprint(float(n))\n",
    })
    setup = f"def dynamic(flag):\n    if flag:\n        return {BIG}\n    return 0\n"
    sources = {name: setup + text.replace(BIG, "dynamic(1)") for name, text in sources.items()}
    n = "9007199254740993"
    for kind, value in (("list", "[1,2,3]"), ("string", "'abc'"), ("array", "np.array([1,2,3])")):
        prefix = ("import numpy as np\n" if kind == "array" else "") + f"n={n}\nxs={value}\n"
        for bound, expression in (("start", "xs[n:]"), ("end", "xs[:n]"), ("step", "xs[::n]")):
            sources[f"slice_{kind}_{bound}"] = prefix + f"print({expression})\n"
    for bound, expression in (("start", "xs[n:]=[9]"), ("end", "xs[:n]=[9]")):
        sources[f"slice_store_{bound}"] = f"n={n}\nxs=[1,2,3]\n{expression}\nprint(xs)\n"
    for name, expression in {
        "pop": "xs.pop(n)", "insert": "xs.insert(n,9)",
        "list_index_start": "xs.index(1,n)", "list_index_end": "xs.index(1,0,n)",
        "find_start": "'abc'.find('a',n)", "find_end": "'abc'.find('a',0,n)",
        "str_index": "'abc'.index('a',n)", "str_count": "'abc'.count('a',0,n)",
        "startswith": "'abc'.startswith('a',n)", "endswith": "'abc'.endswith('c',0,n)",
        "split": "'a b'.split(None,n)", "rsplit": "'a b'.rsplit(maxsplit=n)",
        "replace": "'abc'.replace('a','z',n)", "expandtabs": "'a\\tb'.expandtabs(tabsize=n)",
        "zfill": "'a'.zfill(n)", "center": "'a'.center(n)",
        "ljust": "'a'.ljust(n)", "rjust": "'a'.rjust(n)",
        "splitlines": "'a\\nb'.splitlines(n)",
    }.items():
        sources[f"method_{name}"] = f"n={n}\nxs=[1,2,3]\nprint({expression})\n"
    sources["method_user_dispatch"] = f"class C:\n    def expandtabs(self,n):\n        return n\ndef f(x,n):\n    return x.expandtabs(n)\nprint(f('a\\tb',{n}))\n"
    sources["complex_pow_boxed"] = "n=9223372036854775808\nprint(0j**n)\n"
    sources["complex_pow_parts"] = "def f(n):\n    z=0j\n    z=z**n\n    return z.real\nprint(f(9223372036854775808))\n"
    for profile, integer in (("known", n), ("dynamic", "dynamic(1)")):
        prefix = (setup if profile == "dynamic" else "") + f"n={integer}\n"
        for method in ("group", "start", "end", "span"):
            sources[f"regex_match_{method}_{profile}"] = (
                "import re\n" + prefix + "m=re.compile('(a)').search('a')\n"
                + f"print(m.{method}(n))\n")
        for method, arguments in (("sub", "'z','aaa',-n"),
                                  ("subn", "'z','aaa',-n"),
                                  ("split", "'aaa',-n")):
            sources[f"regex_pattern_{method}_{profile}"] = (
                "import re\n" + prefix + "p=re.compile('a')\n"
                + f"print(p.{method}({arguments}))\n")
        sources[f"len_bigint_{profile}"] = prefix + "xs=[1,2,3]\nprint(len(n))\n"
        for builtin in ("exit", "quit"):
            sources[f"{builtin}_bigint_{profile}"] = prefix + f"{builtin}(n)\n"
    sources = {name: text + 'print("after")\n' for name, text in sources.items()}
    successes = {
        "equal_known": "print(9223372036854775808==9223372036854775808.0,9223372036854775808.0==9223372036854775808,9223372036854775808!=9223372036854775808.0)\nn=9223372036854775808\nprint(n==9223372036854775808.0,9223372036854775808.0==n,n!=9223372036854775808.0)\nprint(n==9223372036854775809,n==9223372036854775808)\n",
        "method_values": f"n={n}\nxs=[]\nxs.append(n)\nxs.insert(0,n)\nprint(xs,xs.count(n),xs.index(n))\nxs.remove(n)\nprint(xs,xs.pop())\n",
        "user_method_values": f"class C:\n    def insert(self,i,v):\n        return i+v\n    def expandtabs(self,n):\n        return n\ndef f(x,n):\n    return x.expandtabs(n)\nc=C()\nprint(c.insert({n},2),f(c,{n}))\n",
    }
    for profile, integer in (("known", n), ("dynamic", "dynamic(1)")):
        prefix = (setup if profile == "dynamic" else "") + f"n={integer}\n"
        successes[f"render_str_{profile}"] = prefix + "print(str(n))\n"
        successes[f"render_fstring_{profile}"] = prefix + "print(f'{n}')\n"
    # Integer // and % now have exact native implementations; preserve the
    # old dynamic probes as positive CPython checks instead of dropping them.
    for name in ("binary_1", "binary_2"):
        successes[name] = sources.pop(name)
    sources.update(successes)
    # Bounds on these two methods are already outside the compiler's subset,
    # even with small ints (confirmed with the preserved baseline). Keep the
    # exact named compile refusals separate from exercised runtime guards.
    compile_refusals = {
        "method_startswith": b"str.startswith() expects 1 argument(s)",
        "method_endswith": b"str.endswith() expects 1 argument(s)",
    }
    if options.case:
        missing = set(options.case) - sources.keys()
        if missing:
            parser.error(f"unknown cases: {sorted(missing)}")
        sources = {name: sources[name] for name in options.case}
    modes = list(itertools.product(("bytecode", "source-only"), ("archive", "bitcode"), (True, False))) if options.matrix else [("bytecode", "archive", True)]
    results = []
    for frontend, linkage, optimized in modes:
        mode = f"{frontend}-{linkage}-{'opt' if optimized else 'no-new-opt'}"
        env = {**os.environ, "PYIB_FRONTEND": frontend, "PYIB_PYTHON": sys.executable}
        for key in ("PYIB_NO_BITCODE", "PYIB_JIT_BITCODE", "PYIB_DISABLE_NEW_OPTIMIZATIONS"):
            env.pop(key, None)
        if linkage == "archive":
            env["PYIB_NO_BITCODE"] = "1"
        else:
            env["PYIB_JIT_BITCODE"] = "1"
        if not optimized:
            env["PYIB_DISABLE_NEW_OPTIMIZATIONS"] = "1"
        for name, text in sources.items():
            source = out / (name + ".py")
            source.write_text(text)
            binary = out / (name + "-" + mode)
            compiled = subprocess.run([str(compiler), str(source), str(binary)], env=env, capture_output=True, timeout=90)
            if compiled.returncode:
                accepted = name in compile_refusals and compile_refusals[name] in compiled.stderr
                results.append({"case": name, "mode": mode, "engine": "compile", "passed": accepted,
                                "stderr": compiled.stderr.decode(errors="replace")})
                continue
            try:
                prove_linkage(binary.with_suffix(".ll").read_text(), linkage, name + "-" + mode)
            except AssertionError as error:
                results.append({"case": name, "mode": mode, "engine": "linkage", "passed": False,
                                "stderr": str(error)})
                continue
            expected = subprocess.run([sys.executable, str(source)], capture_output=True, check=True) if name in successes else None
            for engine, command in (("aot", [str(binary)]), ("jit", [str(compiler), "--jit", str(source)])):
                try:
                    actual = subprocess.run(command, env=env, capture_output=True, timeout=10)
                except subprocess.TimeoutExpired:
                    result = {"case": name, "mode": mode, "engine": engine, "passed": False, "stderr": "execution timed out"}
                    results.append(result)
                    print(json.dumps(result), flush=True)
                    continue
                passed = (actual.returncode == 0 and actual.stdout == expected.stdout) if expected is not None else (
                    actual.returncode != 0 and b"bigint" in actual.stderr.lower() and b"after" not in actual.stdout)
                result = {"case": name, "mode": mode, "engine": engine, "passed": passed,
                          "returncode": actual.returncode, "stdout": actual.stdout.decode(errors="replace"),
                          "stderr": actual.stderr.decode(errors="replace")}
                if expected is not None:
                    result["expected"] = expected.stdout.decode()
                results.append(result)
                if not passed:
                    print(json.dumps(result), flush=True)
    expected_program_modes = len(sources) * len(modes)
    assert len({(r["case"], r["mode"]) for r in results}) == expected_program_modes
    report = {"compiler": str(compiler), "checks": len(results),
              "native_checks": sum(r["engine"] in ("aot", "jit") for r in results),
              "compile_refusals": sum(r["engine"] == "compile" and r["passed"] for r in results),
              "expected_program_modes": expected_program_modes,
              "failed": sum(not r["passed"] for r in results), "results": results}
    if options.report:
        options.report.parent.mkdir(parents=True, exist_ok=True)
        options.report.write_text(json.dumps(report, indent=2) + "\n")
    print(f'{report["native_checks"]} native BigInt compiler checks, '
          f'{report["compile_refusals"]} expected compile refusals; {report["failed"]} failed')
    return bool(report["failed"])


if __name__ == "__main__":
    raise SystemExit(main())
