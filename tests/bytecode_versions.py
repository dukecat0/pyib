#!/usr/bin/env python3
"""Native bytecode parity with the CPython running this harness (3.12–3.15).

PYIB_PYTHON is explicit so an installed 3.12 cannot mask a newer-version bug.
Run after cargo build --release; CI runs this for each supported interpreter.
"""
import importlib.util
import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
from types import SimpleNamespace
from unittest.mock import patch

ROOT = Path(__file__).resolve().parent.parent
PYIB = ROOT / 'target/release/pyib'
CASES = {
    'common_constants': '''
def nothing(): pass
def values(): return None, '', True, False, -1
print(nothing(), values())
for value in values():
    print(value, value is None, bool(value))
try:
    assert False, 'assertion'
except AssertionError as e:
    print(str(e))
''',
    'dynamic_sequences': '''
def add(a, b): return a + b
def multiply(a, b): return a * b
print(multiply([1, 2], 2), multiply(2, [1, 2]))
print(multiply(3, 2), multiply(2, 3))
print(multiply('ab', 2), multiply(2, 'ab'))
for value in [[1, 2], 3]:
    print(add(value, value))
''',
    'locals_defaults_keywords': '''
def f(a: int, b: int = 7):
    a += b
    x, y = a, b
    return x * 10 + y
print(f(3), f(b=2, a=4))
''',
    'closures_and_computed_calls': '''
def outer(n):
    def inner(x): return x + n
    return inner
print(outer(4)(5))
f = outer(8)
print(f(3))
''',
    'loops_and_comprehensions': '''
x = [i * i for i in range(6) if i % 2 == 0]
print(x)
print({i: i + 1 for i in range(3)})
print({i for i in range(3)})
print([i + j for i in range(2) for j in range(3)])
total = 0
for i in range(4):
    for j in range(3): total += i + j
print(total)
''',
    'truthiness_and_formatting': '''
for x in [0, 3, '', 'ok', [], [1]]:
    print(x and 7, x or 9, not x, bool(x))
print(f'{12!r}:{12:>4d}:{"hi"!s}')
''',
    'classes_and_enums': '''
from enum import Enum, Flag, auto
class C:
    def __init__(self, x=4): self.x = x
    def add(self, y): return self.x + y
class E(Enum):
    A = auto()
    B = auto()
class F(Flag):
    A = auto()
    B = auto()
print(C().add(y=3), E.A.value, E.B.value)
print(F.A.value, F.B.value)
class Boom(Exception): pass
try: raise Boom('caught')
except Boom as e: print(str(e))
''',
    'slices_and_stdlib_calls': '''
import os.path
x = [0, 1, 2, 3, 4]
print(x[1:], x[::-1], 'abcdef'[1:4:2])
x[1:3] = [7, 8, 9]
print(x)
print(os.path.join('/base', 'child'))
print('-'.join(['a', 'b']))
print('a b'.split())
''',
    'star_calls': '''
import os.path
def f(*rest): return sum(rest)
print(f(*[1, 2, 3]))
print(os.path.join('/base', *['a', 'b']))
''',
    'generators_and_builtin_guards': '''
def gen():
    yield 1
    yield from [2, 3]
print(list(gen()))
print(any(i > 2 for i in range(4)), all(i >= 0 for i in range(4)))

''',
    # From 3.13 a call's NULL follows its callee. After a plain attribute,
    # `super()` attribute or computed callee, a marker left above the value
    # claimed the next load as its call target: `xs[0](f, 6)` called `f`, and
    # `super().__init__(**kw)` called `self`.
    'null_after_computed_callees': '''
def double(value): return value * 2
def add(a, b): return a + b
def apply(callback, value): return callback(value)
def kept(callback): return [callback]
def returned(callback): return callback
def make_offset(delta):
    def offset(value): return value + delta
    def twice(fn, value): return fn(offset(value))
    return twice
class Base:
    def __init__(self, **kwargs): self.x = kwargs.get('x', 0)
class Child(Base):
    def __init__(self, y=1, **kwargs):
        self.y = y
        super().__init__(**kwargs)
        self.fns = [apply]
    def run(self): return self.fns[0](double, 1), returned(apply)(double, 2)
table = {'apply': apply}
print(kept(apply)[0](double, 6), returned(apply)(double, 7), table['apply'](double, 8))
print(make_offset(1)(double, 9), kept(add)[0](add(1, 2), 3))
child = Child(y=2, x=3)
print(child.x, child.y, child.run())
''',
    'exceptions_and_context_managers': '''
from pathlib import Path
p = Path('__PYIB_TEST_FILE__')
with p.open('w') as f:
    f.write('hello')
with p.open() as f:
    print(f.read())
try:
    raise ValueError('caught')
except ValueError as e:
    print(str(e))
finally:
    print('done')
''',
}


