#!/usr/bin/env python3
"""Compare bounded C integers and index slots with CPython.

PYIB_SANITIZE=1 instruments the native numeric/slot-ownership checker.
"""
import json
import os
from pathlib import Path
import subprocess
import sys
import sysconfig
import tempfile
from fuzz_capi import require_capi_reference, run
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
from native_toolchain import compiler_command, runtime_c_sources, runtime_dependencies, runtime_include_flags

ROOT = Path(__file__).resolve().parents[2]


def main():
    env = {key: value for key, value in os.environ.items()
           if key not in ('PYIB_CAPI_MODULES', 'PYIB_FRONTEND', 'PYTHONWARNINGS')}
    compiler = compiler_command(env=env)
    dependency_flags, dependency_sources = runtime_dependencies(ROOT)
    pyib = Path(env.get('PYIB_BIN', ROOT / 'target/release/pyib')).resolve()
    config = json.loads(run([pyib, '--capi-config'], env=env).stdout)
    fixture = ROOT / 'tests/capi/index_extension.c'
    with tempfile.TemporaryDirectory(prefix='pyib-index-') as temporary:
        directory = Path(temporary); native = directory / 'index_check'
        flags = ['-fsanitize=address,undefined,float-cast-overflow', '-fno-sanitize-recover=all',
                 '-fno-omit-frame-pointer'] if env.get('PYIB_SANITIZE') == '1' else []
        run([*compiler, *dependency_flags, '-std=gnu11', '-O1', '-g', '-pthread', *flags, '-ffunction-sections', '-fdata-sections',
             '-Wl,-dead_strip' if sys.platform == 'darwin' else '-Wl,--gc-sections',
             *runtime_include_flags(ROOT), ROOT / 'tests/capi/index_check.c',
             *runtime_c_sources(ROOT), *dependency_sources,
             '-lm', *([] if sys.platform == 'darwin' else ['-ldl']), '-o', native], env=env)
        run([native], env={**env, 'ASAN_OPTIONS': env.get('ASAN_OPTIONS', 'detect_leaks=0')})
        shared = directory / ('index_demo' + sysconfig.get_config_var('EXT_SUFFIX'))
        run([*compiler, '-shared', '-fPIC', '-I', sysconfig.get_path('include'), fixture,
             *(['-undefined', 'dynamic_lookup'] if sys.platform == 'darwin' else []), '-o', shared], env=env)
        obj = directory / 'index.o'
        run([*compiler, '-I', config['include_dir'], '-c', fixture, '-o', obj], env=env)
        reference = directory / 'reference.py'; reference.write_text('import index_demo\nprint(index_demo.model())\n')
        expected = run([sys.executable, reference], env=env).stdout
        program = directory / 'program.py'; program.write_text("from pyib_capi import call\nprint(call('index_demo', 'model', ()))\n")
        binary = directory / 'program'
        extension_env = {**env, 'PYIB_CAPI_MODULES': json.dumps({'index_demo': str(obj)})}
        for frontend in ('bytecode', 'source-only'):
            run([pyib, program, binary], env={**extension_env, 'PYIB_FRONTEND': frontend})
            actual = run([binary], env={**env, 'PYIB_GC_STRESS': '1'}).stdout
            assert actual == expected, (frontend, actual, expected)
        for code in range(17):
            selected = {**env, 'PYTHONWARNINGS': 'error'} if code == 14 else env
            reference.write_text(f'import index_demo\ntry: index_demo.bad({code})\n' +
                'except Exception as error: print(type(error).__name__)\n')
            error = run([sys.executable, reference], env=selected).stdout.strip(); assert error, code
            program.write_text(f"from pyib_capi import call\ncall('index_demo', 'bad', ({code},))\n")
            for frontend in ('bytecode', 'source-only'):
                run([pyib, program, binary], env={**extension_env, 'PYIB_FRONTEND': frontend})
                failed = subprocess.run([str(binary)], env=selected, capture_output=True, text=True, timeout=30)
                assert failed.returncode == 1 and error + ':' in failed.stderr, (code, error, failed)
    print('C API signed/unsigned boundaries, overflow flags, clipping and static/heap/inherited index slots match CPython in both frontends')


if __name__ == '__main__':
    require_capi_reference()
    main()
