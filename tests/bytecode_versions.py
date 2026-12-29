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
    # 3.13 moved NULL above the callable. A computed callee (`xs[0](...)`,
    # `f(a)(b)`) and `super().f(*args, **kw)` keep the marker after it.
    'null_after_callee': '''
class Base:
    def __init__(self, *args, **kwargs):
        self.args = args
        self.kwargs = kwargs
class Child(Base):
    def __init__(self, *args, **kwargs):
        super().__init__(*args, **kwargs)
c = Child(1, 2, flag=True)
print(c.args, c.kwargs)
def double(value): return value * 2
def increase(value): return value + 1
def pair(callback, value): return callback(value)
table = [pair, double]
print(table[0](double, 6), table[1](5))
print({'f': increase}['f'](4))
def make(n):
    def add(x): return x + n
    return add
print(make(2)(make(3)(1)))
class Holder:
    def __init__(self): self.fns = [increase, double]
h = Holder()
print(h.fns[1](h.fns[0](3)))
print(getattr(h, 'fns')[0](9))
''',
}


CASES['numeric_edges'] = (ROOT / 'tests/cases/numeric_edges.py').read_text(encoding='utf-8')
CASES['dict_iteration_edges'] = (ROOT / 'tests/cases/dict_iteration_edges.py').read_text(encoding='utf-8')
CASES['function_target_dispatch'] = (ROOT / 'tests/cases/function_target_dispatch.py').read_text(encoding='utf-8')
CASES['kwargs_unpacking'] = (ROOT / 'tests/cases/kwargs_unpacking.py').read_text(encoding='utf-8')
CASES['stdlib_pure_fallback'] = (ROOT / 'tests/cases/stdlib_pure_fallback.py').read_text(encoding='utf-8')
CASES['del_globals'] = (ROOT / 'tests/cases/del_globals.py').read_text(encoding='utf-8')
CASES['base_exception'] = (ROOT / 'tests/cases/base_exception.py').read_text(encoding='utf-8')


class BytecodeVersionTests(unittest.TestCase):
    def test_common_constant_operand_decoding(self):
        spec = importlib.util.spec_from_file_location('pyib_bytecode', ROOT / 'src/python_bridge/python_bytecode.py')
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

    def test_async_315_normalization(self):
        spec = importlib.util.spec_from_file_location('pyib_bytecode', ROOT / 'src/python_bridge/python_bytecode.py')
        adapter = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(adapter)
        adapter.sys = SimpleNamespace(version_info=(3, 15))
        adapter.OFFSET_STRIDE = 32
        code = SimpleNamespace(co_name='f', co_cellvars=(), co_freevars=())
        orig_stack_effect = adapter.dis.stack_effect
        orig_opmap = adapter.dis.opmap

        def fake_stack_effect(opcode, oparg=None, *, jump=None):
            if opcode == orig_opmap['END_SEND']:
                return -2
            if opcode == orig_opmap['GET_ITER']:
                return 1
            return orig_stack_effect(opcode, oparg, jump=jump)

        def insn(opname, arg=None, argval=None, argrepr='', offset=0, is_jump_target=False):
            return SimpleNamespace(
                opname=opname,
                opcode=orig_opmap.get(opname, 0),
                arg=arg,
                argval=argval,
                argrepr=argrepr,
                offset=offset,
                is_jump_target=is_jump_target,
            )

        def run(instructions):
            with patch.object(adapter.dis, 'get_instructions', return_value=instructions), \
                 patch.object(adapter.dis, 'stack_effect', side_effect=fake_stack_effect):
                return adapter.normalized_instructions(code, lambda i: vars(i).copy())

        # `await f(x)` with a local callable: PUSH_NULL after GET_AWAITABLE
        # must become (LOAD_CONST None, SWAP 2) in place instead of hoisting
        # before LOAD_FAST f.
        await_local = [
            insn('LOAD_FAST', 0, 'f', 'f', 0),
            insn('LOAD_FAST', 1, 'x', 'x', 2),
            insn('CALL', 1, 1, '', 4),
            insn('GET_AWAITABLE', 0, 0, '', 6),
            insn('PUSH_NULL', None, None, '', 8),
            insn('LOAD_COMMON_CONSTANT', 7, None, 'None', 10),
            insn('SEND', 3, 20, 'to 20', 12),
            insn('YIELD_VALUE', 1, 1, '', 14),
            insn('RESUME', 3, 3, '', 16),
            insn('JUMP_BACKWARD_NO_INTERRUPT', 3, 12, 'to 12', 18),
            insn('END_SEND', None, None, '', 20, is_jump_target=True),
        ]
        normalized = run(await_local)
        self.assertEqual(
            [i['opname'] for i in normalized],
            ['LOAD_FAST', 'LOAD_FAST', 'CALL', 'GET_AWAITABLE', 'LOAD_CONST', 'SWAP',
             'LOAD_CONST', 'SEND', 'YIELD_VALUE', 'RESUME', 'JUMP_BACKWARD_NO_INTERRUPT',
             'END_SEND', 'SWAP', 'POP_TOP'],
        )
        self.assertEqual(normalized[4]['argval'], None)
        self.assertEqual(normalized[5]['arg'], 2)
        self.assertEqual(normalized[5]['offset'], 8 * 32 + 1)

        # `async for`: PUSH_NULL after GET_ANEXT follows the same layout.
        anext_seq = [
            insn('GET_ANEXT', None, None, '', 0),
            insn('PUSH_NULL', None, None, '', 2),
            insn('LOAD_COMMON_CONSTANT', 7, None, 'None', 4),
            insn('SEND', 1, 8, 'to 8', 6),
            insn('END_SEND', None, None, '', 8, is_jump_target=True),
        ]
        self.assertEqual(
            [i['opname'] for i in run(anext_seq)],
            ['GET_ANEXT', 'LOAD_CONST', 'SWAP', 'LOAD_CONST', 'SEND', 'END_SEND', 'SWAP', 'POP_TOP'],
        )

        # `async with` prologue [1, 3, 2, 3, 2, 0] lowers to BEFORE_ASYNC_WITH + COPY 1.
        def prologue(args):
            return [
                insn('COPY', args[0], args[0], '', 0),
                insn('LOAD_SPECIAL', args[1], args[1], '', 2),
                insn('SWAP', args[2], args[2], '', 4),
                insn('SWAP', args[3], args[3], '', 6),
                insn('LOAD_SPECIAL', args[4], args[4], '', 8),
                insn('CALL', args[5], args[5], '', 10),
                insn('WITH_EXCEPT_START', None, None, '', 12),
            ]

        async_with = run(prologue([1, 3, 2, 3, 2, 0]))
        self.assertEqual(
            [i['opname'] for i in async_with],
            ['BEFORE_ASYNC_WITH', 'COPY', 'NOP', 'NOP', 'NOP', 'NOP', 'NOP', 'WITH_EXCEPT_START'],
        )
        self.assertEqual(async_with[-1]['arg'], 5)

        sync_with = run(prologue([1, 1, 2, 3, 0, 0]))
        self.assertEqual(sync_with[0]['opname'], 'BEFORE_WITH')
        self.assertEqual(sync_with[1]['opname'], 'COPY')

        with self.assertRaises(ValueError):
            run(prologue([1, 9, 2, 3, 0, 0]))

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
