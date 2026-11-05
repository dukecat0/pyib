#!/usr/bin/env python3
"""Download checksummed benchmark-only dependencies into tests/.bench/re2/."""
from __future__ import annotations
import concurrent.futures
import hashlib
import io
import json
from pathlib import Path
import tarfile
import urllib.request

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / 'tests' / '.bench' / 're2'
DEPENDENCIES = {
    're2': ('google/re2', '2025-11-05', '87f6029d2f6de8aa023654240a03ada90e876ce9a4676e258dd01ea4c26ffd67'),
    'abseil': ('abseil/abseil-cpp', '20260817.0', 'f7e05179df39c45434cad433f5783840bb3788ef322976f9138bc6b72b3a107d'),
}


def fetch(item):
    name, (repository, tag, expected) = item
    url = f'https://codeload.github.com/{repository}/tar.gz/refs/tags/{tag}'
    with urllib.request.urlopen(url, timeout=60) as response:
        data = response.read()
    actual = hashlib.sha256(data).hexdigest()
    if actual != expected:
        raise RuntimeError(f'{name}: archive SHA256 mismatch: expected {expected}, got {actual}')
    target = OUT / 'deps' / name
    target.mkdir(parents=True, exist_ok=True)
    with tarfile.open(fileobj=io.BytesIO(data), mode='r:gz') as archive:
        prefix = archive.getmembers()[0].name.split('/')[0] + '/'
        members = []
        for member in archive.getmembers():
            if not member.name.startswith(prefix):
                continue
            member.name = member.name[len(prefix):]
            if member.name:
                members.append(member)
        archive.extractall(target, members=members, filter='data')
    return name, {'repository': repository, 'tag': tag, 'url': url, 'sha256': actual}


def main():
    with concurrent.futures.ThreadPoolExecutor(max_workers=2) as executor:
        records = dict(executor.map(fetch, DEPENDENCIES.items()))
    (OUT / 'dependencies.json').write_text(json.dumps(records, indent=2) + '\n')
    print(json.dumps(records, indent=2))


if __name__ == '__main__':
    main()
