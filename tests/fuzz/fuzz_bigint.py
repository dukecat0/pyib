#!/usr/bin/env python3
"""Compile/run real native BigInt backend; CPython is only an external oracle."""
from pathlib import Path
import argparse
import hashlib
import json
import math
import os
import operator
import random
import struct
import subprocess
import sys

sys.set_int_max_str_digits(0)

def storage_fuzz(binary):
    rng = random.Random(0xB161)
    values = [0, 1, -1, 2**53 - 1, 2**53, 2**53 + 1]
    values += [rng.getrandbits(rng.randrange(1, 32769)) * rng.choice((-1, 1)) for _ in range(600)]
    payload = []
    for value in values:
        text = str(value)
        if rng.randrange(2):
            text = ('-' if value < 0 else '+') + '000' + str(abs(value))
        payload.append(text)
    result = subprocess.run([str(binary), 'protocol1'], input='\n'.join(payload) + '\n',
                            text=True, capture_output=True, check=True)
    expected = [str(value) for value in values]
    assert result.stdout.splitlines() == expected
    assert not result.stderr, result.stderr
    print(f'stage1 CPython differential: {len(values)} decimal/GC cases OK (up to 32768 bits)')
    return len(values)

def hash_double(value):
    # Exact unsigned arithmetic from the unchanged runtime pyib_hash_double.
    bits = struct.unpack('<Q', struct.pack('<d', value if value else 0.0))[0]
    mask = (1 << 64) - 1
    bits ^= bits >> 30
    bits = bits * 0xbf58476d1ce4e5b9 & mask
    bits ^= bits >> 27
    bits = bits * 0x94d049bb133111eb & mask
    bits ^= bits >> 31
    return (bits ^ (bits >> 32)) & 0xffffffff


def arithmetic_fuzz(binary):
    rng = random.Random(0xB162)
    lines, expected, equal_hashes = [], [], []
    counts = {'arithmetic': 0, 'comparison': 0, 'hash': 0, 'truth': 0}
    def send(op, a, at, b, bt, result):
        text = lambda value, tag: float(value).hex() if tag == 0 else str(value)
        lines.append(f'{op}\t{at}\t{text(a, at)}\t{bt}\t{text(b, bt)}')
        expected.append(None if result is None else str(result))
    def tag(value):
        if value in (0, 1) and rng.randrange(2):
            return 1
        inline = -(2**63) <= value < 2**63 and int(float(value)) == value
        return 18 if inline and rng.randrange(2) else 35
    def pair(a, b):
        for op, function in enumerate((operator.add, operator.sub, operator.mul)):
            result = function(a, b)
            out_tag = 18 if abs(result) <= 2**53 - 1 else 35
            send(op, a, tag(a), b, tag(b), f'{out_tag}\t{result}')
            counts['arithmetic'] += 1
    boundaries = [0, 1, -1, 2**53 - 1, 2**53, 2**53 + 1, 2**63 - 1, 2**64,
                  -(2**53 - 1), -(2**53), -(2**53 + 1), -(2**63), -(2**64)]
    for a in boundaries:
        for b in boundaries:
            pair(a, b)
    # Force legacy sparse inline inputs, not just random BigInt representations.
    # A result outside the contiguous small range still promotes normally.
    for a in (2**53, -(2**53), 2**60, -(2**60), -(2**63), 2**63 - 1024):
        for b in (0, 1, -1, 2):
            for op, function in enumerate((operator.add, operator.sub, operator.mul)):
                result = function(a, b)
                out_tag = 18 if abs(result) <= 2**53 - 1 else 35
                send(op, a, 18, b, 18, f'{out_tag}\t{result}')
                counts['arithmetic'] += 1
    for _ in range(650):
        bits_a = rng.choice((1, 28, 53, 54, 60, 64, 127, 512, 2048, 8192, 16384, 32768))
        bits_b = rng.choice((1, 53, 60, 127, 512, 2048, 8192, 16384))
        a = rng.getrandbits(bits_a) * rng.choice((-1, 1))
        b = rng.getrandbits(bits_b) * rng.choice((-1, 1))
        pair(a, b)
        pair(a, -a)  # Huge cancellation and sign-normalization.
    def compare(a, at, b, bt):
        answer = 2 if ((at == 0 and math.isnan(a)) or (bt == 0 and math.isnan(b))) else (a > b) - (a < b)
        send(3, a, at, b, bt, answer)
        counts['comparison'] += 1
    floats = [0.0, -0.0, math.inf, -math.inf, math.nan, 0.5, -0.5,
              float.fromhex('0x1p-1074'), -float.fromhex('0x1p-1074'),
              sys.float_info.max, -sys.float_info.max]
    floats += [struct.unpack('<d', struct.pack('<Q', rng.getrandbits(64)))[0] for _ in range(1600)]
    for f in floats:
        integers = boundaries[:3]
        if math.isfinite(f):
            integers += [int(f) - 1, int(f), int(f) + 1]
        for value in integers:
            compare(value, tag(value), f, 0)
            compare(f, 0, value, tag(value))
        if math.isfinite(f) and f.is_integer():
            send(4, int(f), 35, 0, 18, hash_double(f))
            counts['hash'] += 1
    for _ in range(500):
        a = rng.getrandbits(rng.randrange(1, 32769)) * rng.choice((-1, 1))
        b = rng.choice((a, a - 1, a + 1, -a))
        compare(a, 35, b, 35)
        index = len(lines)
        send(4, a, 35, 0, 18, None)
        send(4, ('-' if a < 0 else '+') + '000' + str(abs(a)), 35, 0, 18, None)
        equal_hashes.append((index, index + 1))
        counts['hash'] += 2
        send(5, a, 35, 0, 18, int(bool(a)))
        counts['truth'] += 1
    result = subprocess.run([str(binary), 'protocol2'], input='\n'.join(lines) + '\n',
                            text=True, capture_output=True, check=True)
    actual = result.stdout.splitlines()
    assert len(actual) == len(expected), (len(actual), len(expected), result.stderr)
    for index, (got, want) in enumerate(zip(actual, expected)):
        assert want is None or got == want, (index, lines[index], got, want)
    for a, b in equal_hashes:
        assert actual[a] == actual[b], (lines[a], actual[a], actual[b])
    assert not result.stderr, result.stderr
    assert sum(counts.values()) == len(lines)
    print('stage2 CPython differential: ' + json.dumps(counts, sort_keys=True) + f'; total={len(lines)} OK')
    return counts

