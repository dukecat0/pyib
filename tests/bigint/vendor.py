"""Reproduce byte-identical minimal upstream dependency closure (developer tool)."""
from pathlib import Path
import hashlib
import json
import re
import shutil
import subprocess
import sys

ROOTS = ['MP_INIT', 'MP_CLEAR', 'MP_READ_RADIX', 'MP_TO_RADIX', 'MP_COUNT_BITS',
         'MP_SET_U64', 'MP_GET_MAG_U64', 'MP_CMP', 'MP_ADD', 'MP_SUB', 'MP_MUL',
         'MP_SET_DOUBLE', 'MP_GET_DOUBLE', 'MP_RADIX_SMAP', 'MP_DIV']

def vendor(upstream):
    repo = Path(__file__).resolve().parents[2]
    target = repo / 'third_party/libtommath'
    commit = subprocess.check_output(['git', '-C', str(upstream), 'rev-parse', 'HEAD'], text=True).strip()
    assert commit == '95d80fd8229d05dd6cb4ec88bc8d4f5377ff00ef', commit
    defines = ['-DLTM_NOTHING=', '-DMP_FIXED_CUTOFFS='] + ['-DBN_' + root + '_C=' for root in ROOTS]
    output = subprocess.check_output(['clang-22', '-dM', '-E', '-x', 'c', *defines,
                                      '-include', str(upstream / 'tommath_private.h'), '/dev/null'], text=True)
    macros = set(re.findall(r'^#define (BN_\w+_C)\b', output, re.M))
    sources = sorted(p for p in upstream.glob('*.c') if p.stem.upper() + '_C' in macros)
    headers = sorted(upstream.glob('*.h'))
    # Headers are mutually recursive; retain exact upstream set, no source edits.
    target.mkdir(parents=True, exist_ok=True)
    files = [*sources, *headers, upstream / 'LICENSE']
    for file in files:
        shutil.copyfile(file, target / file.name)
    manifest = {p.name: hashlib.sha256(p.read_bytes()).hexdigest() for p in files}
    (target / 'MANIFEST.json').write_text(json.dumps({'commit': commit, 'defines': defines, 'sha256': manifest}, indent=2) + '\n')
    (target / 'pyib_ltm_config.h').write_text('/* pyib selection only; upstream files remain byte-identical. */\n#ifndef PYIB_LTM_CONFIG_H\n#define PYIB_LTM_CONFIG_H\n' + '\n'.join('#define ' + flag[2:].removesuffix('=') for flag in defines) + '\n#endif\n')
    print(json.dumps({'sources': len(sources), 'headers': len(headers), 'defines': defines, 'files': [p.name for p in sources]}, indent=2))

if __name__ == '__main__':
    vendor(Path(sys.argv[1]))
