#!/usr/bin/env python3
"""Check the actual production sanitizer archive, not a standalone test build.

Build with PYIB_SANITIZE=1 cargo build --release, preserve that compiler, and
restore the normal build. Then run this with --pyib /path/to/sanitized/pyib.
This does not rebuild or replace the user's current compiler.
"""
import argparse
import hashlib
import json
import os
from pathlib import Path
import subprocess
import sys


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--pyib', type=Path, required=True)
    args = parser.parse_args()
    root = Path(__file__).resolve().parents[2]
    compiler = args.pyib.resolve(strict=True)
    source = root/'tests/cases/sort_simd_numeric.py'
    out = root/'tests/.pyib_artifacts/sort_simd/production-sanitized'
    out.mkdir(parents=True, exist_ok=True)
    env = dict(os.environ, PYIB_PYTHON=sys.executable, PYIB_FRONTEND='bytecode',
               PYIB_CLANG='clang-22', TMPDIR=str(out), PYIB_NO_BITCODE='1')
    env.pop('PYIB_JIT_BITCODE', None)
    env.setdefault('ASAN_OPTIONS', 'detect_leaks=0')
    env.setdefault('UBSAN_OPTIONS', 'halt_on_error=1:print_stacktrace=1')
    def run(command, extra=None):
        return subprocess.run([str(x) for x in command], cwd=root,
            env={**env, **(extra or {})}, capture_output=True, timeout=120)
    # Refuse a normal compiler: instrumenting a test driver alone would not
    # exercise the production native object's diagnostic/link requirements.
    probe = run([compiler, '--jit', source])
    if b'JIT is unavailable in a PYIB_SANITIZE=1 build' not in probe.stderr:
        raise AssertionError('provide an actual PYIB_SANITIZE=1 compiler')
    expected = run([sys.executable, source])
    assert expected.returncode == 0, expected.stderr
    binary = out/'numeric-sort'
    built = run([compiler, source, binary])
    (out/'compile.log').write_bytes(built.stdout+built.stderr)
    assert built.returncode == 0, built.stderr.decode(errors='replace')
    rows = []
    for mode in ('auto', 'off', 'avx2'):
        for gc in ('0', '1'):
            got = run([binary], {'PYIB_SORT_SIMD': mode, 'PYIB_GC_STRESS': gc})
            assert (got.returncode,got.stdout,got.stderr) == (0,expected.stdout,expected.stderr), (mode,gc,got.returncode,got.stderr[:3000])
            rows.append(dict(mode=mode,gc=gc))
    sha = lambda p: hashlib.sha256(p.read_bytes()).hexdigest()
    report = dict(status='complete', checks=len(rows), rows=rows,
                  compiler=str(compiler),compiler_sha256=sha(compiler),binary_sha256=sha(binary),
                  source_sha256=sha(source))
    (out/'results.json').write_text(json.dumps(report,indent=2)+'\n')
    print(f'Production sanitized archive: {len(rows)} AOT/dispatch/GC checks passed')


if __name__ == '__main__':
    main()
