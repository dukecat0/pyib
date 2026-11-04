#!/usr/bin/env python3
"""Benchmark the unchanged pyib Pike VM against Google RE2. See README.md."""
from __future__ import annotations
import argparse
import hashlib
import json
from pathlib import Path
import platform
import random
import re
import statistics
import subprocess

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
OUT = ROOT / 'tests' / '.bench' / 're2'
DRIVER = OUT / 'build' / 'regex_bench'


def load_metadata(driver):
    sidecar = Path(str(driver) + '.metadata.json')
    try:
        metadata = json.loads(sidecar.read_text())
        fields = {
            'driver_sha256': str, 'driver_architecture': str, 'compiler': dict,
            'dependencies': dict, 'pyib_regex_sha256': str, 'sources': dict,
        }
        if not isinstance(metadata, dict) or metadata.get('schema_version') != 1:
            raise ValueError('unsupported metadata schema')
        if any(not isinstance(metadata.get(key), kind) or not metadata[key] for key, kind in fields.items()):
            raise ValueError('incomplete metadata fields')
        if hashlib.sha256(driver.read_bytes()).hexdigest() != metadata['driver_sha256']:
            raise ValueError('driver SHA256 mismatch')
    except (OSError, ValueError) as exc:
        raise SystemExit(f'Invalid build metadata {sidecar}: {exc}; rebuild the driver and sidecar') from exc
    return metadata


def case(name, pattern, subject, anchor=0, flags=0):
    return {'name': name, 'pattern': pattern, 'subject': subject, 'anchor': anchor, 'flags': int(flags)}


def workloads():
    return [
        case('literal short hit', 'fox', 'the quick brown fox jumps over the dog'),
        case('literal short miss', 'zebra', 'the quick brown fox jumps over the dog'),
        case('email captures', r'([A-Za-z0-9_.+-]+)@([A-Za-z0-9.-]+)\.([A-Za-z]{2,})', 'contact alice.smith+build@example.com for details'),
        case('log captures', r'([0-9]{4}-[0-9]{2}-[0-9]{2}) ([A-Z]+) ([a-z_]+)=([0-9]+)', 'prefix 2026-10-26 ERROR request_id=123456 tail'),
        case('alternation priority', '(foo|foobar)', 'foobar'),
        case('lazy captures', '(a+?)(b)', 'aaab'),
        case('optional capture', '(a)(b)?c', 'ac'),
        case('fullmatch valid identifier', r'[A-Za-z_][A-Za-z_0-9]{0,63}', 'request_identifier_123', anchor=2),
        case('fullmatch early rejection', r'[A-Za-z_][A-Za-z_0-9]{0,63}', '9invalid_identifier', anchor=2),
        case('case insensitive', 'hello[ ]+world', 'say HELLO World now', flags=re.I),
        case('multiline anchors', '^error: ([a-z]+)$', 'ok\nerror: disk\nok\n', flags=re.M),
        case('dotall lazy capture', 'BEGIN(.*?)END', 'prefix BEGINa\nbEND suffix', flags=re.S),
        case('literal 16KiB tail hit', 'needle', 'a' * 16384 + 'needle'),
        case('literal 16KiB miss', 'needle', 'a' * 16384),
        case('class 16KiB match', '[a-z]+[0-9]+', 'a' * 16384 + '123'),
        case('ambiguous alternation miss', '(a|a)*b', 'a' * 18),
        case('ambiguous alternation hit', '(a|a)*b', 'a' * 18 + 'b'),
        case('empty match', 'x*', 'abc'),
    ]


def extra_checks():
    rows = [
        case('left alternative', 'a|ab', 'abc'),
        case('right alternative', 'ab|a', 'abc'),
        case('greedy bounded', 'a{2,3}', 'aaaa'),
        case('lazy bounded', 'a{2,3}?', 'aaaa'),
        case('repeat capture', '(ab)+', 'ababab'),
        case('named captures', r'(?P<user>\w+)@(?P<host>\w+)', 'bob@host'),
        case('negative class', '[^a-c]+', 'abcxyz'),
        case('word boundaries', r'\bword\b', 'a word here'),
        case('negative boundary', r'\Bord\b', 'a word here'),
        case('absolute beginning', r'\Aab', 'abc'),
        case('match start only', 'ab', 'xab', anchor=1),
        case('empty subject', 'a*', ''),
        case('unmatched group', '(x)?y', 'y'),
        case('nested alternatives', '(a|(ab))', 'ab'),
    ]
    rng = random.Random(20261026)
    patterns = ['(ab|a)+', '(a*)(b?)', '[ab]+', '(a|b)*', 'a{0,3}?b?', 'a.*?b', '(a)?(b)?', '(a+)(b*)']
    for index in range(128):
        pattern = rng.choice(patterns)
        subject = ''.join(rng.choice('abc \n') for _ in range(rng.randrange(25)))
        rows.append(case(f'seeded check {index}', pattern, subject, anchor=rng.randrange(3)))
    return rows


def reference(row):
    compiled = re.compile(row['pattern'].encode('ascii'), row['flags'] | re.A)
    match = [compiled.search, compiled.match, compiled.fullmatch][row['anchor']](row['subject'].encode('ascii'))
    return None if match is None else [list(match.span(i)) for i in range(compiled.groups + 1)]


