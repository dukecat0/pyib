#!/usr/bin/env python3
"""Compare batch capacity under measured Linux RSS budgets, with relaxed timeouts.

This environment cannot delegate a memory cgroup. A native monitor polls VmHWM
and kills over-budget jobs; final wait4 peak RSS also rejects short overshoots.
This is an RSS admission/termination experiment, not a kernel hard RAM limit or
swap-pressure test. Peak RSS includes read/validation/build/traversal/teardown.
Goose virtual reservations are not charged as resident memory.
"""
from __future__ import annotations
import argparse
import hashlib
import json
import os
from pathlib import Path
import platform
import random
import re
import shutil
import statistics
import subprocess
import sys
from bench_goose_layouts import REVISION, run, stats

ROOT=Path(__file__).resolve().parent.parent
TEST='ir_snapshot::tests::memory_worker'
MARK=b'PYIB_RSS_RESULT '

def sha(path):return hashlib.sha256(Path(path).read_bytes()).hexdigest()
def uleb(n):
    out=bytearray()
    while True:
        out.append((n&127)|(128 if n>>7 else 0));n>>=7
        if not n:return bytes(out)

def unframe(image):
    value=0
    for i,b in enumerate(image[:10]):
        value|=(b&127)<<(7*i)
        if not b&128:
            body=image[i+1:]
            if value!=len(body):raise ValueError('bad root image framing')
            return body
    raise ValueError('invalid image prefix')

