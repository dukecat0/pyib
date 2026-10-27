#!/usr/bin/env python3
"""Actual Pyib C primitives vs Goose runtime component experiments.

Native/LTO builds share a driver and existing C runtime. A generated collect.c
copy adds one batched native-root visitor call; tracked collector code is never
changed. Build, CPython oracles, semantic checks and allocation-count runs finish
before randomized fresh-process timing/RSS samples. No Python runtime dispatch
or production compiler path is replaced by these component prototypes.
"""
from __future__ import annotations
import argparse
from array import array
import csv
import gc
import hashlib
import io
import json
import os
from pathlib import Path
import platform
import random
import statistics
import struct
import subprocess
import time
import weakref

ROOT = Path(__file__).resolve().parent.parent
REVISION = 'a108677d300cb0e8bbb842c35a353abe67a20c6c'
BASIS, PRIME, MASK = 14695981039346656037, 1099511628211, (1 << 64) - 1
WORDS = ['alpha', 'b,c', 'quote"x', 'line\nend', '\r', 'é🙂', '', 'nul\0end']

def run(cmd, **kwargs):
    env = dict(kwargs.pop("env", None) or os.environ)
    env.pop("PYIB_GC_STRESS", None)
    result = subprocess.run(list(map(str, cmd)), capture_output=True, env=env, **kwargs)
    if result.returncode:
        raise RuntimeError(f'{cmd}: {result.returncode}\n{result.stdout.decode(errors="replace")}\n{result.stderr.decode(errors="replace")}')
    return result

def source_key(path):
    return str(path.relative_to(ROOT)) if path.is_relative_to(ROOT) else str(path)

def sha(path): return hashlib.sha256(Path(path).read_bytes()).hexdigest()
def fnv(data, h=BASIS):
    for b in data: h = ((h ^ b) * PRIME) & MASK
    return h

def scalar(i, kind):
    if kind == 'ints': return i
    k = i % 10
    return None if k < 5 else False if k == 5 else True if k == 6 else i if k == 7 else i + .25 if k == 8 else -i

def value_parts(value):
    if value is None: return 10, 0
    if isinstance(value, str): return 4, fnv(value.encode())
    tag = 1 if isinstance(value, bool) else 18 if isinstance(value, int) else 0
    return tag, struct.unpack('<Q', struct.pack('<d', float(value)))[0]

def oracle(family, n, passes, fixture=0):
    if family in ('join', 'csv'):
        count = n if family == 'join' else 12
        fields = [] if fixture == 1 else [''] if fixture == 2 else [None] if fixture == 3 else [WORDS[i % 8] for i in range(count)]
        if fixture == 0 and fields: fields[-1] = None if family == 'csv' else ''
        if family == 'join':
            data = '|é|'.join(fields).encode(); h = BASIS
            for _ in range(passes): h = fnv(data, h)
            return {'digest': f'{h:016x}', 'length': len(data)}, data
        out = io.StringIO(newline=''); csv.writer(out).writerow(fields)
        data = out.getvalue().encode() * n
        return {'digest': f'{fnv(data):016x}', 'length': len(data)}, data
    strings = family in ('refs', 'owned_text', 'owned_roundtrip')
    values = [f'item{i:012d}' for i in range(n)] if strings else [scalar(i, family) for i in range(n)]
    if family == 'filter': values = [v * 3 + 1 for v in values if type(v) is int]
    tags = bytearray(); words = array('Q')
    for value in values:
        tag, word = value_parts(value); tags.append(tag); words.append(word)
    del values
    h = BASIS; count = len(tags)
    for _ in range(passes):
        for i in range(count):
            k = (i * 7919) % count if family == 'indexed' else i
            h = ((((h ^ tags[k]) * PRIME) & MASK) ^ words[k]) * PRIME & MASK
    return {'digest': f'{h:016x}', 'length': n}, None

def write_json(path, data):
    temp = path.with_suffix(path.suffix + '.tmp')
    temp.write_text(json.dumps(data, indent=2) + '\n'); temp.replace(path)

def stats(values):
    q1, _, q3 = statistics.quantiles(values, n=4, method='inclusive')
    return {'median': statistics.median(values), 'q1': q1, 'q3': q3, 'samples': values}

