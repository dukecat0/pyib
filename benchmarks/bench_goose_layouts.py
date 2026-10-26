#!/usr/bin/env python3
"""Probe Goose's compact records and trees using pinned upstream workloads.

Whole-process native AOT time and per-process peak RSS, including generation,
construction, traversal and teardown. Code is built before measurements.
Goose fixed/variable records share a checksum with heap, inline, and byte-packed
Rust controls. Inputs are explicitly normalized; upstream defaults differ.
This is a representation study, not a Pyib performance measurement.
"""
from __future__ import annotations
import argparse
import hashlib
import json
import os
from pathlib import Path
import platform
import random
import shutil
import statistics
import subprocess

ROOT = Path(__file__).resolve().parent.parent
REVISION = "a108677d300cb0e8bbb842c35a353abe67a20c6c"

def sha(path): return hashlib.sha256(Path(path).read_bytes()).hexdigest()
def run(command):
    result = subprocess.run(list(map(str, command)), capture_output=True, text=True)
    if result.returncode: raise RuntimeError(f"{command}:\n{result.stdout}\n{result.stderr}")
    return result.stdout.strip()

def measure(binary, monitor):
    # The native monitor forks from its small post-exec address space. Direct
    # wait4 on Python's posix_spawn child included an inherited RSS floor here.
    result = subprocess.run([str(monitor), str(binary)], capture_output=True)
    if result.returncode: raise RuntimeError((str(binary), result.returncode, result.stdout, result.stderr))
    sample = json.loads(result.stderr)
    return sample, result.stdout

def stats(values):
    q = statistics.quantiles(values, n=4, method="inclusive")
    return {"median":statistics.median(values), "q1":q[0], "q3":q[2], "samples":values}

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--runs", type=int, default=9)
    parser.add_argument("--records", type=int, default=1000000)
    parser.add_argument("--depth", type=int, default=20)
    parser.add_argument("--upstream", type=Path, default=Path(os.environ.get('PYIB_GOOSE_PREFIX', ROOT/'target/goose'))/'goose')
    parser.add_argument("--output", type=Path, default=ROOT/'tests/.bench_artifacts/goose-layouts.json')
    args = parser.parse_args()
    if args.runs < 3 or args.records < 1 or not 1 <= args.depth <= 22: parser.error("invalid counts")
    upstream = args.upstream.resolve()
    if run(['git', '-C', upstream, 'rev-parse', 'HEAD']) != REVISION: parser.error("unexpected Goose revision")
    if run(['git', '-C', upstream, 'status', '--porcelain']): parser.error("upstream checkout must be clean")
    goose = Path(os.environ['PYIB_GOOSE']).resolve()
    clang = Path(os.environ['LLVM_SYS_221_PREFIX'])/'bin/clang'
    args.output.parent.mkdir(parents=True, exist_ok=True)
    build = args.output.parent/'goose-layouts-build'
    build.mkdir(exist_ok=True)
    # Copy input dependencies rather than changing the pinned checkout.
    for path in (upstream/'bench/goose').glob('*.goose'): shutil.copyfile(path, build/path.name)
    shutil.copyfile(upstream/'bench/rust/bench.rs', build/'bench.rs')
    import re
    def normalized(path, value):
        text = path.read_text()
        text, count = re.subn(r'(=\s*)[0-9]+(;\s*// BENCH_N)', lambda m:f'{m[1]}{value}{m[2]}', text)
        if count != 1: raise RuntimeError(f'BENCH_N marker missing: {path}')
        return text
    inputs = {
        'records_rust_heap': normalized(upstream/'bench/rust/records.rs', args.records),
        'records_rust_packed': normalized(ROOT/'benchmarks/goose_layouts/records_packed.rs', args.records),
        'interp_rust_arena': normalized(upstream/'bench/rust/interp_arena.rs', args.depth),
        'records_goose_fixed': normalized(upstream/'bench/goose/records_fixed.goose', args.records),
        'records_goose_variable': normalized(upstream/'bench/goose/records_var.goose', args.records),
        'interp_goose_variable': normalized(upstream/'bench/goose/interp.goose', args.depth),
    }
    inline = inputs['records_rust_heap'].replace('text: String', 'text: Text').replace('-> String', '-> Text').replace('String::new()', 'Text::new()')
    inline = inline.replace('let mut log: Vec<Event> = Vec::new();', 'let mut log: Vec<Event> = Vec::with_capacity(N as usize);')
    inline += '''
struct Text { data: [u8; 15], used: u8 }
impl Text {
 fn new() -> Self { Self { data:[0;15], used:0 } }
 fn push(&mut self, ch: char) { self.data[self.used as usize] = ch as u8; self.used += 1; }
 fn len(&self) -> usize { self.used as usize }
 fn as_bytes(&self) -> &[u8] { &self.data[..self.used as usize] }
}
'''
    inputs['records_rust_inline'] = inline
    binaries = {}
    for name, source in inputs.items():
        is_goose = 'goose' in name
        path = build/(name + ('.goose' if is_goose else '.rs'))
        path.write_text(source)
        binary = build/name
        if is_goose:
            c = path.with_suffix('.c')
            run([goose, '-q', '--standalone', '-o', c, path])
            run([clang, '-O3', c, '-lm', '-ldl', '-pthread', '-o', binary])
        else:
            run(['rustc', '--edition', '2021', '-O', '-C', 'codegen-units=1', path, '-o', binary])
        binaries[name] = binary.resolve()
    monitor = (build/'measure').resolve()
    run([clang, '-O2', ROOT/'benchmarks/goose_layouts/measure.c', '-o', monitor])
    print('Built native binaries; measuring checksummed inputs…', flush=True)
    rng = random.Random(0)
    expected = {}
    samples = {name:[] for name in inputs}
    for repetition in range(args.runs + 2):
        names = list(inputs); rng.shuffle(names)
        for name in names:
            sample, output = measure(binaries[name], monitor)
            family = 'records' if name.startswith('records') else 'interp'
            if family in expected and expected[family] != output: raise RuntimeError(f'checksum mismatch: {name}, {output!r}, {expected[family]!r}')
            expected[family] = output
            if repetition >= 2: samples[name].append(sample)
    results = {name:{'wall_ms':stats([s['wall_ms'] for s in values]),
                          'peak_rss_kib':stats([s['peak_rss_kib'] for s in values]),
                          'source_sha256':sha(build/(name + ('.goose' if 'goose' in name else '.rs'))),
                          'binary_sha256':sha(binaries[name])} for name,values in samples.items()}
    report = {'methodology':__doc__, 'platform':platform.platform(), 'runs':args.runs, 'warmup':2,
              'records':args.records,'depth':args.depth,'upstream_revision':REVISION,
              'goose':run([goose,'version']), 'clang':run([clang,'--version']), 'rustc':run(['rustc','--version']),
              'checksums':{k:v.decode() for k,v in expected.items()}, 'results':results,
              'sources':inputs, 'helper_sha256':sha(build/'bench.rs'), 'monitor_source_sha256':sha(ROOT/'benchmarks/goose_layouts/measure.c')}
    args.output.write_text(json.dumps(report, indent=2)+'\n')
    for name, row in results.items(): print(f"{name:27} {row['wall_ms']['median']:9.3f} ms  {row['peak_rss_kib']['median']/1024:8.2f} MiB")
    print(f'Saved {args.output}')

if __name__=='__main__': main()
