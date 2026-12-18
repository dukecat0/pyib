#!/usr/bin/env python3
"""Compare pyib's explicit NumPy source API and copied outputs with real NumPy."""
import json
import os
from pathlib import Path
import subprocess
import sys
import sysconfig
import tempfile
import numpy as np
from fuzz_capi import require_capi_reference, run
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
from native_toolchain import compiler_command

ROOT = Path(__file__).resolve().parents[2]
HELPER = '''import numpy as np
import ndarray_demo
def _copy(value):
    if isinstance(value, np.ndarray): return value.copy(order='C')
    if isinstance(value, np.generic): raise BufferError('NumPy scalar is read-only')
    if isinstance(value, tuple): return tuple(_copy(item) for item in value)
    if isinstance(value, list): return [_copy(item) for item in value]
    if isinstance(value, dict): return {key: _copy(item) for key, item in value.items()}
    return value
def _encode(value):
    if isinstance(value, np.ndarray) and value.dtype == np.dtype('complex128'):
        return value.copy(order='C').reshape(-1).view('float64').reshape(value.shape + (2,)).copy()
    if isinstance(value, tuple): return tuple(_encode(item) for item in value)
    if isinstance(value, list): return [_encode(item) for item in value]
    if isinstance(value, dict): return {key: _encode(item) for key, item in value.items()}
    return value
def call_numpy(module, name, args, kwargs=None, array_dtypes=None):
    if not isinstance(args, tuple): raise TypeError('expected tuple')
    if kwargs is not None and not isinstance(kwargs, dict): raise TypeError('expected dictionary')
    args, kwargs = _copy(args), _copy(kwargs)
    if array_dtypes is not None:
        if not isinstance(array_dtypes, dict): raise TypeError('expected dtype dictionary')
        args = list(args)
        for key, dtype in array_dtypes.items():
            if not isinstance(dtype, str): raise TypeError('dtype must be a string')
            if dtype not in ('int32', 'complex128_pairs'): raise NotImplementedError('unsupported dtype override')
            if type(key) is int:
                if key < 0 or key >= len(args): raise IndexError('missing positional argument')
                value = args[key]
            elif isinstance(key, str):
                if kwargs is None or key not in kwargs: raise KeyError(key)
                value = kwargs[key]
            else: raise TypeError('invalid dtype key')
            if not isinstance(value, np.ndarray): raise TypeError('expected array')
            if dtype == 'complex128_pairs':
                if value.dtype != np.dtype('float64'): raise TypeError('expected float64 pairs')
                if value.ndim < 1 or value.shape[-1] != 2: raise ValueError('expected trailing pair axis')
                converted = value.view('complex128').reshape(value.shape[:-1]).copy()
            else:
                if value.dtype not in (np.dtype('int64'), np.dtype('int32')): raise TypeError('expected signed integer array')
                if np.any(value < -2147483648) or np.any(value > 2147483647): raise OverflowError('int32 overflow')
                converted = value.astype('int32')
            if type(key) is int: args[key] = converted
            else: kwargs[key] = converted
        args = tuple(args)
    result = getattr(ndarray_demo, name)(*args, **(kwargs or {}))
    return _encode((result, args, kwargs))
'''
BODY = "import numpy as np\n"
for dtype in ('float64', 'int64', 'float16', 'bool', 'int8'):
    BODY += f"a = np.array([[1, 2], [3, 4]], dtype={dtype!r})\n"
    BODY += """result, values, keywords = call_numpy('ndarray_demo', 'inspect', (a.T,))
print(result[0], result[1], result[2], keywords)
print(result[3])
print(values[0])
print(a)
"""
    BODY += """metadata, values, keywords = call_numpy('ndarray_demo', 'metadata', (a.T,))
print(metadata)
"""
BODY += """a = np.array([[1., 2.], [3., 4.], [5., 6.]])
result, values, keywords = call_numpy('ndarray_demo', 'mutate', (a[::2], 2.0))
print(result)
print(values[0])
print(a)
result, values, keywords = call_numpy('ndarray_demo', 'mutate', (), {'array': a, 'factor': 3.0})
print(result)
print(keywords['array'])
print(len(values), keywords['factor'])
print(a)
result, values, keywords = call_numpy('ndarray_demo', 'inspect', (np.array(3.5),), None)
print(result[1], values[0], keywords)
result, values, keywords = call_numpy('ndarray_demo', 'inspect', (np.zeros((2, 0, 3)),))
print(result[1], values[0], keywords)
result, values, keywords = call_numpy('ndarray_demo', 'inspect', (np.array([3., -4.]),))
array = values[0]
scalar = array[0]
print(scalar * 2, 2 * scalar, scalar + scalar, scalar - 1, scalar / 2)
print(abs(array[1]), scalar >= 3, array[1] < 0, array[1] == -4)
total = 0.0
for i in range(2):
    total += array[i] * array[i]
print(total)
a = np.array([[-2147483648, 0], [2147483646, -1]], dtype='int64')
result, values, keywords = call_numpy('ndarray_demo', 'bump_int32', (a.T,), None, {0: 'int32'})
print(result)
print(values[0])
print(a)
result, values, keywords = call_numpy('ndarray_demo', 'bump_int32', (), {'array': a}, {'array': 'int32'})
print(len(result), len(keywords['array']), result[:1])
print(result)
print(keywords['array'])
result, values, keywords = call_numpy('ndarray_demo', 'inspect', (np.zeros((2, 0, 3), dtype='int64'),), None, {0: 'int32'})
print(result[0], result[1], result[3], values[0])
result, values, keywords = call_numpy('ndarray_demo', 'inspect', (np.zeros(1),), None, None)
print(result[0], result[1])
a = np.array([[[1., 10.], [2., 20.]], [[3., 30.], [4., 40.]], [[5., 50.], [6., 60.]]])
result, values, keywords = call_numpy('ndarray_demo', 'inspect', (a[::2],), None, {0: 'complex128_pairs'})
print(result[0], result[1], result[2], len(values[0]))
print(result[3])
result, values, keywords = call_numpy('ndarray_demo', 'rotate_complex', (a[::2],), None, {0: 'complex128_pairs'})
print(result)
print(values[0])
print(a)
result, values, keywords = call_numpy('ndarray_demo', 'rotate_complex', (), {'array': a}, {'array': 'complex128_pairs'})
print(keywords['array'])
for pairs in (np.array([2., -3.]), np.zeros((0, 2)), np.zeros((2, 0, 2))):
    result, values, keywords = call_numpy('ndarray_demo', 'inspect', (pairs,), None, {0: 'complex128_pairs'})
    print(result[0], result[1], result[3])
for value, formats in ((np.array(3.5), None), (np.zeros((2, 0, 3)), None),
                       (np.zeros((2, 3), dtype='int64').T, {0: 'int32'}),
                       (np.zeros((2, 0), dtype='int64'), {0: 'int32'}),
                       (a[::2], {0: 'complex128_pairs'}),
                       (np.zeros((0, 2)), {0: 'complex128_pairs'}),
                       (np.zeros((2, 0, 2)), {0: 'complex128_pairs'}),
                       (np.array([2., -3.]), {0: 'complex128_pairs'})):
    metadata, values, keywords = call_numpy('ndarray_demo', 'metadata', (value,), None, formats)
    print(metadata)
"""
ERRORS = [
    "call_numpy('ndarray_demo', 'inspect', (np.array([1., 2., 3.]),), None, {0: 'complex128_pairs'})",
    "call_numpy('ndarray_demo', 'inspect', (np.array(3.5),), None, {0: 'complex128_pairs'})",
    "call_numpy('ndarray_demo', 'inspect', (np.zeros((2, 2), dtype='int64'),), None, {0: 'complex128_pairs'})",
    "call_numpy('ndarray_demo', 'inspect', (np.zeros((2, 2)),), None, {0: 'complex128'})",
    "call_numpy('ndarray_demo', 'rotate_complex', (np.zeros((2, 2)),))",
    "call_numpy('ndarray_demo', 'bump_int32', (np.array([2147483648], dtype='int64'),), None, {0: 'int32'})",
    "call_numpy('ndarray_demo', 'bump_int32', (np.array([-2147483649], dtype='int64'),), None, {0: 'int32'})",
    "call_numpy('ndarray_demo', 'bump_int32', (np.array([2147483647], dtype='int64'),), None, {0: 'int32'})",
    "call_numpy('ndarray_demo', 'bump_int32', (np.zeros(2),), None, {0: 'int32'})",
    "call_numpy('ndarray_demo', 'inspect', ([1, 2],), None, {0: 'int32'})",
    "call_numpy('ndarray_demo', 'inspect', (np.zeros(2),), None, {1: 'int32'})",
    "call_numpy('ndarray_demo', 'inspect', (np.zeros(2),), None, {-1: 'int32'})",
    "call_numpy('ndarray_demo', 'inspect', (), None, {'array': 'int32'})",
    "call_numpy('ndarray_demo', 'inspect', (np.zeros(2),), None, {True: 'int32'})",
    "call_numpy('ndarray_demo', 'inspect', (np.zeros(2),), None, {0: 'float64'})",
    "call_numpy('ndarray_demo', 'inspect', (np.zeros(2),), None, {0: 5})",
    "call_numpy('ndarray_demo', 'inspect', (np.zeros(2),), None, [])",
    "call_numpy('ndarray_demo', 'mutate', (np.array([1, 2], dtype='int64'), 2.0))",
    "call_numpy('ndarray_demo', 'inspect', (np.float64(1.5),))",
    "call_numpy('ndarray_demo', 'inspect', ([1, 2],))",
    "call_numpy('ndarray_demo', 'mutate', (None, 2.0))",
    "call_numpy('ndarray_demo', 'inspect', (np.zeros(2),), {'unknown': 1})",
    "call_numpy('ndarray_demo', 'inspect', [np.zeros(2)])",
    "call_numpy('ndarray_demo', 'inspect', (np.zeros(2),), 1)",
]


