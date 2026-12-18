#!/usr/bin/env python3
"""Compare the C warning/cleanup subset with CPython's diagnostics.

PYIB_SANITIZE=1 instruments the native ownership/registry checker.
"""
import json
import os
from pathlib import Path
import re
import subprocess
import sys
import sysconfig
import tempfile
from fuzz_capi import require_capi_reference, run
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
from native_toolchain import compiler_command, runtime_c_sources, runtime_dependencies, runtime_include_flags

ROOT = Path(__file__).resolve().parents[2]
HELPER = '''import diagnostics_demo
# Supply one stable extension caller outside __main__, without a source line.
scope = {'__name__': 'extension_control', 'diagnostics_demo': diagnostics_demo}
exec(compile("def call(module, name, args):\\n    return getattr(diagnostics_demo, name)(*args)\\n", '<capi-reference>', 'exec'), scope)
call = scope['call']
'''
BODY = '''print(call('diagnostics_demo', 'warn', (0, 'default category')))
print(call('diagnostics_demo', 'warn', (2, 'repeat')))
print(call('diagnostics_demo', 'warn', (2, 'repeat')))
print(call('diagnostics_demo', 'warn', (1, 'user notice')))
print(call('diagnostics_demo', 'warn', (6, 'custom notice')))
'''
for code in (3, 4, 8, 9, 10, 11, 12, 13, 14):
    BODY += f"print(call('diagnostics_demo', 'warn', ({code}, 'explicit category {code}', 1)))\n"
BODY += '''print(call('diagnostics_demo', 'warn', (2, 'explicit repeat', 1)))
print(call('diagnostics_demo', 'warn', (2, 'explicit repeat', 1)))
print(call('diagnostics_demo', 'warn', (2, 'nonpositive level', 0, 0)))
print(call('diagnostics_demo', 'warn', (2, 'negative level', 0, -1)))
print(call('diagnostics_demo', 'unraisable', (0, 1)))
print(call('diagnostics_demo', 'unraisable', (1, 0)))
print(call('diagnostics_demo', 'unraisable', (2, 2)))
print(call('diagnostics_demo', 'unraisable', (3, 1)))
print(call('diagnostics_demo', 'warning_cleanup', ()))
'''


def canonical(stderr):
    # WarnEx cannot recover compiled Python frames. Compare emitted categories,
    # messages and occurrence counts independently of the source location.
    stderr = re.sub(r'(?m)^Traceback \(most recent call last\):\n  File "<capi-reference>", line 2, in call\n', '', stderr)
    return re.sub(r'(?m)^[^:\n]+:-?\d+: ', '', stderr)


def execute(command, env):
    return subprocess.run([str(item) for item in command], env=env, capture_output=True, text=True, timeout=60)