CASES['numeric_edges'] = (ROOT / 'tests/cases/numeric_edges.py').read_text(encoding='utf-8')
CASES['dict_iteration_edges'] = (ROOT / 'tests/cases/dict_iteration_edges.py').read_text(encoding='utf-8')
# Corpus programs whose calls depend on where 3.13+ puts the NULL slot.
for _name in ('dynamic_attributes', 'hf_config', 'kwargs_unpacking', 'function_target_dispatch'):
    CASES[_name] = (ROOT / 'tests/cases' / (_name + '.py')).read_text(encoding='utf-8')


class BytecodeVersionTests(unittest.TestCase):
    def test_common_constant_operand_decoding(self):
        spec = importlib.util.spec_from_file_location('pyib_bytecode', ROOT / 'src/python_bytecode.py')
        adapter = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(adapter)
        adapter.sys = SimpleNamespace(version_info=(3, 15))
        adapter.OFFSET_STRIDE = 32
        # Released 3.15 dis resolves literals. Older releases expose an index
        # for callable constants; it must remain unsupported outside a guard.
        operands = [(7, None, 'None'), (8, '', "''"), (9, True, 'True'),
                    (10, False, 'False'), (11, -1, '-1'),
                    (4, 4, '<built-in function any>'), (12, Ellipsis, 'Ellipsis')]
        instructions = [SimpleNamespace(opname='LOAD_COMMON_CONSTANT', arg=arg,
                                        argval=value, argrepr=label, offset=index * 2)
                        for index, (arg, value, label) in enumerate(operands)]
        with patch.object(adapter.dis, 'get_instructions', return_value=instructions):
            normalized = adapter.normalized_instructions(None, lambda i: vars(i).copy())
        self.assertEqual([i['opname'] for i in normalized],
                         ['LOAD_CONST'] * 5 + ['LOAD_COMMON_CONSTANT'] * 2)
        for item, (_, expected, _) in zip(normalized[:5], operands):
            self.assertEqual(type(item['argval']), type(expected))
            self.assertEqual(item['argval'], expected)
        self.assertEqual([i['offset'] for i in normalized],
                         [i.offset * 32 for i in instructions])

    def test_native_parity(self):
        self.assertIn(sys.version_info[:2], {(3, 12), (3, 13), (3, 14), (3, 15)})
        env = dict(os.environ, PYIB_PYTHON=sys.executable,
                   PYIB_FRONTEND='bytecode', PYIB_STRICT='1', PYTHONHASHSEED='0')
        with tempfile.TemporaryDirectory(prefix='pyib-bytecode-') as directory:
            directory = Path(directory)
            for name, source in CASES.items():
                with self.subTest(case=name, python=sys.version.split()[0]):
                    script = directory / (name + '.py')
                    binary = directory / name
                    source = source.replace('__PYIB_TEST_FILE__', str(directory / 'data.txt'))
                    script.write_text(source, encoding='utf-8')
                    expected = subprocess.run([sys.executable, str(script)], env=env,
                                              capture_output=True, timeout=30)
                    compiled = subprocess.run([str(PYIB), str(script), str(binary)],
                                              env=env, capture_output=True, timeout=30)
                    self.assertEqual(compiled.returncode, 0, compiled.stderr.decode())
                    actual = subprocess.run([str(binary)], env=env, capture_output=True, timeout=30)
                    self.assertEqual((actual.returncode, actual.stdout, actual.stderr),
                                     (expected.returncode, expected.stdout, expected.stderr))
                    stressed = subprocess.run([str(binary)], env=dict(env, PYIB_GC_STRESS='1'),
                                              capture_output=True, timeout=30)
                    self.assertEqual((stressed.returncode, stressed.stdout, stressed.stderr),
                                     (expected.returncode, expected.stdout, expected.stderr))
                    if not os.environ.get('PYIB_SANITIZE'):
                        jit = subprocess.run([str(PYIB), '--jit', str(script)], env=env,
                                             capture_output=True, timeout=30)
                        self.assertEqual((jit.returncode, jit.stdout, jit.stderr),
                                         (expected.returncode, expected.stdout, compiled.stderr + expected.stderr))

    def test_callable_numpy_module_values(self):
        # NumPy is a native registry module, so the bytecode-only CI jobs can
        # verify its callable values without installing the Python extension.
        source = """
import numpy as np
from numpy import float16 as Half
print(Half('0.5'), np.int8('3'), np.bool_(''), np.bool_('hello'))
print(np.dtype(Half), np.dtype('<f8'), np.dtype(np.int64))
print(np.half is np.float16, np.byte is np.int8)
"""
        expected = b'0.5 3 False True\nfloat16 float64 int64\nTrue True\n'
        env = dict(os.environ, PYIB_PYTHON=sys.executable,
                   PYIB_FRONTEND='bytecode', PYIB_STRICT='1')
        with tempfile.TemporaryDirectory(prefix='pyib-numpy-call-') as directory:
            script = Path(directory) / 'calls.py'
            binary = Path(directory) / 'calls'
            script.write_text(source, encoding='utf-8')
            compiled = subprocess.run([str(PYIB), str(script), str(binary)],
                                      env=env, capture_output=True, timeout=30)
            self.assertEqual(compiled.returncode, 0, compiled.stderr.decode())
            actual = subprocess.run([str(binary)], env=env, capture_output=True, timeout=30)
            self.assertEqual((actual.returncode, actual.stdout, actual.stderr), (0, expected, b''))
            if not os.environ.get('PYIB_SANITIZE'):
                for bitcode in (False, True):
                    with self.subTest(bitcode=bitcode):
                        mode = dict(env)
                        if bitcode:
                            mode['PYIB_JIT_BITCODE'] = '1'
                        actual = subprocess.run([str(PYIB), '--jit', str(script)],
                                                env=mode, capture_output=True, timeout=30)
                        self.assertEqual((actual.returncode, actual.stdout, actual.stderr),
                                         (0, expected, compiled.stderr))

    def test_explicit_interpreter_is_authoritative(self):
        # A typo must not quietly select a different installed Python.
        env = dict(os.environ, PYIB_PYTHON='/no/such/pyib-python', PYIB_FRONTEND='bytecode')
        proc = subprocess.run([str(PYIB), '--jit', str(ROOT / 'tests/cases/function.py')],
                              env=env, capture_output=True, timeout=30)
        self.assertNotEqual(proc.returncode, 0)
        self.assertEqual(proc.stdout, b'')

    @unittest.skipIf(sys.version_info < (3, 14), 'template strings require Python 3.14')
    def test_new_unsupported_syntax_is_refused(self):
        with tempfile.TemporaryDirectory(prefix='pyib-template-') as directory:
            script = Path(directory) / 'template.py'
            script.write_text("print(t'hello {1}')\n", encoding='utf-8')
            env = dict(os.environ, PYIB_PYTHON=sys.executable,
                       PYIB_FRONTEND='bytecode', PYIB_STRICT='1')
            proc = subprocess.run([str(PYIB), '--jit', str(script)], env=env,
                                  capture_output=True, timeout=30)
            self.assertNotEqual(proc.returncode, 0)
            self.assertIn(b'not lowered', proc.stderr)


if __name__ == '__main__':
    unittest.main()