def main():
    env = {key: value for key, value in os.environ.items() if key not in ('PYIB_CAPI_MODULES', 'PYIB_FRONTEND')}
    compiler = compiler_command(env=env)
    pyib = Path(env.get('PYIB_BIN', ROOT / 'target/release/pyib')).resolve()
    config = json.loads(run([pyib, '--capi-config'], env=env).stdout)
    fixture = ROOT / 'tests/capi/ndarray_extension.c'
    with tempfile.TemporaryDirectory(prefix='pyib-numpy-source-') as temporary:
        directory = Path(temporary)
        shared = directory / ('ndarray_demo' + sysconfig.get_config_var('EXT_SUFFIX'))
        run([*compiler, '-shared', '-fPIC', '-I', sysconfig.get_path('include'), '-I', np.get_include(),
             *(['-undefined', 'dynamic_lookup'] if sys.platform == 'darwin' else []), fixture, '-o', shared], env=env)
        reference = directory / 'reference.py'; reference.write_text(HELPER + BODY)
        expected = run([sys.executable, reference], env=env).stdout
        script = directory / 'program.py'; script.write_text('from pyib_capi import call_numpy\n' + BODY)
        binary = directory / 'program'
        extension_env = {**env, 'PYIB_CAPI_MODULES': json.dumps({'ndarray_demo': str(fixture)})}
        for frontend in ('bytecode', 'source-only'):
            run([pyib, script, binary], env={**extension_env, 'PYIB_FRONTEND': frontend})
            actual = run([binary], env={**env, 'PYIB_GC_STRESS': '1'}).stdout
            assert actual == expected, (frontend, actual, expected)
        reference.write_text(HELPER + '\nimport json\nerrors=[]\n' +
            f'for expression in {ERRORS!r}:\n' +
            '    try: eval(expression)\n    except Exception as error: errors.append(type(error).__name__)\n' +
            '    else: errors.append("NO ERROR")\nprint(json.dumps(errors))\n')
        for expression, error in zip(ERRORS, json.loads(run([sys.executable, reference], env=env).stdout)):
            assert error != 'NO ERROR', expression
            script.write_text('from pyib_capi import call_numpy\nimport numpy as np\n' + expression + '\n')
            run([pyib, script, binary], env=extension_env)
            failed = subprocess.run([str(binary)], env=env, capture_output=True, text=True, timeout=30)
            assert failed.returncode == 1 and error + ':' in failed.stderr, (expression, error, failed)
    print('NumPy source API: five native dtypes, int32/complex128 pair encodings, copied outputs, scalar/empty shapes and refusals match CPython')


if __name__ == '__main__':
    require_capi_reference()
    main()
