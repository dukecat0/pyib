#!/usr/bin/env python3
"""Compile genuine extension source against pyib and CPython and compare results.

The native driver also checks ownership, errors on separate OS threads, buffer
lifetimes, module state, and deep-copy conversion. PYIB_SANITIZE=1 instruments
both the native driver and extension sources linked by pyib.
"""
import json
import os
from pathlib import Path
import shlex
import subprocess
import sys
import sysconfig
import tempfile
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
from native_toolchain import compiler_command, runtime_c_sources, runtime_dependencies, runtime_include_flags


def require_capi_reference():
    """Run under the CPython that pyib's C API models, which is 3.12.

    `runtime/capi/Python.h` declares 3.12 and keeps its private helpers
    (`_PyTime_*`, `_PyLong_AsInt`, ...), which 3.13 moved out of the public
    headers, so the extensions these harnesses build only compare against a
    3.12 reference. Under another interpreter, re-run with PYIB_CAPI_PYTHON
    (for bytecode extraction too) or skip.
    """
    if sys.version_info[:2] == (3, 12):
        return
    reference = os.environ.get("PYIB_CAPI_PYTHON")
    if reference:
        env = dict(os.environ, PYIB_PYTHON=reference)
        env.pop("PYIB_CAPI_PYTHON")
        os.execvpe(reference, [reference, *sys.argv], env)
    print(f"SKIP C API checks: pyib's C API models CPython 3.12 and this is "
          f"{sys.version.split()[0]}; set PYIB_CAPI_PYTHON to a 3.12 interpreter")
    raise SystemExit(0)


ROOT = Path(__file__).resolve().parents[2]
FIXTURE = ROOT / "tests/capi/extension.c"
BODY = '''\
print(call('capi_demo', 'allocator_roundtrip', ()))
print(call('capi_demo', 'call_model', ()))
print(call('capi_demo', 'call_ownership', ()))
print(call('capi_demo', 'capsule_model', ()))
print(call('capi_demo', 'add', (12, 30)))
print(call('capi_demo', 'add', (-15, 8)))
print(call('capi_demo', 'record', ()))
print(call('capi_demo', 'describe', ('hé🙂',)))
print(call('capi_demo', 'describe', ('a\\x00b', 1.5)))
data = call('capi_demo', 'make_bytes', ())
print(call('capi_demo', 'buffer_sum', (data,)))
print(call('capi_demo', 'echo', (data,)))
print(call('capi_demo', 'echo', ([1, 2.5, None, True, ('é',)],)))
print(call('capi_demo', 'echo', ({'x': [1, 2], 3: False},)))
print(call('capi_demo', 'tick', ()))
print(call('capi_demo', 'tick', ()))
print(call('capi_demo', 'summarize', ([1, 2, 3],)))
print(call('capi_demo', 'summarize', (), {'label': 'named', 'values': [1, 2.5], 'factor': 3.0}))
print(call('capi_demo', 'summarize', ([1, 2],), {'enabled': False, 'label': 'off'}))
print(call('capi_demo', 'summarize', ([1, 2], 1.5), {'label': 'hé🙂'}))
print(call('capi_demo', 'positional', (7,), {'label': 'positional only'}))
print(call('capi_demo', 'positional', (7,), {'offset': 9}))
print(call('capi_demo', 'converted_label', (), {'count': 4, 'label': 'owned'}))
print(call('capi_demo', 'typed_options', (42,), {'enabled': False}))
print(call('capi_demo', 'typed_options', (42,), {'label': 'a\\x00b', 'converted': 'owned', 'items': [1]}))
print(call('capi_demo', 'typed_options', (), {'value': 42, 'label': 'utf8🙂'}))
print(call('capi_demo', 'capture', (1, 2)))
print(call('capi_demo', 'capture', (1, 2), {}))
print(call('capi_demo', 'capture', (1, 2), None))
print(call('capi_demo', 'capture', (), {'x': 7, 'é': [1, 2]}))
print(call('capi_demo', 'add', (12, 30), {}))
print(call('capi_demo', 'converter_live', ()))
print(call('capi_demo', 'buffer_info', (data,)))
print(call('capi_demo', 'buffer_view', (data,)))
print(call('capi_demo', 'parse_buffer', (data, 3)))
print(call('capi_demo', 'parse_text_buffer', ('a\\x00é',)))
print(call('capi_demo', 'parse_text_buffer', (None,)))
print(call('capi_demo', 'strided_info', ()))
print(call('capi_demo', 'counter_model', ('Counter', 3, 2)))
print(call('capi_demo', 'counter_model', ('HeapCounter', 10, -3)))
print(call('capi_demo', 'counter_attribute', ('Counter', 'count', 'set', 42)))
print(call('capi_demo', 'counter_attribute', ('HeapCounter', 'doubled', 'set', 24)))
print(call('capi_demo', 'counter_attribute', ('Counter', 'active', 'set', False)))
print(call('capi_demo', 'counter_attribute', ('HeapCounter', 'measure', 'set', 3.5)))
print(call('capi_demo', 'counter_attribute', ('Counter', 'label', 'set', {'owned': [1, 2]})))
print(call('capi_demo', 'counter_stats', ()))
print(call('capi_demo', 'exception_model', ()))
print(call('capi_demo', 'thread_roundtrip', ()))
print(call('capi_demo', 'callback_roundtrip', ()))
call('capi_demo', 'store', ({'keep': ['é', 42]},))
for i in range(6):
    transient = [i, i + 1]
    print(call('capi_demo', 'load', ()))
'''

