#!/usr/bin/env python3
"""Measure complete lowered-body snapshots on actual compiler inputs.

The release harness captures bodies with the compiler's actual symbol metadata,
before verification/degen/optimization. Packing is timed separately. Raw image
rows compare structural validation + owned copying without envelope/index work.
Rust additionally measures its indexed envelope, warm file reading, rebuilding
native IR, and indexed opcode traversal. Goose traverses its typed variable-size
IR directly. These are snapshot operations, not whole-program startup timings.
"""
from __future__ import annotations
import argparse
import hashlib
import json
import os
from pathlib import Path
import platform
import subprocess
import sys
ROOT = Path(__file__).resolve().parent.parent
TEST = 'ir_snapshot::tests::roundtrip_conformance_and_benchmark'
PREFIX = 'pyib-snapshot-result '

def sha(path): return hashlib.sha256(Path(path).read_bytes()).hexdigest()
def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--runs',type=int,default=21)
    parser.add_argument('--output',type=Path,default=ROOT/'tests/.bench_artifacts/goose-snapshot.json')
    args=parser.parse_args()
    if args.runs<3:parser.error('--runs must be at least 3')
    library=os.environ.get('PYIB_GOOSE_SNAPSHOT')
    if not library:parser.error('build tools/setup_goose_snapshot.sh and source snapshot/activate.sh')
    subprocess.run([sys.executable,str(ROOT/'tools/generate_goose_snapshot.py'),'--check'],check=True)
    build=subprocess.run(['cargo','test','--locked','--release','--no-run','--message-format=json'],cwd=ROOT,capture_output=True,text=True)
    if build.returncode:sys.stderr.write(build.stdout+build.stderr);return build.returncode
    binaries=[r['executable'] for line in build.stdout.splitlines() if (r:=json.loads(line)).get('reason')=='compiler-artifact' and r.get('executable') and r.get('profile',{}).get('test')]
    if len(binaries)!=1:raise RuntimeError(binaries)
    env={**os.environ,'PYIB_SNAPSHOT_RUNS':str(args.runs)}
    for key in ['PYIB_TIMINGS','PYIB_EXECUTOR_TIMINGS','PYIB_JIT_EXEC_TIMINGS','PYIB_JIT_OBJECT_CACHE','PYIB_STRICT','PYIB_MODULE_OPT','PYIB_NO_OPT','PYIB_DISABLE_NEW_OPTIMIZATIONS']:
        env.pop(key,None)
    print('Running snapshot round-trip, compiler replay, mutation checks and benchmarks…',flush=True)
    result=subprocess.run([binaries[0],TEST,'--ignored','--exact','--nocapture','--test-threads=1'],cwd=ROOT,env=env,capture_output=True,text=True,timeout=900)
    args.output.parent.mkdir(parents=True,exist_ok=True)
    args.output.with_suffix('.log').write_text(result.stdout+result.stderr)
    if result.returncode:sys.stderr.write(result.stdout+result.stderr);return result.returncode
    records=[json.loads(line.split(PREFIX,1)[1]) for line in result.stdout.splitlines() if PREFIX in line]
    if len(records)!=2:raise RuntimeError(f'expected two corpus records, got {len(records)}')
    sources=['src/ir_snapshot.rs','src/ir_snapshot_tests.rs','src/snapshot_schema.rs','executor/ir_snapshot.goose','executor/snapshot_schema.goose','executor/snapshot_observe.c','tools/generate_goose_snapshot.py','tools/setup_goose_snapshot.sh','src/ir/types.rs','src/ir/tags.rs','src/compiler/entry.rs']
    cpu=next((line.split(':',1)[1].strip() for line in Path('/proc/cpuinfo').read_text().splitlines() if line.startswith('model name')),'unknown')
    report={'methodology':__doc__,'runs':args.runs,'warmup':2,'platform':platform.platform(),'cpu':cpu,
            'rustc':subprocess.check_output(['rustc','--version'],text=True).strip(),
            'goose':subprocess.check_output([os.environ['PYIB_GOOSE'],'version'],text=True).strip(),
            'clang':subprocess.check_output([str(Path(os.environ['LLVM_SYS_221_PREFIX'])/'bin/clang'),'--version'],text=True).splitlines()[0],
            'library_sha256':sha(library),'test_harness_sha256':sha(binaries[0]),'source_sha256':{p:sha(ROOT/p) for p in sources},
            'fixture_sha256':{str(p.relative_to(ROOT)):sha(p) for p in (ROOT/'tests/cases').rglob('*.py')},'records':records}
    args.output.write_text(json.dumps(report,indent=2)+'\n')
    for record in records:
        r=record['result'];print(f"{r['workload']}: {r['functions']} functions, {r['instructions']} instructions, {r['covered_instruction_kinds']}/56 opcodes")
        print(f"  indexed snapshot {r['indexed_envelope_bytes']/1024:.1f} KiB; native inline IR lower bound {r['inline_ir_lower_bound_bytes']/1024:.1f} KiB")
        for mode,stats in r['results'].items():print(f"  {mode:30} {stats['median_ms']:.4f} ms")
    print(f'Saved {args.output}')
    return 0
if __name__=='__main__':raise SystemExit(main())