def invoke(row, engine, operation, iterations):
    command = [str(DRIVER), engine, operation, str(row['anchor']), str(row['flags']), row['pattern'], row['subject'], str(iterations)]
    result = subprocess.run(command, capture_output=True, text=True, timeout=30)
    if result.returncode:
        raise RuntimeError(f"{engine}/{operation}/{row['name']}: {result.stderr.strip()}")
    value = json.loads(result.stdout)
    # A single correctness probe can finish within one native clock tick.
    if value['ns_per_op'] < 0 or (operation != 'check' and value['ns_per_op'] == 0):
        raise RuntimeError(f'Invalid timer result: {value!r}')
    if operation == 'compile':
        per_iteration = re.compile(row['pattern'].encode('ascii'), row['flags'] | re.A).groups + 1
    else:
        spans = value['spans']
        per_iteration = 0 if spans is None else 1 + sum(slot & 0xffffffff for span in spans for slot in span)
    expected_checksum = (per_iteration * iterations) & 0xffffffffffffffff
    if value['checksum'] != expected_checksum:
        raise RuntimeError(f"Loop checksum mismatch: {row['name']}/{engine}/{operation}")
    return value


def validate(rows):
    records = []
    for row in rows:
        expected = reference(row)
        errors = []
        for engine in ['pyib', 're2']:
            try:
                actual = invoke(row, engine, 'check', 1)['spans']
                if actual != expected:
                    errors.append({'engine': engine, 'expected': expected, 'actual': actual})
            except (RuntimeError, subprocess.TimeoutExpired) as exc:
                errors.append({'engine': engine, 'error': str(exc)})
        records.append({'case': row, 'errors': errors})
    return records


def main():
    global DRIVER
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--driver', type=Path, default=DRIVER)
    parser.add_argument('--runs', type=int, default=7)
    parser.add_argument('--target-ms', type=float, default=50)
    parser.add_argument('--filter', default='')
    parser.add_argument('--check-only', action='store_true')
    parser.add_argument('--output', type=Path)
    args = parser.parse_args()
    DRIVER = args.driver.resolve()
    if args.output is None:
        args.output = OUT / ('checks.json' if args.check_only else 'results.json')
    if args.runs < 1 or args.target_ms <= 0:
        parser.error('runs and target-ms must be positive')
    plan = [row for row in workloads() if args.filter in row['name']]
    if not plan:
        parser.error('filter selected no workloads')
    metadata = load_metadata(DRIVER)
    checks = validate(plan + extra_checks())
    failures = [row for row in checks if row['errors']]
    compatibility = validate([
        case('Python final-newline dollar', 'a$', 'a\n'),
        case('Python absolute end escape', r'a\Z', 'a'),
    ])
    document = {
        'method': 'all capture spans; Latin1 RE2 vs CPython bytes+ASCII; kernel matching; compile includes destruction; compile_search includes fresh construction, first match, destruction; process/setup excluded',
        'platform': platform.platform(), 'runner_architecture': platform.machine(),
        'driver_architecture': metadata['driver_architecture'],
        'compiler': metadata['compiler'],
        'dependencies': metadata['dependencies'],
        'driver_sha256': metadata['driver_sha256'],
        'pyib_regex_sha256': metadata['pyib_regex_sha256'],
        'sources': metadata['sources'],
        'runs': args.runs, 'target_ms': args.target_ms,
        'validation': checks, 'compatibility_probes': compatibility, 'results': [],
    }
    def save():
        args.output.parent.mkdir(parents=True, exist_ok=True)
        args.output.write_text(json.dumps(document, indent=2) + '\n')
    save()
    print(f'Correctness: {len(checks) - len(failures)}/{len(checks)} capture-span cases agree with CPython', flush=True)
    if failures:
        for item in failures:
            print(json.dumps(item), flush=True)
        raise SystemExit('Correctness gate failed; no timings accepted')
    for item in compatibility:
        if item['errors']:
            print('Compatibility difference: ' + json.dumps(item), flush=True)
    if args.check_only:
        return
    rng = random.Random(20261026)
    for operation in ['search', 'compile', 'compile_search']:
        print(f'\n{operation}: median nanoseconds per operation', flush=True)
        for row in plan:
            expected = reference(row)
            iterations = {}
            for engine in ['pyib', 're2']:
                probe = invoke(row, engine, operation, 32)
                iterations[engine] = max(32, min(1000000, int(args.target_ms * 1e6 / probe['ns_per_op'])))
            samples = {'pyib': [], 're2': []}
            checksums = {'pyib': [], 're2': []}
            for repeat in range(args.runs):
                order = ['pyib', 're2']
                rng.shuffle(order)
                for engine in order:
                    value = invoke(row, engine, operation, iterations[engine])
                    if value['spans'] != expected:
                        raise RuntimeError(f"Changed output during timing: {row['name']}/{engine}")
                    samples[engine].append(value['ns_per_op'])
                    checksums[engine].append(value['checksum'])
            medians = {engine: statistics.median(values) for engine, values in samples.items()}
            result = {'name': row['name'], 'operation': operation, 'iterations': iterations, 'samples_ns': samples, 'sample_checksums': checksums, 'median_ns': medians, 'pyib_over_re2': medians['pyib'] / medians['re2']}
            document['results'].append(result)
            save()
            print(f"  {row['name']:29} pyib {medians['pyib']:12.2f}  RE2 {medians['re2']:12.2f}  RE2 speedup {result['pyib_over_re2']:8.2f}x", flush=True)
    expected_count = len(plan) * 3
    if len(document['results']) != expected_count:
        raise RuntimeError('Incomplete workload collection')
    print(f'\nComplete: {expected_count} rows, {args.runs} samples per engine. {args.output}', flush=True)

if __name__ == '__main__':
    main()