# Exercise every gap in the optional O!, s#, O& and keyword-only p outputs.
for mask in range(16):
    options = [("items", [1, 2]), ("label", "a\x00b"), ("converted", "owned"), ("enabled", False)]
    kwargs = {key: value for index, (key, value) in reversed(list(enumerate(options))) if mask & (1 << index)}
    BODY += f"print(call('capi_demo', 'typed_options', (42,), {kwargs!r}))\n"

# A C wrapper preserves NULL versus explicit empty kwargs and returns owned
# references through CPython's ordinary extension calling convention.
REFERENCE_HELPER = '''\
import capi_demo
def call(module, method, args, kwargs=None):
    if not isinstance(args, tuple):
        raise TypeError('arguments must be a tuple')
    if kwargs is not None and not isinstance(kwargs, dict):
        raise TypeError('keywords must be a dictionary or None')
    if kwargs is not None and any(not isinstance(key, str) for key in kwargs):
        raise TypeError('keywords must be strings')
    result = capi_demo.invoke(method, args, kwargs)
    if isinstance(result, memoryview) and result.format == 'B' and result.ndim == 1:
        return result.tobytes()
    return result
'''
ARRAY_HELPER = '''
import numpy as np
_plain_call = call
def _copy_input(value):
    if isinstance(value, np.ndarray):
        return memoryview(value.copy(order='C'))
    if isinstance(value, np.generic):
        return memoryview(value)
    if isinstance(value, tuple):
        return tuple(_copy_input(item) for item in value)
    if isinstance(value, dict):
        return {key: _copy_input(item) for key, item in value.items()}
    return value
def _copy_output(value):
    if isinstance(value, tuple):
        return tuple(_copy_output(item) for item in value)
    if not isinstance(value, bytes):
        try:
            view = memoryview(value)
        except TypeError:
            pass
        else:
            try:
                return np.array(view, copy=True)
            finally:
                view.release()
    return value
def call(module, method, args, kwargs=None):
    return _copy_output(_plain_call(module, method, _copy_input(args), _copy_input(kwargs)))
'''
ARRAY_BODY = "import numpy as np\n"
for dtype in ("float64", "int64", "bool", "float16", "int8"):
    ARRAY_BODY += f"a = np.array([[1, 2, 3], [4, 5, 6], [7, 8, 9], [10, 11, 12]], dtype={dtype!r})\n"
    ARRAY_BODY += """\
print(call('capi_demo', 'buffer_info', (a,)))
print(call('capi_demo', 'buffer_bytes', (a,)))
copy = call('capi_demo', 'buffer_view', (a,))
print(call('capi_demo', 'buffer_info', (copy,)))
changed = call('capi_demo', 'writable_buffer', (a,))
print(call('capi_demo', 'buffer_info', (changed,)))
print(call('capi_demo', 'buffer_bytes', (changed,)))
print(call('capi_demo', 'buffer_bytes', (a,)))
print(call('capi_demo', 'buffer_info', (a.T,)))
print(call('capi_demo', 'buffer_bytes', (a.T,)))
print(call('capi_demo', 'buffer_bytes', (a[::2],)))
"""
ARRAY_BODY += """\
a = np.array(3.5)
print(call('capi_demo', 'buffer_info', (a,)))
print(call('capi_demo', 'buffer_bytes', (call('capi_demo', 'buffer_view', (a,)),)))
a = np.zeros((2, 0, 3))
print(call('capi_demo', 'buffer_info', (a,)))
print(call('capi_demo', 'buffer_bytes', (a,)))
print(call('capi_demo', 'buffer_info', (np.float64(1.5),)))
call('capi_demo', 'store', (np.array([1, 2, 3]),))
for i in range(5):
    temporary = np.zeros(100)
    print(call('capi_demo', 'buffer_bytes', (call('capi_demo', 'load', ()),)))
array = call('capi_demo', 'Counter', (), {'value': 42, 'label': 'custom exporter'})
print(call('capi_demo', 'buffer_info', (array,)))
print(call('capi_demo', 'buffer_bytes', (array,)))
array = call('capi_demo', 'HeapCounter', (17,))
print(call('capi_demo', 'buffer_bytes', (array,)))
print(call('capi_demo', 'counter_stats', ()))
"""
ERROR_CASES = [
    "call('capi_demo', 'callback_raises', ())",
    "call('capi_demo', 'custom_raise', ())",
    "call('capi_demo', 'summarize', ())",
    "call('capi_demo', 'summarize', (), {'factor': 3.0})",
    "call('capi_demo', 'summarize', ('not a list',))",
    "call('capi_demo', 'summarize', ([1], 2.0, True))",
    "call('capi_demo', 'summarize', ([1], 2.0), {'factor': 3.0})",
    "call('capi_demo', 'summarize', ([1],), {'unexpected': 1})",
    "call('capi_demo', 'summarize', ([1],), {1: 2})",
    "call('capi_demo', 'summarize', ([1],), {'factor\\x00ignored': 3.0})",
    "call('capi_demo', 'positional', (), {'value': 1})",
    "call('capi_demo', 'positional', (), {'': 1})",
    "call('capi_demo', 'converted_label', ('owned', 'not an int'))",
    "call('capi_demo', 'converted_label', ('owned', 2147483648))",
    "call('capi_demo', 'converted_label', (), {'label': 1})",
    "call('capi_demo', 'typed_options', (42,), {'items': None})",
    "call('capi_demo', 'typed_options', (42,), {'converted': 1})",
    "call('capi_demo', 'add', (1,), {'b': 2})",
    "call('capi_demo', 'tick', (), {'unexpected': 1})",
    "call('capi_demo', 'echo', (), {'value': 1})",
    "call('capi_demo', 'capture', (), [])",
    "call('capi_demo', 'capture', [])",
    "call('capi_demo', 'parse_buffer', ('not bytes',))",
    "call('capi_demo', 'parse_buffer', (call('capi_demo', 'make_bytes', ()), 'bad int'))",
    "call('capi_demo', 'writable_buffer', (call('capi_demo', 'make_bytes', ()),))",
    "call('capi_demo', 'Counter', ('not an integer',))",
    "call('capi_demo', 'HeapCounter', (), {'unknown': 1})",
    "call('capi_demo', 'counter_attribute', ('Counter', 'marker', 'set', 5))",
    "call('capi_demo', 'counter_attribute', ('HeapCounter', 'readonly', 'set', 5))",
    "call('capi_demo', 'counter_attribute', ('Counter', 'active', 'set', 1))",
    "call('capi_demo', 'counter_attribute', ('HeapCounter', 'count', 'set', None))",
    "call('capi_demo', 'counter_attribute', ('Counter', 'doubled', 'set', 7))",
    "call('capi_demo', 'counter_attribute', ('HeapCounter', 'doubled', 'delete'))",
    "call('capi_demo', 'counter_attribute', ('Counter', 'label', 'delete'))",
    "call('capi_demo', 'counter_attribute', ('HeapCounter', 'missing'))",
]


