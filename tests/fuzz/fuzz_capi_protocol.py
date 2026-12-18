#!/usr/bin/env python3
"""Compare core object/container protocols against the same CPython fixture."""
import json
import os
from pathlib import Path
import sys
import sysconfig
import tempfile
from fuzz_capi import require_capi_reference, run
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
from native_toolchain import compiler_command, runtime_c_sources, runtime_dependencies, runtime_include_flags

ROOT = Path(__file__).resolve().parents[2]


def main():
    env = {k: v for k, v in os.environ.items() if k not in ('PYIB_CAPI_MODULES', 'PYIB_FRONTEND')}
    compiler = compiler_command(env=env)
    dependency_flags, dependency_sources = runtime_dependencies(ROOT)
    pyib = Path(env.get('PYIB_BIN', ROOT / 'target/release/pyib')).resolve()
    config = json.loads(run([pyib, '--capi-config'], env=env).stdout)
    fixture = ROOT / 'tests/capi/protocol_extension.c'
    fixtures = {'protocol_demo': fixture, 'exception_demo': ROOT / 'tests/capi/exception_extension.c',
                'slice_demo': ROOT / 'tests/capi/slice_extension.c',
                'dispatch_demo': ROOT / 'tests/capi/dispatch_extension.c',
                'hash_demo': ROOT / 'tests/capi/hash_extension.c',
                'storage_demo': ROOT / 'tests/capi/storage_extension.c',
                'format_demo': ROOT / 'tests/capi/format_extension.c',
                'bytes_demo': ROOT / 'tests/capi/bytes_extension.c',
                'dict_demo': ROOT / 'tests/capi/dict_extension.c',
                'time_demo': ROOT / 'tests/capi/time_extension.c'}
    with tempfile.TemporaryDirectory(prefix='pyib-protocol-') as temporary:
        directory = Path(temporary)
        native = directory / 'core_check'
        flags = ['-fsanitize=address,undefined,float-cast-overflow', '-fno-sanitize-recover=all', '-fno-omit-frame-pointer'] if env.get('PYIB_SANITIZE') == '1' else []
        run([*compiler, *dependency_flags, '-std=gnu11', '-O1', '-g', '-pthread', *flags, '-ffunction-sections', '-fdata-sections',
             '-Wl,-dead_strip' if sys.platform == 'darwin' else '-Wl,--gc-sections',
             *runtime_include_flags(ROOT), ROOT / 'tests/capi/core_protocol_check.c',
             ROOT / 'tests/capi/format_check.c',
             *fixtures.values(),
             *runtime_c_sources(ROOT), *dependency_sources,
             '-lm', *([] if sys.platform == 'darwin' else ['-ldl']), '-o', native], env=env)
        run([native], env={**env, 'ASAN_OPTIONS': env.get('ASAN_OPTIONS', 'detect_leaks=0')})
        # C-only embedding must link without generated-program globals and
        # without section GC concealing references to the tagged runtime.
        standalone = directory / 'standalone_check'
        # Under PYIB_SANITIZE=1 the runtime archive is instrumented, so this
        # link needs the sanitizer runtimes the same flags pull in.
        run([*compiler, '-std=gnu11', '-O1', '-pthread', *flags, '-I', config['include_dir'],
             ROOT / 'tests/capi/core_protocol_check.c', ROOT / 'tests/capi/format_check.c',
             *fixtures.values(), config['runtime_archive'], '-lm',
             *([] if sys.platform == 'darwin' else ['-ldl']), '-o', standalone], env=env)
        run([standalone], env=env)
        modules = {}
        for name, source in fixtures.items():
            shared = directory / (name + sysconfig.get_config_var('EXT_SUFFIX'))
            run([*compiler, '-shared', '-fPIC', '-UNDEBUG', '-I', sysconfig.get_path('include'), source,
                 *(['-undefined', 'dynamic_lookup'] if sys.platform == 'darwin' else []), '-o', shared], env=env)
            obj = directory / (name + '.o')
            run([*compiler, '-UNDEBUG', '-I', config['include_dir'], '-c', source, '-o', obj], env=env)
            modules[name] = str(obj)
        reference = directory / 'reference.py'
        reference.write_text(''.join(f'import {name}\nprint({name}.model())\nprint({name}.errors())\n' for name in fixtures))
        expected = run([sys.executable, reference], env=env).stdout
        program = directory / 'program.py'
        program.write_text('from pyib_capi import call\n' + ''.join(
            f"print(call('{name}', '{method}', ()))\n" for name in fixtures for method in ('model', 'errors')))
        binary = directory / 'program'
        for frontend in ('bytecode', 'source-only'):
            run([pyib, program, binary], env={**env, 'PYIB_FRONTEND': frontend,
                'PYIB_CAPI_MODULES': json.dumps(modules)})
            actual = run([binary], env={**env, 'PYIB_GC_STRESS': '1'}).stdout
            assert actual == expected, (frontend, actual, expected)
    print('Core protocols, bytes, Unicode builders/formatting, repr/str, digit storage, locks, exceptions and vectorcall match CPython in both frontends')


if __name__ == '__main__':
    require_capi_reference()
    main()
