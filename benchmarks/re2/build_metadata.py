#!/usr/bin/env python3
"""Write executable-bound provenance immediately after the CMake link step."""
from __future__ import annotations
import argparse
import hashlib
import json
from pathlib import Path
import subprocess

SOURCE_SUFFIXES = {'.c', '.h', '.cc', '.cpp', '.hpp', '.inc', '.def', '.cmake', '.in'}


def source_fingerprint(root):
    digest = hashlib.sha256()
    count = 0
    for path in sorted(root.rglob('*')):
        relative = path.relative_to(root)
        if any(part.startswith('.') for part in relative.parts):
            continue
        if path.suffix not in SOURCE_SUFFIXES and path.name != 'CMakeLists.txt':
            continue
        if path.is_symlink():
            raise ValueError(f'Refusing a source symlink outside the fingerprint contract: {path}')
        if not path.is_file():
            continue
        digest.update(relative.as_posix().encode())
        digest.update(b'\0')
        digest.update(hashlib.sha256(path.read_bytes()).digest())
        count += 1
    if not count:
        raise ValueError(f'No source files found in {root}')
    return {'source_tree_sha256': digest.hexdigest(), 'file_count': count,
            'source_dir': str(root.resolve())}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    for field in ['driver', 'pyib-root', 'deps', 'benchmark-dir', 'file-tool']:
        parser.add_argument('--' + field, type=Path, required=True)
    for language in ['c', 'cxx']:
        for field in ['compiler', 'id', 'version']:
            parser.add_argument(f'--{language}-{field}', required=True)
    args = parser.parse_args()
    driver = args.driver.resolve()
    dependencies = {name: source_fingerprint(args.deps / name) for name in ['re2', 'abseil']}
    # This manifest belongs to the configured source directory, not a default
    # checkout. It declares downloaded pins; source fingerprints remain primary
    # if those trees were subsequently edited or supplied by the caller.
    manifest = args.deps.parent / 'dependencies.json'
    if manifest.is_file():
        declared = json.loads(manifest.read_text())
        for name in dependencies:
            if name in declared:
                dependencies[name]['declared_archive'] = declared[name]
    metadata = {
        'schema_version': 1,
        'driver_sha256': hashlib.sha256(driver.read_bytes()).hexdigest(),
        'driver_architecture': subprocess.check_output([str(args.file_tool), '-b', str(driver)], text=True).strip(),
        'compiler': {
            'C': {'path': args.c_compiler, 'id': args.c_id, 'version': args.c_version},
            'CXX': {'path': args.cxx_compiler, 'id': args.cxx_id, 'version': args.cxx_version},
        },
        'dependencies': dependencies,
        'pyib_regex_sha256': hashlib.sha256((args.pyib_root / 'runtime' / 'stdlib' / 'regex.c').read_bytes()).hexdigest(),
        'sources': {'runtime': source_fingerprint(args.pyib_root / 'runtime'),
                    'libtommath': source_fingerprint(args.pyib_root / 'third_party/libtommath'),
                    'benchmark': source_fingerprint(args.benchmark_dir)},
    }
    sidecar = Path(str(driver) + '.metadata.json')
    temporary = sidecar.with_suffix(sidecar.suffix + '.tmp')
    temporary.write_text(json.dumps(metadata, indent=2) + '\n')
    temporary.replace(sidecar)
    print(f'Build provenance: {sidecar}')


if __name__ == '__main__':
    main()