ERROR_CASES += [f"call('capi_demo', 'call_bad', ({code},))" for code in range(10)]
ERROR_CASES += [f"call('capi_demo', 'capsule_bad', ({code},))" for code in range(17)]


def run(command, **kwargs):
    result = subprocess.run([str(x) for x in command], text=True,
                            capture_output=True, timeout=180, **kwargs)
    if result.returncode:
        raise RuntimeError(f"{command!r} exited {result.returncode}:\n{result.stdout}{result.stderr}")
    return result


def disable_core_dumps():
    import resource
    resource.setrlimit(resource.RLIMIT_CORE, (0, 0))


def main():
    compiler = compiler_command()
    dependency_flags, dependency_sources = runtime_dependencies(ROOT)
    pyib = Path(os.environ.get("PYIB_BIN", ROOT / "target/release/pyib")).resolve()
    sanitize = os.environ.get("PYIB_SANITIZE") == "1"
    flags = (["-fsanitize=address,undefined,float-cast-overflow", "-fno-sanitize-recover=all",
              "-fno-omit-frame-pointer"] if sanitize else [])
    env = dict(os.environ)
    env.pop("PYIB_CAPI_MODULES", None)
    env.setdefault("ASAN_OPTIONS", "detect_leaks=0")
    with tempfile.TemporaryDirectory(prefix="pyib capi ") as temporary:
        directory = Path(temporary)
        binary = directory / "check"
        run([*compiler, *dependency_flags, "-std=gnu11", "-O1", "-g", "-pthread", *flags,
             "-ffunction-sections", "-fdata-sections",
             "-Wl,-dead_strip" if sys.platform == "darwin" else "-Wl,--gc-sections",
             *runtime_include_flags(ROOT),
             ROOT / "tests/capi/check.c", ROOT / "tests/capi/buffer_check.c", ROOT / "tests/capi/type_check.c",
             ROOT / "tests/capi/module_check.c", ROOT / "tests/capi/error_check.c",
             ROOT / "tests/capi/ndarray_check.c",
             ROOT / "tests/capi/phase_extension.c", FIXTURE,
             *runtime_c_sources(ROOT), *dependency_sources,
             *shlex.split(os.environ.get("LDFLAGS", "")), "-lm",
             *([] if sys.platform == "darwin" else ["-ldl"]), "-o", binary], env=env)
        print(run([binary], env=env).stdout.strip())
        print(run([binary], env={**env, "PYIB_GC_STRESS": "1"}).stdout.strip())
        for misuse in ("null", "attached", "save_twice", "get_detached", "error_detached",
                       "wrong_thread", "restore_twice", "callback_unbalanced", "callback_double_release",
                       "callback_detached_release", "callback_overflow", "callback_mismatch", "format_zero", "format_null",
                       "mem_malloc_detached", "mem_calloc_detached", "mem_realloc_detached", "mem_free_detached",
                       "obj_malloc_detached", "obj_calloc_detached", "obj_realloc_detached", "obj_free_detached",
                       "warn_detached", "unraisable_detached", "context_new_detached", "context_get_detached"):
            failed = subprocess.run([str(binary), "--thread-state-misuse", misuse],
                                    capture_output=True, text=True, env=env, timeout=30,
                                    preexec_fn=disable_core_dumps if os.name == "posix" else None)
            assert failed.returncode != 0 and "Fatal pyib C API error:" in failed.stderr, (misuse, failed)
        failed = subprocess.run([str(binary), "--large-array-scalar"],
                                capture_output=True, text=True, env=env, timeout=30)
        assert failed.returncode == 1 and 'int64 element is too large' in failed.stderr, failed
        if not pyib.is_file():
            raise RuntimeError("build pyib first with cargo build --release")
        config = json.loads(run([pyib, "--capi-config"], env=env).stdout)
        assert config["version"] == 3 and Path(config["runtime_archive"]).is_file()
        # Exercise separately compiled objects and C sources, including paths
        # containing spaces. No shell interpolation participates in the link.
        obj = directory / "extension object.o"
        run([*compiler, "-O2", *flags, "-I", config["include_dir"], "-c", FIXTURE, "-o", obj], env=env)
        archive = directory / "extension archive.a"
        run([*shlex.split(os.environ.get("AR", "ar")), "rcs", archive, obj], env=env)
        cpp = directory / "extension source.cpp"
        cpp.write_bytes(FIXTURE.read_bytes())
        script = directory / "program.py"
        script.write_text("from pyib_capi import call\n" + BODY)
        outputs = []
        for index, source in enumerate((obj, FIXTURE, archive, cpp)):
            extension_env = {**env, "PYIB_CAPI_MODULES": json.dumps({"capi_demo": str(source)})}
            output = directory / f"program{index}"
            run([pyib, script, output], env=extension_env)
            outputs.append(run([output], env=env).stdout)
            assert run([output], env={**env, "PYIB_GC_STRESS": "1"}).stdout == outputs[-1]
        assert all(output == outputs[0] for output in outputs), outputs
        source_env = {**env, "PYIB_CAPI_MODULES": json.dumps({"capi_demo": str(obj)}),
                      "PYIB_FRONTEND": "source-only"}
        source_binary = directory / "source frontend"
        run([pyib, script, source_binary], env=source_env)
        assert run([source_binary], env={**env, "PYIB_GC_STRESS": "1"}).stdout == outputs[0]
        reference_header = Path(sysconfig.get_path("include")) / "Python.h"
        if not reference_header.is_file():
            raise RuntimeError("CPython development headers are required for the differential check")
        shared = directory / ("capi_demo" + sysconfig.get_config_var("EXT_SUFFIX"))
        run([*compiler, "-shared", "-fPIC", "-I", reference_header.parent, FIXTURE,
             *(["-undefined", "dynamic_lookup"] if sys.platform == "darwin" else []), "-o", shared], env=env)
        reference = directory / "reference.py"
        reference.write_text(REFERENCE_HELPER + BODY)
        expected = run([sys.executable, reference], env=env).stdout
        assert outputs[0] == expected, (outputs[0], expected)
        print("C extension outputs match CPython (C/C++ source, object and archive linking)")
        phase = ROOT / "tests/capi/phase_extension.c"
        phase_shared = directory / ("phase_demo" + sysconfig.get_config_var("EXT_SUFFIX"))
        run([*compiler, "-shared", "-fPIC", "-I", reference_header.parent, phase,
             *(["-undefined", "dynamic_lookup"] if sys.platform == "darwin" else []),
             "-o", phase_shared], env=env)
        phase_body = ("print(call('phase_demo', 'read', ()))\n"
                      "print(call('phase_demo', 'increment', (3,)))\n"
                      "print(call('phase_demo', 'read', ()))\n")
        reference.write_text("import phase_demo\ndef call(module, method, args):\n"
                             "    return getattr(phase_demo, method)(*args)\n" + phase_body)
        phase_expected = run([sys.executable, reference], env=env).stdout
        script.write_text("from pyib_capi import call\n" + phase_body)
        for frontend in ("bytecode", "source-only"):
            run([pyib, script, binary], env={**env, "PYIB_FRONTEND": frontend,
                "PYIB_CAPI_MODULES": json.dumps({"phase_demo": str(phase)})})
            assert run([binary], env={**env, "PYIB_GC_STRESS": "1"}).stdout == phase_expected
        print("Multi-phase module execution and cached state match CPython")
        script.write_text("from pyib_capi import call\n" + ARRAY_BODY)
        reference.write_text(REFERENCE_HELPER + ARRAY_HELPER + ARRAY_BODY)
        expected_array = run([sys.executable, reference], env=env).stdout
        for frontend in ("bytecode", "source-only"):
            extension_env = {**env, "PYIB_CAPI_MODULES": json.dumps({"capi_demo": str(obj)}),
                             "PYIB_FRONTEND": frontend}
            run([pyib, script, binary], env=extension_env)
            result = run([binary], env={**env, "PYIB_GC_STRESS": "1"}).stdout
            if result != expected_array:
                from itertools import zip_longest
                for line, (actual, expected) in enumerate(zip_longest(result.splitlines(), expected_array.splitlines()), 1):
                    assert actual == expected, (frontend, line, actual, expected)
        print("Five array dtypes, scalar/empty shapes, transposes, slices and retained buffers match CPython/NumPy")
        # Typed buffers can also originate in extensions without importing NumPy
        # in the compiled program; dynamic truth checks still need array support.
        body = "value = call('capi_demo', 'zero_array', ())\nprint(bool(value), len(value))\n"
        script.write_text("from pyib_capi import call\n" + body)
        reference.write_text(REFERENCE_HELPER + ARRAY_HELPER + body)
        expected = run([sys.executable, reference], env=env).stdout
        for frontend in ("bytecode", "source-only"):
            run([pyib, script, binary], env={**extension_env, "PYIB_FRONTEND": frontend})
            assert run([binary], env=env).stdout == expected
        # Compare error types and converter cleanup against CPython.
        reference.write_text(REFERENCE_HELPER + "\nimport json\nerrors = []\n" +
            f"for expression in {ERROR_CASES!r}:\n" +
            "    try:\n        eval(expression)\n    except Exception as error:\n" +
            "        errors.append(type(error).__name__)\n    else:\n        errors.append('NO ERROR')\n" +
            "    assert capi_demo.converter_live() == 0\n" +
            "    assert capi_demo.counter_stats()[:2] == (0, 0)\nprint(json.dumps(errors))\n")
        expected_errors = json.loads(run([sys.executable, reference], env=env).stdout)
        for expression, error in zip(ERROR_CASES, expected_errors):
            assert error != "NO ERROR", expression
            script.write_text("from pyib_capi import call\n" + expression + "\n")
            extension_env = {**env, "PYIB_CAPI_MODULES": json.dumps({"capi_demo": str(obj)})}
            run([pyib, script, binary], env=extension_env)
            failed = subprocess.run([str(binary)], text=True, capture_output=True, env=env, timeout=30)
            assert failed.returncode == 1 and f"{error}:" in failed.stderr, (expression, error, failed)
        print(f"{len(ERROR_CASES)} argument, conversion and call errors match CPython")
        for method, error in (("raises", "ValueError"), ("bad_null", "SystemError"),
                              ("bad_result", "SystemError"), ("missing", "AttributeError")):
            script.write_text(f"from pyib_capi import call\ncall('capi_demo', '{method}', ())\n")
            extension_env = {**env, "PYIB_CAPI_MODULES": json.dumps({"capi_demo": str(obj)})}
            run([pyib, script, binary], env=extension_env)
            failed = subprocess.run([str(binary)], text=True, capture_output=True, env=env, timeout=30)
            assert failed.returncode == 1 and error in failed.stderr, failed
        for specification in ('{"bad-name":"x.o"}', '{"demo":"missing.o"}', '[]', 'not-json'):
            failed = subprocess.run([str(pyib), str(script), str(binary)], text=True, capture_output=True,
                                    env={**env, "PYIB_CAPI_MODULES": specification}, timeout=60)
            assert failed.returncode != 0 and "error:" in failed.stderr, failed
        failed = subprocess.run([str(pyib), "--jit", str(script)], text=True, capture_output=True,
                                env=extension_env, timeout=30)
        assert failed.returncode != 0 and "requires executable mode" in failed.stderr, failed
        print("C extension refusal and error propagation checks passed")


if __name__ == "__main__":
    require_capi_reference()
    main()