class Experiment:
    def __init__(self,args):
        self.args=args;self.env=dict(os.environ)
        for k in ['PYIB_TIMINGS','PYIB_EXECUTOR_TIMINGS','PYIB_JIT_EXEC_TIMINGS','PYIB_JIT_OBJECT_CACHE','PYIB_SNAPSHOT_RUNS']:
            self.env.pop(k,None)
        self.build=args.output.parent/'goose-memory-build';self.build.mkdir(parents=True,exist_ok=True)
        self.monitor=(self.build/'rss_limit').resolve();self.clang=Path(os.environ['LLVM_SYS_221_PREFIX'])/'bin/clang'
        self.upstream=args.upstream.resolve();self.goose=Path(os.environ['PYIB_GOOSE']).resolve()
        self.samples=[];self.expected={};self.binary={};self.sources={};self.rng=random.Random(0)
        self.key_hist=None;self.base_body=None;self.datasets={};self.harness=None
    def build_all(self):
        if run(['git','-C',self.upstream,'rev-parse','HEAD'])!=REVISION:raise RuntimeError('Goose revision mismatch')
        if run(['git','-C',self.upstream,'status','--porcelain']):raise RuntimeError('Goose checkout has local changes')
        run([self.clang,'-O2','-Wall','-Wextra','-Werror',ROOT/'benchmarks/goose_memory/rss_limit.c','-o',self.monitor])
        for p in (self.upstream/'bench/goose').glob('*.goose'):shutil.copyfile(p,self.build/p.name)
        shutil.copyfile(self.upstream/'bench/rust/bench.rs',self.build/'bench.rs')
        # Normalize each program to a runtime N; no builds occur during sampling.
        inputs={
            'rust_heap':(self.upstream/'bench/rust/records.rs').read_text(),
            'rust_packed':(ROOT/'benchmarks/goose_layouts/records_packed.rs').read_text(),
            'goose':(self.upstream/'bench/goose/records_var.goose').read_text(),
            'goose_fixed':(self.upstream/'bench/goose/records_fixed.goose').read_text(),
        }
        inline=inputs['rust_heap'].replace('text: String','text: Text').replace('-> String','-> Text').replace('String::new()','Text::new()').replace('let mut log: Vec<Event> = Vec::new();','let mut log: Vec<Event> = Vec::with_capacity(N as usize);')
        inline+='''
struct Text { data:[u8;15], used:u8 }
impl Text {
 fn new()->Self {Self {data:[0;15],used:0}}
 fn push(&mut self,ch:char){self.data[self.used as usize]=ch as u8;self.used+=1;}
 fn len(&self)->usize {self.used as usize}
 fn as_bytes(&self)->&[u8] {&self.data[..self.used as usize]}
}
'''
        inputs['rust_inline']=inline
        for name,text in inputs.items():
            goose=name.startswith('goose')
            text,n=re.subn(r'^\s*(?:let N|const N: i64)\s*=\s*[0-9]+;[^\n]*BENCH_N[^\n]*','',text,flags=re.M)
            if n!=1:raise RuntimeError(f'N marker not found: {name}')
            text=re.sub(r'\bN\b','n',text)
            if goose:
                text='import os;\n'+text
                pre='var digits:u8[>..]=[]; arg(1,digits); var n:i64=0; for c in digits { assert(c >= \'0\' && c <= \'9\'); n=n*10+(c-\'0\'); }'
                text=text.replace('fn main() {','fn main() {\n'+pre,1)
            else:text=text.replace('fn main() {','fn main() {\nlet n:i64=std::env::args().nth(1).unwrap().parse().unwrap();',1)
            path=self.build/(name+('.goose' if goose else '.rs'));path.write_text(text);binary=(self.build/name).resolve()
            if goose:
                c=path.with_suffix('.c');run([self.goose,'-q','--standalone','-o',c,path]);run([self.clang,'-O3',c,'-lm','-ldl','-pthread','-o',binary])
            else:run(['rustc','--edition','2021','-O','-C','codegen-units=1',path,'-o',binary])
            self.binary[('records',name)]=binary;self.sources[name]=text
        reference=self.build/'records_reference.rs';shutil.copyfile(ROOT/'benchmarks/goose_memory/records_reference.rs',reference)
        self.reference=(self.build/'records_reference').resolve();run(['rustc','--edition','2021','-O',reference,'-o',self.reference])
        if not self.args.skip_ir:
            snapshot=self.args.snapshot
            if not snapshot.exists():raise RuntimeError('Generate the IR corpus first: make test-goose-snapshot')
            raw=snapshot.read_bytes()
            if raw[:8]!=b'PYIBSNAP':raise RuntimeError('invalid source snapshot')
            size=int.from_bytes(raw[76:84],'little');index_count=int.from_bytes(raw[84:88],'little');start=96+index_count*4
            if start+size!=len(raw):raise RuntimeError('bad snapshot length')
            checksum=0xcbf29ce484222325
            for byte in raw[96:]:checksum=((checksum^byte)*0x100000001b3)&((1<<64)-1)
            if checksum!=int.from_bytes(raw[88:96],'little'):raise RuntimeError('snapshot checksum mismatch')
            fingerprint=re.search(r'SCHEMA: &str = "([0-9a-f]+)"',(ROOT/'src/snapshot_schema.rs').read_text()).group(1)
            if raw[12:44].hex()!=fingerprint:raise RuntimeError('snapshot schema mismatch')
            self.base_body=unframe(raw[start:]);self.key_hist=[0]*56
            previous=-1
            for i in range(index_count):
                offset=int.from_bytes(raw[96+i*4:100+i*4],'little')
                if offset<=previous or offset>=len(self.base_body):raise RuntimeError('invalid instruction index')
                tag=self.base_body[offset]
                if tag>=len(self.key_hist):raise RuntimeError('invalid instruction tag')
                self.key_hist[tag]+=1;previous=offset
            if not self.base_body or not index_count:raise RuntimeError('IR capacity study needs a nonempty corpus')
            # A larger reservation is private to this memory study. Do not
            # rebuild/replace the normal 64-MiB snapshot library.
            c=self.build/'snapshot.c';header=self.build/'snapshot.h';self.snapshot_lib=(self.build/'libmemory_snapshot.so').resolve()
            run([self.goose,'-q','--standalone','--stack-reserve','512M','--header',header,'-o',c,ROOT/'executor/ir_snapshot.goose'])
            run([self.clang,'-O3','-fPIC','-shared',c,ROOT/'executor/snapshot_observe.c','-I',self.build,'-lm','-ldl','-pthread','-Wl,-z,defs','-o',self.snapshot_lib])
            result=subprocess.run(['cargo','test','--locked','--release','--no-run','--message-format=json'],cwd=ROOT,capture_output=True,text=True)
            if result.returncode:raise RuntimeError(result.stdout+result.stderr)
            binaries=[r['executable']for line in result.stdout.splitlines()if(r:=json.loads(line)).get('reason')=='compiler-artifact' and r.get('executable') and r.get('profile',{}).get('test')]
            if len(binaries)!=1:raise RuntimeError(binaries)
            self.harness=Path(binaries[0]);self.env['PYIB_GOOSE_SNAPSHOT']=str(self.snapshot_lib)
    def dataset(self,n):
        if n not in self.datasets:
            # N means whole replicas of the real 44k-instruction corpus. Each
            # function retains its original contents, rather than fake wide tags.
            path=(self.build/f'ir_{n}.image').resolve();body=self.base_body*n
            path.write_bytes(uleb(len(body))+body);self.datasets[n]=path
        return self.datasets[n]
    def expected_records(self,n):
        if n not in self.expected:self.expected[n]=subprocess.check_output([str(self.reference),str(n)])
        return self.expected[n]
    def sample(self,family,mode,n,budget,phase):
        env=self.env.copy()
        if family=='records':command=[str(self.binary[(family,mode)]),str(n)]
        else:
            env.update(PYIB_MEMORY_IMAGE=str(self.dataset(n)),PYIB_MEMORY_MODE=mode)
            command=[str(self.harness),TEST,'--ignored','--exact','--nocapture','--test-threads=1']
        result=subprocess.run([str(self.monitor),str(budget*1024),str(self.args.timeout),*command],env=env,capture_output=True,timeout=self.args.timeout+10)
        if result.returncode or MARK not in result.stderr:raise RuntimeError((result.returncode,result.stdout,result.stderr))
        diagnostics,metadata=result.stderr.rsplit(MARK,1);row=json.loads(metadata)
        row.update(family=family,mode=mode,input=n,budget_mib=budget,phase=phase)
        if row['status']=='ok':
            if family=='records':
                if result.stdout!=self.expected_records(n):raise RuntimeError(f'bad checksum {mode} {n}: {result.stdout!r}')
            else:
                lines=[line.split(b'PYIB_MEMORY_CHECKSUM ',1)[1] for line in result.stdout.splitlines() if b'PYIB_MEMORY_CHECKSUM 'in line]
                if len(lines)!=1 or json.loads(lines[0])!=[v*n*10 for v in self.key_hist]:raise RuntimeError((mode,n,result.stdout,diagnostics))
            assert row['peak_rss_kib']<=budget*1024
        elif row['status']!='rss_budget':raise RuntimeError((row,result.stdout,diagnostics))
        if diagnostics:row['diagnostics']=diagnostics.decode(errors='replace')
        self.samples.append(row);self.args.output.with_suffix('.samples.json').write_text(json.dumps(self.samples,indent=2)+'\n');return row
    def capacity(self,family,mode,budget):
        step=100000 if family=='records'else 1
        ceiling=self.args.max_records//step if family=='records'else min(128*1024*1024//len(self.base_body),128)
        cache={}
        def fits(n):
            if n not in cache:cache[n]=self.sample(family,mode,n*step,budget,'search')['status']=='ok'
            return cache[n]
        if not fits(0):raise RuntimeError(f'baseline does not fit {budget} MiB: {family}/{mode}')
        lo=0;hi=min(10 if family=='records'else 1,ceiling)
        while fits(hi):
            lo=hi
            if hi==ceiling:break
            hi=min(hi*2,ceiling)
        if lo<ceiling:
            while hi-lo>1:
                mid=(lo+hi)//2
                if fits(mid):lo=mid
                else:hi=mid
        while True:
            confirmed=[self.sample(family,mode,lo*step,budget,'capacity_confirmation')for _ in range(self.args.confirm)]
            if all(s['status']=='ok'for s in confirmed):break
            lo-=1
            if lo<0:raise RuntimeError('unstable baseline')
        next_samples=[] if lo==ceiling else[self.sample(family,mode,(lo+1)*step,budget,'next_input')for _ in range(2)]
        passed=[s for s in confirmed if s['status']=='ok']
        out={'family':family,'mode':mode,'budget_mib':budget,'largest_confirmed_input':lo*step,'step':step,'censored_at_search_ceiling':lo==ceiling,
             'confirmed_runs':len(passed),'peak_rss_mib':max(s['peak_rss_kib']for s in passed)/1024,
             'wall_ms':stats([s['wall_ms']for s in passed]),'next_input_successes':sum(s['status']=='ok'for s in next_samples),'next_input_runs':len(next_samples)}
        print(f"capacity {family:7} {mode:12} {budget:3} MiB: {lo*step:>9}, peak {out['peak_rss_mib']:.2f} MiB, {out['wall_ms']['median']:.1f} ms",flush=True)
        return out