class Experiment:
    def __init__(self, args):
        self.args = args; self.build = args.output.parent / 'goose-runtime-build'
        self.build.mkdir(parents=True, exist_ok=True)
        self.goose = Path(os.environ['PYIB_GOOSE']).resolve()
        self.prefix = Path(os.environ.get('PYIB_GOOSE_PREFIX', self.goose.parent.parent))
        self.clang = Path(os.environ['LLVM_SYS_221_PREFIX']) / 'bin/clang'
        self.binary = self.build / 'runtime'; self.count_binary = self.build / 'runtime-counts'
        self.monitor = self.build / 'rss-monitor'; self.commands = []
        self.cases = {
            'mixed': (args.elements, args.passes, ['c', 'goose', 'packed_c'], 0),
            'ints': (args.elements, args.passes, ['c', 'goose', 'packed_c'], 0),
            'indexed': (args.elements, args.passes, ['c', 'goose', 'packed_c'], 0),
            'filter': (args.elements, args.passes, ['c', 'goose', 'packed_c'], 0),
            'refs': (args.references, args.passes, ['c', 'goose_pins', 'goose', 'packed_c'], 0),
            'owned_text': (args.references, args.passes, ['c', 'goose', 'packed_c'], 0),
            'owned_roundtrip': (args.references, args.passes, ['c', 'goose', 'packed_c'], 0),
            'join': (args.join_parts, args.join_repeats, ['c', 'goose_owned', 'goose_direct'], 4),
            'csv': (args.csv_rows, 1, ['c', 'goose', 'goose_reuse', 'c_reuse'], 0),
        }
        if args.filter: self.cases = {k:v for k,v in self.cases.items() if args.filter in k}
        if not self.cases: raise ValueError('filter selects no workloads')
        self.samples = []; self.expected = {}; self.checks = []; self.sanitized = None
    def build_all(self):
        inputs = [ROOT/'benchmarks/bench_goose_runtime.py', *sorted((ROOT/'benchmarks/goose_runtime').glob('*.*')), *sorted((ROOT/'runtime').glob('*.c')), *sorted((ROOT/'runtime').glob('*.h')), *sorted((ROOT/'runtime').glob('*.def'))]
        before_build = {source_key(p):sha(p) for p in inputs}
        if run(['git', '-C', self.prefix/'goose', 'rev-parse', 'HEAD']).stdout.decode().strip() != REVISION:
            raise RuntimeError('unexpected Goose revision')
        if run(['git', '-C', self.prefix/'goose', 'status', '--porcelain']).stdout.strip():
            raise RuntimeError('Goose checkout must be clean')
        kernel = self.build/'kernels.c'; header = self.build/'kernels.h'
        self.commands.append([str(self.goose), '-q', '--standalone', '--stack-reserve', '512M', '--header', str(header), '-o', str(kernel), str(ROOT/'benchmarks/goose_runtime/kernels.goose')])
        run(self.commands[-1])
        original = (ROOT/'runtime/collect.c').read_text(); needle = 'static void mark_roots(PyibMarks *marks) {'
        if original.count(needle) != 1: raise RuntimeError('collector hook anchor changed')
        hooked = original.replace(needle, 'extern void bench_trace_roots(void (*visit)(void *,double,int32_t),void *context);\n' + needle + '\n    bench_trace_roots(mark_retained,marks);')
        collect = self.build/'collect_hook.c'; collect.write_text(hooked)
        sources = [ROOT/'benchmarks/goose_runtime/driver.c', kernel, collect] + [p for p in sorted((ROOT/'runtime').glob('*.c')) if p.name != 'collect.c']
        common = [str(self.clang), '-O2', '-flto', '-I', str(ROOT/'runtime'), '-I', str(self.build)]
        self.commands.append([*common, *map(str, sources), '-lm', '-ldl', '-pthread', '-o', str(self.binary)])
        run(self.commands[-1])
        wraps = [f'-Wl,--wrap={name}' for name in ['malloc','calloc','realloc','free','mmap','munmap']]
        self.commands.append([*common, '-DTRACK_ALLOC', *map(str, sources), str(ROOT/'benchmarks/goose_runtime/alloc.c'), *wraps, '-lm','-ldl','-pthread','-o',str(self.count_binary)])
        run(self.commands[-1])
        self.commands.append([str(self.clang),'-O2',str(ROOT/'benchmarks/goose_memory/rss_limit.c'),'-o',str(self.monitor)])
        run(self.commands[-1])
        if self.args.sanitize:
            self.sanitized = self.build/'runtime-sanitize'
            self.commands.append(['gcc','-O1','-g','-fsanitize=address,undefined','-fno-omit-frame-pointer','-I',str(ROOT/'runtime'),'-I',str(self.build),*map(str,sources),'-lm','-ldl','-pthread','-o',str(self.sanitized)])
            run(self.commands[-1])
        self.sources = sorted({*sources, ROOT/'benchmarks/bench_goose_runtime.py', ROOT/'benchmarks/goose_runtime/kernels.goose', ROOT/'benchmarks/goose_runtime/alloc.c', ROOT/'benchmarks/goose_memory/rss_limit.c', ROOT/'runtime/collect.c', *list((ROOT/'runtime').glob('*.h')), *list((ROOT/'runtime').glob('*.def'))})
        assert before_build == {source_key(p):sha(p) for p in inputs}, 'source changed during build'
        self.source_hashes = {source_key(p):sha(p) for p in self.sources}
        self.binary_hashes = {str(p):sha(p) for p in [self.binary,self.count_binary,self.monitor,self.goose,*([self.sanitized] if self.sanitized else [])]}
    def command(self, family, mode, n, passes, fixture, binary=None):
        output = self.build/f'{family}-{mode}.out'
        return [str(binary or self.binary),family,mode,str(n),str(passes),str(output),str(fixture)], output
    def checked(self, family, mode, n, passes, fixture, binary=None, expected=None, data=None):
        command, output = self.command(family,mode,n,passes,fixture,binary)
        env = {**os.environ,"ASAN_OPTIONS":"detect_leaks=0:abort_on_error=1","UBSAN_OPTIONS":"halt_on_error=1:print_stacktrace=1"} if binary == self.sanitized and self.sanitized else None
        result = run(command,timeout=60,env=env)
        if result.stderr: raise RuntimeError(result.stderr.decode())
        row = json.loads(result.stdout)
        expected = expected or oracle(family,n,passes,fixture)[0]
        if any(row[key] != value for key,value in expected.items()): raise RuntimeError((command,row,expected))
        if data is not None and output.read_bytes() != data: raise RuntimeError(f'byte mismatch: {command}')
        return row
    def correctness(self):
        result = json.loads(run([self.binary,'selftest']).stdout)
        assert result == {'selftest':True}; self.checks.append('C/Goose/packed-C GC roots, shared child, alias mutation, cycles and post-release collection; Goose float bits/tags')
        # Independently check that the same alias/cycle scenario has the
        # asserted Python behavior. Weakref-capable list subclass observes GC.
        class Child(list): pass
        child = Child(); child.append(child); batch = [child,child]; weak = weakref.ref(child)
        assert batch[0] is batch[1] and batch[0][0] is child
        batch[0].append(42); assert len(batch[1]) == 2
        del child; batch.clear(); gc.collect(); assert weak() is None
        for family, (_,_,modes,fixture) in self.cases.items():
            if family in ('join','csv'):
                sizes = [(0,1),(1,2),(3,3),(17,4)] if family == 'join' else [(3,1),(3,2),(3,3),(5,0),(5,4)]
                # Join's fixture 3 intentionally represents None (invalid join),
                # so replace it with the ordinary all-string fixture.
                if family == 'join': sizes = [(0,4),(1,2),(8,4),(17,0)]
                for n,f in sizes:
                    passes = 2 if family == 'join' else 1
                    expected,data = oracle(family,n,passes,f)
                    for mode in modes: self.checked(family,mode,n,passes,f,expected=expected,data=data)
            else:
                for n in [0,1,9,10,11,103]:
                    expected,_ = oracle(family,n,2)
                    for mode in modes: self.checked(family,mode,n,2,0,expected=expected)
            self.checks.append(f'{family}: all variants match CPython edge-case oracle')
        if self.sanitized:
            env={**os.environ,'ASAN_OPTIONS':'detect_leaks=0:abort_on_error=1','UBSAN_OPTIONS':'halt_on_error=1:print_stacktrace=1'}
            assert json.loads(run([self.sanitized,'selftest'],env=env).stdout)=={'selftest':True}
            for family,(_,_,modes,fixture) in self.cases.items():
                for n in (0,11):
                    expected,data=oracle(family,n,2,fixture)
                    for mode in modes:self.checked(family,mode,n,2,fixture,self.sanitized,expected,data)
            self.checks.append('ASan/UBSan: ownership/alias/cycle tests and all variant families at empty/11-element inputs; leak checks disabled for process-lifetime tables')
        self.counts = {}
        shared = {}
        for family,(n,passes,modes,fixture) in self.cases.items():
            print(f'CPython oracle: {family} ({n:,}, passes={passes})',flush=True)
            key=('refs' if family.startswith('owned_') else family,n,passes,fixture)
            if key not in shared: shared[key] = oracle(family,n,passes,fixture)[0]
            self.expected[family] = shared[key]
            for mode in modes:
                self.counts[f'{family}/{mode}'] = self.checked(family,mode,n,passes,fixture,self.count_binary,self.expected[family])
    def measure(self):
        rng = random.Random(27027)
        jobs = [(family,mode) for family,(_,_,modes,_) in self.cases.items() for mode in modes]
        print(f'All builds/oracles/checks complete; measuring {len(jobs)} variants.',flush=True)
        for iteration in range(self.args.warmup+self.args.runs):
            order=jobs.copy();rng.shuffle(order)
            for family,mode in order:
                n,passes,_,fixture=self.cases[family]
                command,_=self.command(family,mode,n,passes,fixture)
                result=run([self.monitor,1048576,60,*command],timeout=70)
                marker=b'PYIB_RSS_RESULT '
                if not result.stderr.startswith(marker): raise RuntimeError(result.stderr.decode())
                metric=json.loads(result.stderr[len(marker):]);row=json.loads(result.stdout)
                if metric['status']!='ok' or metric['exit_code']!=0 or metric['signal']!=0:raise RuntimeError((command,metric))
                if any(row[k]!=v for k,v in self.expected[family].items()):raise RuntimeError((command,row,self.expected[family]))
                self.samples.append({'family':family,'mode':mode,'iteration':iteration,'warmup':iteration<self.args.warmup,**metric,**row})
                write_json(self.args.output.with_suffix('.samples.json'),self.samples)
            print(f'Completed round {iteration+1}/{self.args.warmup+self.args.runs}',flush=True)
        # Fail if the sources or binaries changed during the experiment.
        assert self.source_hashes=={source_key(p):sha(p) for p in self.sources}
        assert all(sha(p)==h for p,h in self.binary_hashes.items())
    def report(self):
        results={}
        print(f'{"family / variant":31} {"op ms":>10} {"wall ms":>10} {"RSS MiB":>10} {"alloc req":>10}',flush=True)
        for family,(_,_,modes,_) in self.cases.items():
            results[family]={}
            for mode in modes:
                samples=[r for r in self.samples if r['family']==family and r['mode']==mode and not r['warmup']]
                count=self.counts[f'{family}/{mode}']
                row={'operation_ms':stats([s['operation_ns']/1e6 for s in samples]),'wall_ms':stats([s['wall_ms'] for s in samples]),'peak_rss_mib':stats([s['peak_rss_kib']/1024 for s in samples]),'container_buffer_bytes':count['storage_bytes'],'allocation_run':count}
                results[family][mode]=row
                a=count['alloc_calls'];requests=a['malloc']+a['calloc']+a['realloc']
                print(f'{family+" / "+mode:31} {row["operation_ms"]["median"]:10.3f} {row["wall_ms"]["median"]:10.3f} {row["peak_rss_mib"]["median"]:10.2f} {requests:10}',flush=True)
        cpu=next((s.split(':',1)[1].strip()for s in Path('/proc/cpuinfo').read_text().splitlines()if s.startswith('model name')),None)
        return {'methodology':__doc__,'platform':platform.platform(),'cpu':cpu,'python':platform.python_version(),'clang':run([self.clang,'--version']).stdout.decode(),'goose_version':run([self.goose,'version']).stdout.decode(),'goose_revision':REVISION,'sanitizer_compiler':run(['gcc','--version']).stdout.decode() if self.sanitized else None,'gc_stress':False,'config':vars(self.args)|{'output':str(self.args.output)},'commands':self.commands,'source_sha256':self.source_hashes,'binary_sha256':self.binary_hashes,'checks':self.checks,'expected':self.expected,'results':results,'samples':self.samples,'allocation_scope':'Separate untimed wrapped executable: direct malloc/calloc/realloc/free/mmap/munmap calls from linked code. Includes initialization, construction and cleanup; excludes libc internal allocations and Goose arena suballocations. Container-buffer bytes exclude native string/object tables, allocator slack and pins stored in the C collector; RSS includes them.'}

def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('--runs',type=int,default=9);p.add_argument('--warmup',type=int,default=2)
    p.add_argument('--elements',type=int,default=2000000);p.add_argument('--references',type=int,default=200000);p.add_argument('--passes',type=int,default=4)
    p.add_argument('--join-parts',type=int,default=8192);p.add_argument('--join-repeats',type=int,default=100);p.add_argument('--csv-rows',type=int,default=50000)
    p.add_argument('--sanitize',action='store_true',help='run separate GCC ASan/UBSan checks before measurement');p.add_argument('--filter',default='');p.add_argument('--output',type=Path,default=ROOT/'tests/.bench_artifacts/goose-runtime.json')
    args=p.parse_args();args.output=args.output.resolve()
    if args.runs<3 or args.warmup<0 or not 1<=args.passes<=1000 or not 1<=args.join_repeats<=1000 or any(not 1<=n<=8000000 for n in [args.elements,args.references,args.join_parts,args.csv_rows]):p.error('invalid bounds')
    exp=Experiment(args);exp.build_all();exp.correctness();exp.measure();write_json(args.output,exp.report())
    print(f'Report: {args.output}',flush=True)

if __name__=='__main__':main()
