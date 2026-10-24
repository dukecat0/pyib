#!/usr/bin/env python3
"""Measure guarded production list.sort through two preserved pyib compilers.

Times only sorting prebuilt list banks, including dispatch/scans/allocations.
Each sample is a fresh native executable process; generation/copying, validation
and launch are excluded by the in-program monotonic timer. Validation checks
all elements for order and a deterministic fingerprint, not cryptographic proof.
"""
import argparse
import hashlib
import json
import os
from pathlib import Path
import random
import statistics
import subprocess
import sys
import time

ROOT = Path(__file__).resolve().parents[2]
DISTRIBUTIONS = ('random_int', 'random_float', 'duplicates32', 'sorted', 'reversed', 'nearly_sorted')


def values(n, kind):
    state = 491953
    result = []
    for i in range(n):
        state = (state * 1664525 + 1013904223) % 2147483648
        v = state - 1073741824
        if kind == 'random_float': v /= 128.0
        elif kind == 'duplicates32': v = (state // 65536) % 32
        elif kind in ('sorted', 'nearly_sorted'): v = i
        elif kind == 'reversed': v = n - i
        result.append(v)
    if kind == 'nearly_sorted':
        for i in range(0, n-1, 97): result[i], result[i+1] = result[i+1], result[i]
    return result


def fingerprint(items):
    h = 0
    for v in items: h = (h * 131 + int(v * 128)) % 1000000007
    return h


def source(n, kind, batch):
    expr = {'random_float': '(state - 1073741824) / 128.0', 'duplicates32': '(state // 65536) % 32',
            'sorted': 'i', 'nearly_sorted': 'i', 'reversed': f'{n} - i'}.get(kind, 'state - 1073741824')
    swap = f'for i in range(0, {n}-1, 97):\n    temp = original[i]\n    original[i] = original[i+1]\n    original[i+1] = temp\n' if kind == 'nearly_sorted' else ''
    return f'''import time
original = []
state = 491953
for i in range({n}):
    state = (state * 1664525 + 1013904223) % 2147483648
    original.append({expr})
{swap}bank = []
for i in range({batch}):
    bank.append(list(original))
start = time.perf_counter()
for current in bank:
    current.sort()
elapsed = time.perf_counter() - start
print(elapsed / {batch})
for current in bank:
    h = 0
    for i in range({n}):
        if i > 0 and current[i-1] > current[i]:
            raise ValueError('unsorted result')
        h = (h * 131 + int(current[i] * 128)) % 1000000007
    print(h)
'''


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('--before-compiler', type=Path, required=True)
    p.add_argument('--after-compiler', type=Path, default=ROOT/'target/release/pyib')
    p.add_argument('--runs', type=int, default=7)
    p.add_argument('--sizes', default='4096,100000,1000000')
    p.add_argument('--distributions', default=','.join(DISTRIBUTIONS))
    p.add_argument('--cpu', type=int, default=2)
    p.add_argument('--output', type=Path, default=ROOT/'tests/.bench_artifacts/sort-integration/timings.json')
    a = p.parse_args()
    sizes = [int(n) for n in a.sizes.split(',')]
    kinds = a.distributions.split(',')
    if a.runs < 3 or not sizes or any(n < 2 or n > 10000000 for n in sizes) or not kinds or any(k not in DISTRIBUTIONS for k in kinds):
        p.error('need >=3 runs, lengths 2..10000000 and known distributions')
    if len(set(sizes)) != len(sizes) or len(set(kinds)) != len(kinds): p.error('duplicate workload')
    compilers = {k: v.resolve() for k,v in [('before', a.before_compiler), ('after', a.after_compiler)]}
    if any(not v.is_file() for v in compilers.values()): p.error('compiler does not exist')
    if sys.platform != 'linux' or a.cpu not in os.sched_getaffinity(0): p.error('requires Linux/WSL and an available logical CPU')
    env = dict(os.environ)
    for k in ('PYIB_NO_BITCODE', 'PYIB_JIT_BITCODE', 'PYIB_GC_STRESS', 'PYIB_NO_OPT', 'PYIB_SANITIZE', 'PYIB_EMIT_IR'): env.pop(k, None)
    env.update(PYIB_FRONTEND='bytecode', PYIB_PYTHON=sys.executable, PYIB_SORT_SIMD='auto', PYIB_CLANG='clang-22')
    output = a.output.resolve()
    output.parent.mkdir(parents=True, exist_ok=True)
    work = output.parent / ('build-'+str(time.time_ns()))
    work.mkdir()
    sha = lambda path: hashlib.sha256(path.read_bytes()).hexdigest()
    result = dict(status='running', runs=a.runs, cpu=a.cpu, boundary=__doc__, compiler_hashes={k:sha(v) for k,v in compilers.items()}, rows=[])
    result['git_head'] = subprocess.check_output(['git','rev-parse','HEAD'],cwd=ROOT,text=True).strip()
    result['cpu_info'] = subprocess.check_output(['lscpu'],text=True)
    result['clang_version'] = subprocess.check_output(['clang-22','--version'],text=True)
    result['git_status'] = subprocess.check_output(['git','status','--short'],cwd=ROOT,text=True)
    result['source_hashes'] = {str(f.relative_to(ROOT)):sha(f) for folder in ('runtime','src','third_party/highway') for f in (ROOT/folder).rglob('*') if f.is_file()}
    result['source_hashes']['build.rs'] = sha(ROOT/'build.rs')
    result['source_hashes']['benchmarks/sort/integration.py'] = sha(Path(__file__).resolve())
    jobs = []
    for n in sizes:
        batch = max(4,min(256,4000000//n))
        for kind in kinds:
            script = work/f'{n}-{kind}.py'
            script.write_text(source(n,kind,batch))
            expected = fingerprint(sorted(values(n,kind)))
            binaries = {}
            for variant,compiler in compilers.items():
                binary = work/f'{n}-{kind}-{variant}'
                command = [str(compiler),str(script),str(binary)]
                built = subprocess.run(command,env=env,cwd=ROOT,capture_output=True,timeout=180)
                (work/f'{binary.name}.compile.log').write_bytes(built.stdout+built.stderr)
                if built.returncode: raise RuntimeError((command,built.stderr.decode(errors='replace')))
                binaries[variant] = binary
            jobs.append((n,kind,batch,expected,binaries))
    rng = random.Random(71943)
    for n,kind,batch,expected,binaries in jobs:
        samples = {k:[] for k in compilers}
        for repetition in range(a.runs+1):
            order = list(compilers); rng.shuffle(order)
            for variant in order:
                got = subprocess.run(['taskset','-c',str(a.cpu),str(binaries[variant])],env=env,cwd=ROOT,capture_output=True,timeout=120,check=True)
                lines = got.stdout.decode().splitlines()
                if len(lines)!=batch+1 or [int(x) for x in lines[1:]] != [expected]*batch or got.stderr:
                    raise AssertionError((n,kind,variant,got.stdout[:300],got.stderr))
                seconds = float(lines[0])
                if not 0 < seconds < 120: raise AssertionError(seconds)
                if repetition: samples[variant].append(seconds)
        medians = {k:statistics.median(v) for k,v in samples.items()}
        row = dict(length=n,distribution=kind,batch=batch,samples=samples,median_seconds=medians,speedup=medians['before']/medians['after'],binary_hashes={k:sha(v) for k,v in binaries.items()})
        result['rows'].append(row)
        output.write_text(json.dumps(result,indent=2)+'\n')
        print(n,kind,'before_ms',round(medians['before']*1000,4),'after_ms',round(medians['after']*1000,4),'speedup',round(row['speedup'],2),flush=True)
    assert len(result['rows']) == len(sizes)*len(kinds)
    assert result['compiler_hashes'] == {k:sha(v) for k,v in compilers.items()}
    assert result['source_hashes'] == {name:sha(ROOT/name) for name in result['source_hashes']}
    result['status']='complete'
    output.write_text(json.dumps(result,indent=2)+'\n')
    print(output)


if __name__ == '__main__': main()