def division_fuzz(binary):
    """Protocol 3 adds division without reinterpreting protocol 2 opcodes."""
    rng = random.Random(0xB163)
    lines, expected = [], []
    counts = {'floordiv': 0, 'modulo': 0, 'divmod': 0}
    def tags(value):
        result = [35]
        if -(2**63) <= value < 2**63 and int(float(value)) == value:
            result.append(18)
        if value in (0, 1):
            result.append(1)
        return result
    def encoded(value):
        return f'{18 if abs(value) <= 2**53 - 1 else 35}\t{value}'
    def pair(a, b, exhaustive=False):
        assert b
        q, r = divmod(a, b)
        assert a == q * b + r and abs(r) < abs(b) and (not r or (r > 0) == (b > 0))
        representations = [(at, bt) for at in tags(a) for bt in tags(b)] if exhaustive else [
            (rng.choice(tags(a)), rng.choice(tags(b)))]
        for at, bt in representations:
            for op, name, answer in ((3, 'floordiv', encoded(q)), (4, 'modulo', encoded(r)),
                                     (6, 'divmod', encoded(q) + '\t' + encoded(r))):
                lines.append(f'{op}\t{at}\t{a}\t{bt}\t{b}')
                expected.append(answer)
                counts[name] += 1
    boundaries = [0, 1, -1, 2, -2, 3, -3, 2**53 - 1, 2**53, 2**53 + 1,
                  -(2**53 - 1), -(2**53), -(2**53 + 1), 2**60, -(2**60),
                  2**63 - 1024, 2**63 - 1, -(2**63), 2**64, -(2**64)]
    for a in boundaries:
        for b in boundaries:
            if b:
                pair(a, b, exhaustive=True)
    # Upstream digit/normalization boundaries, exact division and small outputs.
    for bits in (59, 60, 61, 119, 120, 121, 1024, 8192, 16384, 32768):
        a = (1 << (bits - 1)) + 1
        for b in (1, 3, a - 1, a, a + 1, (1 << max(1, bits // 2)) - 1):
            for sa in (-1, 1):
                for sb in (-1, 1):
                    pair(sa * a, sb * b)
    for _ in range(450):
        bits_a = rng.choice((1, 53, 60, 64, 127, 512, 2048, 8192, 16384, 32768))
        bits_b = rng.choice((1, 53, 60, 64, 127, 512, 2048, 8192, 16384, 32768))
        a = rng.getrandbits(bits_a) | (1 << (bits_a - 1))
        b = rng.getrandbits(bits_b) | (1 << (bits_b - 1))
        for sa in (-1, 1):
            for sb in (-1, 1):
                pair(sa * a, sb * b)
    payload = '\n'.join(lines) + '\n'
    result = subprocess.run([str(binary), 'protocol3'], input=payload,
                            text=True, capture_output=True, check=True)
    actual = result.stdout.splitlines()
    assert len(actual) == len(expected), (len(actual), len(expected), result.stderr)
    for index, (got, want) in enumerate(zip(actual, expected)):
        assert got == want, (index, lines[index], got, want)
    assert not result.stderr, result.stderr
    assert sum(counts.values()) == len(lines)
    print('stage3 CPython differential: ' + json.dumps(counts, sort_keys=True) + f'; total={len(lines)} OK')
    return {'counts': counts, 'total': len(lines), 'max_operand_bits': 32768,
            'corpus_sha256': hashlib.sha256(payload.encode()).hexdigest()}


ROOT = Path(__file__).resolve().parents[2]
ARTIFACTS = ROOT / 'tests/.pyib_artifacts/bigint'

def verify_vendor():
    directory = ROOT / 'third_party/libtommath'
    manifest = json.loads((directory / 'MANIFEST.json').read_text())
    assert manifest['commit'] == '95d80fd8229d05dd6cb4ec88bc8d4f5377ff00ef'
    for name, digest in manifest['sha256'].items():
        assert hashlib.sha256((directory / name).read_bytes()).hexdigest() == digest, name
    expected_sources = sorted(name for name in manifest['sha256'] if name.endswith('.c'))
    assert sorted(p.name for p in directory.glob('*.c')) == expected_sources
    return manifest['commit']


def build(command, sources, binary, linkage):
    if linkage == 'direct':
        final = command + [*map(str, sources), '-lm', '-o', str(binary)]
        subprocess.run(final, check=True)
        return [final]
    directory = binary.parent / (binary.name + '-objects')
    directory.mkdir(parents=True, exist_ok=True)
    commands, objects = [], []
    for source in sources[1:]:
        target = directory / (source.stem + ('.bc' if linkage == 'bitcode' else '.o'))
        invocation = command + (['-emit-llvm'] if linkage == 'bitcode' else []) + ['-c', str(source), '-o', str(target)]
        subprocess.run(invocation, check=True)
        commands.append(invocation)
        objects.append(target)
    if linkage == 'bitcode':
        library = directory / 'bigint.bc'
        invocation = [os.environ.get('LLVM_LINK', 'llvm-link-22'), *map(str, objects), '-o', str(library)]
    else:
        library = directory / 'libbigint.a'
        invocation = [os.environ.get('AR', 'llvm-ar-22'), 'rcs', str(library), *map(str, objects)]
    subprocess.run(invocation, check=True)
    commands.append(invocation)
    final = command + [str(sources[0]), str(library), '-lm', '-o', str(binary)]
    subprocess.run(final, check=True)
    commands.append(final)
    return commands


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--stage', type=int, choices=(1, 2, 3), default=1)
    parser.add_argument('--sanitize', action='store_true')
    parser.add_argument('--linkage', choices=('direct', 'archive', 'bitcode'), default='direct')
    args = parser.parse_args()
    pin = verify_vendor()
    sanitize = args.sanitize or os.environ.get('PYIB_SANITIZE') == '1'
    ARTIFACTS.mkdir(parents=True, exist_ok=True)
    sources = [ROOT / 'tests/bigint/check.c', ROOT / 'runtime/core/bigint.c',
               *sorted((ROOT / 'third_party/libtommath').glob('*.c'))]
    identity = f'stage{args.stage}-{args.linkage}-{"asan" if sanitize else "normal"}'
    binary = ARTIFACTS / ('check-' + identity)
    command = [os.environ.get('CC', 'clang-22'), '-std=c11', '-O1' if sanitize else '-O2',
               '-g', '-Wall', '-Wextra', '-Werror', '-I' + str(ROOT / 'runtime'), '-I' + str(ROOT / 'runtime/core'),
               '-I' + str(ROOT / 'runtime/numpy'), '-I' + str(ROOT / 'runtime/capi'),
               '-I' + str(ROOT / 'third_party/libtommath'), '-include',
               str(ROOT / 'third_party/libtommath/pyib_ltm_config.h')]
    if sanitize:
        command += ['-fsanitize=address,undefined', '-fno-omit-frame-pointer', '-fno-sanitize-recover=all']
    commands = build(command, sources, binary, args.linkage)
    result = subprocess.run([str(binary), str(args.stage)], text=True, capture_output=True)
    print(result.stdout, end='')
    print(result.stderr, end='')
    headers = [*sorted((ROOT / 'runtime').rglob('*.h')),
               *sorted((ROOT / 'third_party/libtommath').glob('*.h'))]
    report = {'stage': args.stage, 'sanitized': sanitize, 'linkage': args.linkage,
              'commands': commands, 'upstream': pin, 'status': 'testing',
              'returncode': result.returncode, 'stdout': result.stdout, 'stderr': result.stderr,
              'binary_sha256': hashlib.sha256(binary.read_bytes()).hexdigest(),
              'sha256': {str(p.relative_to(ROOT)): hashlib.sha256(p.read_bytes()).hexdigest() for p in sources + headers}}
    report_path = ARTIFACTS / (identity + '.json')
    report_path.write_text(json.dumps(report, indent=2) + '\n')
    if result.returncode:
        raise SystemExit(result.returncode)
    cases = storage_fuzz(binary)
    report['storage_fuzz_cases'] = cases
    if args.stage >= 2:
        report['arithmetic_fuzz'] = arithmetic_fuzz(binary)
    if args.stage >= 3:
        report['division_fuzz'] = division_fuzz(binary)
    report['status'] = 'complete'
    report_path.write_text(json.dumps(report, indent=2) + '\n')

if __name__ == '__main__':
    main()