def main():
    env = {key: value for key, value in os.environ.items()
           if key not in ('PYIB_CAPI_MODULES', 'PYIB_FRONTEND', 'PYTHONWARNINGS')}
    compiler = compiler_command(env=env)
    dependency_flags, dependency_sources = runtime_dependencies(ROOT)
    pyib = Path(env.get('PYIB_BIN', ROOT / 'target/release/pyib')).resolve()
    config = json.loads(run([pyib, '--capi-config'], env=env).stdout)
    fixture = ROOT / 'tests/capi/diagnostics_extension.c'
    with tempfile.TemporaryDirectory(prefix='pyib-diagnostics-') as temporary:
        directory = Path(temporary)
        native = directory / 'diagnostics_check'
        flags = ['-fsanitize=address,undefined,float-cast-overflow', '-fno-sanitize-recover=all',
                 '-fno-omit-frame-pointer'] if env.get('PYIB_SANITIZE') == '1' else []
        run([*compiler, *dependency_flags, '-std=gnu11', '-O1', '-g', '-pthread', *flags,
             '-ffunction-sections', '-fdata-sections',
             '-Wl,-dead_strip' if sys.platform == 'darwin' else '-Wl,--gc-sections',
             *runtime_include_flags(ROOT),
             ROOT / 'tests/capi/diagnostics_check.c', *runtime_c_sources(ROOT), *dependency_sources,
             '-lm', *([] if sys.platform == 'darwin' else ['-ldl']), '-o', native], env=env)
        checked = run([native], env={**env, 'ASAN_OPTIONS': env.get('ASAN_OPTIONS', 'detect_leaks=0')})
        assert checked.stderr.count('OwnedWarning: owned category') == 2, checked
        assert 'native.Failure: instance message' in checked.stderr and 'MemoryError\n' in checked.stderr, checked
        shared = directory / ('diagnostics_demo' + sysconfig.get_config_var('EXT_SUFFIX'))
        run([*compiler, '-shared', '-fPIC', '-I', sysconfig.get_path('include'), fixture,
             *(['-undefined', 'dynamic_lookup'] if sys.platform == 'darwin' else []), '-o', shared], env=env)
        obj = directory / 'diagnostics.o'
        run([*compiler, '-I', config['include_dir'], '-c', fixture, '-o', obj], env=env)
        reference = directory / 'reference.py'
        program = directory / 'program.py'
        binary = directory / 'program'
        extension_env = {**env, 'PYIB_CAPI_MODULES': json.dumps({'diagnostics_demo': str(obj)})}
        reference.write_text(HELPER + BODY)
        program.write_text('from pyib_capi import call\n' + BODY)
        for frontend in ('bytecode', 'source-only'):
            run([pyib, program, binary], env={**extension_env, 'PYIB_FRONTEND': frontend})
            for action in (None, 'default', 'always', 'ignore'):
                selected = env if action is None else {**env, 'PYTHONWARNINGS': action}
                expected = execute([sys.executable, reference], selected)
                actual = execute([binary], {**selected, 'PYIB_GC_STRESS': '1'})
                assert expected.returncode == actual.returncode == 0, (frontend, action, expected, actual)
                assert actual.stdout == expected.stdout, (frontend, action, actual.stdout, expected.stdout)
                assert canonical(actual.stderr) == canonical(expected.stderr), (frontend, action, actual.stderr, expected.stderr)
        # Warning-to-error conversion, including NumPy's cleanup fallback.
        expressions = [f"call('diagnostics_demo', 'warn', ({code}, 'raised warning'))" for code in (0, 1, 2, 6)]
        expressions += ["call('diagnostics_demo', 'warn', (7, 'bad category'))"]
        for expression in expressions:
            reference.write_text(HELPER + 'try:\n    ' + expression +
                '\nexcept Exception as error:\n    print(type(error).__name__)\n')
            selected = {**env, 'PYTHONWARNINGS': 'error'}
            expected = run([sys.executable, reference], env=selected).stdout.strip()
            assert expected, ('reference must reject the call', expression)
            for frontend in ('bytecode', 'source-only'):
                program.write_text('from pyib_capi import call\n' + expression + '\n')
                run([pyib, program, binary], env={**extension_env, 'PYIB_FRONTEND': frontend})
                failed = execute([binary], selected)
                assert failed.returncode == 1 and expected + ':' in failed.stderr, (expression, expected, failed)
        body = "print(call('diagnostics_demo', 'warning_cleanup', ()))\n"
        reference.write_text(HELPER + body); program.write_text('from pyib_capi import call\n' + body)
        expected = execute([sys.executable, reference], {**env, 'PYTHONWARNINGS': 'error'})
        for frontend in ('bytecode', 'source-only'):
            run([pyib, program, binary], env={**extension_env, 'PYIB_FRONTEND': frontend})
            actual = execute([binary], {**env, 'PYTHONWARNINGS': 'error', 'PYIB_GC_STRESS': '1'})
            assert actual.returncode == expected.returncode == 0 and actual.stdout == expected.stdout, (actual, expected)
            assert canonical(actual.stderr) == canonical(expected.stderr), (actual.stderr, expected.stderr)
        for expression, extra, error in (
            ("call('diagnostics_demo', 'warn', (2, 'stack', 0, 2))", {}, 'NotImplementedError'),
            ("call('diagnostics_demo', 'explicit_registry', ())", {}, 'NotImplementedError'),
            ("call('diagnostics_demo', 'warn', (5, 'non-warning category'))", {}, 'TypeError'),
            ("call('diagnostics_demo', 'warn', (2, 'filter'))", {'PYTHONWARNINGS': 'ignore::RuntimeWarning'}, 'NotImplementedError')):
            program.write_text('from pyib_capi import call\n' + expression + '\n')
            run([pyib, program, binary], env=extension_env)
            failed = execute([binary], {**env, **extra})
            assert failed.returncode == 1 and error + ':' in failed.stderr, failed
    print('C API warnings, default suppression, policies and unraisable cleanup match CPython in both frontends')


if __name__ == '__main__':
    require_capi_reference()
    main()