def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('--budgets',type=int,nargs='+',default=[64,128]);p.add_argument('--runs',type=int,default=5);p.add_argument('--confirm',type=int,default=3)
    p.add_argument('--timeout',type=float,default=30);p.add_argument('--max-records',type=int,default=32000000);p.add_argument('--skip-ir',action='store_true')
    p.add_argument('--upstream',type=Path,default=Path(os.environ.get('PYIB_GOOSE_PREFIX', ROOT/'target/goose'))/'goose')
    p.add_argument('--snapshot',type=Path,default=ROOT/'tests/.bench_artifacts/goose-snapshot/corpus.pysnap')
    p.add_argument('--output',type=Path,default=ROOT/'tests/.bench_artifacts/goose-memory.json');args=p.parse_args()
    if min(args.budgets)<16 or max(args.budgets)>256 or args.runs<3 or args.confirm<2 or args.max_records<100000 or args.timeout<=0:p.error('invalid bounds')
    exp=Experiment(args);exp.build_all();print('Builds complete; calibrating empty inputs…',flush=True)
    modes={'records':['rust_heap','rust_inline','rust_packed','goose_fixed','goose']}
    if not args.skip_ir:modes['ir']=['rust_native','rust_packed','goose']
    baselines=[]
    for family,variants in modes.items():
        for mode in variants:baselines.append(exp.sample(family,mode,0,max(args.budgets),'baseline'))
    # Same-input trials are interleaved. The budget is common and all variants
    # must fit it; the capacity search below tests pressure separately.
    fixed=[]
    for family,variants in modes.items():
        n=1000000 if family=='records'else 1
        measured={mode:[]for mode in variants}
        for repeat in range(args.runs+1):
            order=list(variants);exp.rng.shuffle(order)
            for mode in order:
                row=exp.sample(family,mode,n,min(args.budgets),'fixed_warmup'if repeat==0 else'fixed')
                if row['status']!='ok':raise RuntimeError('common workload does not fit every variant')
                if repeat:measured[mode].append(row)
        for mode,rows in measured.items():fixed.append({'family':family,'mode':mode,'input':n,'budget_mib':min(args.budgets),'wall_ms':stats([r['wall_ms']for r in rows]),'peak_rss_mib':stats([r['peak_rss_kib']/1024 for r in rows])})
    jobs=[(family,mode,budget)for family,variants in modes.items()for mode in variants for budget in args.budgets];exp.rng.shuffle(jobs)
    capacities=[]
    for family,mode,budget in jobs:capacities.append(exp.capacity(family,mode,budget))
    report={'methodology':__doc__,'budgets_mib':args.budgets,'fixed_runs':args.runs,'capacity_confirmation_runs':args.confirm,'timeout_seconds':args.timeout,
            'ir_worker_limits':{'max_image_mib':128,'allocation_claim_budget_mib':512,'goose_stack_reservation_mib':512},
            'cpu':next((line.split(':',1)[1].strip()for line in Path('/proc/cpuinfo').read_text().splitlines()if line.startswith('model name')),'unknown'),
            'budget_kind':'sampled RSS termination plus final kernel peak verification; no child memory cgroup',
            'platform':platform.platform(),'upstream_revision':REVISION,'goose':run([exp.goose,'version']),'clang':run([exp.clang,'--version']),'rustc':run(['rustc','--version']),
            'sources':exp.sources,'source_sha256':{str(path.relative_to(ROOT)):sha(path) for path in [ROOT/'benchmarks/bench_goose_memory.py',ROOT/'benchmarks/goose_memory/rss_limit.c',ROOT/'benchmarks/goose_memory/records_reference.rs',ROOT/'src/ir_snapshot.rs',ROOT/'src/ir_snapshot_tests.rs',ROOT/'executor/ir_snapshot.goose',ROOT/'executor/snapshot_schema.goose',ROOT/'executor/snapshot_observe.c',ROOT/'src/snapshot_schema.rs']},
            'binary_sha256':{f'{family}/{mode}':sha(path)for(family,mode),path in exp.binary.items()},'monitor_sha256':sha(exp.monitor),
            'baseline':baselines,'fixed_input':fixed,'capacities':capacities,'samples':exp.samples}
    if not args.skip_ir:report.update(snapshot_file_sha256=sha(args.snapshot),snapshot_body_bytes=len(exp.base_body),base_instructions=sum(exp.key_hist),harness_sha256=sha(exp.harness),snapshot_library_sha256=sha(exp.snapshot_lib))
    args.output.parent.mkdir(parents=True,exist_ok=True);args.output.write_text(json.dumps(report,indent=2)+'\n');print(f'Saved {args.output}')
    return 0
if __name__=='__main__':raise SystemExit(main())
