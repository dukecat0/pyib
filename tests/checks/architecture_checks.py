#!/usr/bin/env python3
"""Handoff contracts, emitted work removal and finalized-analysis regressions."""
from __future__ import annotations
import json
import os
import re
import subprocess
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
from suite_selection import resolve_case

ROOT = Path(__file__).resolve().parents[2]
PYIB = ROOT / "target/release/pyib"
ARTIFACTS = ROOT / "tests/.pyib_artifacts/architecture_checks"

def run(args, env):
    return subprocess.run(args, cwd=ROOT, env=env, capture_output=True, timeout=120)

def body(ir, name):
    found = re.search(r"^define[^\n]*@py_fn___main___" + name + r"\([^\n]*\{\n(.*?)^}", ir, re.M | re.S)
    if not found:
        # sanitize_ident replaces the ':' with '_', without adding a separator.
        found = re.search(r"^define[^\n]*@py_fn___main___?" + name + r"\([^\n]*\{\n(.*?)^}", ir, re.M | re.S)
    assert found, f"missing emitted function {name}"
    # A call the compiler cannot settle goes through a shared per-shape helper
    # (compiler/outline.rs), so the helpers a function calls are part of it.
    text = found.group(1)
    seen = set()
    pending = re.findall(r"@(pyib_call_shape_\d+)\(", text)
    while pending:
        helper = pending.pop()
        if helper in seen:
            continue
        seen.add(helper)
        shared = re.search(r"^define[^\n]*@" + re.escape(helper) + r"\([^\n]*\{\n(.*?)^}", ir, re.M | re.S)
        assert shared, f"missing call-shape helper {helper}"
        text += shared.group(1)
        pending.extend(re.findall(r"@(pyib_call_shape_\d+)\(", shared.group(1)))
    return text

def jit_supported(env):
    # Probe the binary rather than the environment: PYIB_SANITIZE controls the
    # build, so its current value need not describe the compiler being tested.
    script = ARTIFACTS / "jit_probe.py"
    script.write_text("print(42)\n")
    probe = run([str(PYIB), "--jit", str(script)], {**env, "PYIB_FRONTEND": "bytecode"})
    if probe.returncode == 1 and b"JIT is unavailable in a PYIB_SANITIZE=1 build" in probe.stderr:
        return False
    assert (probe.returncode, probe.stdout) == (0, b"42\n"), probe.stderr
    return True

def run_aot(script, env, name):
    binary = ARTIFACTS / name
    built = run([str(PYIB), str(script), str(binary)], env)
    assert built.returncode == 0, built.stderr
    actual = run([str(binary)], env)
    # Timing/fixpoint records are emitted by the compiler, whereas sanitizer
    # reports come from the executable. Keep both for the contract assertions.
    actual.stderr = built.stderr + actual.stderr
    return actual

def execute(script, env, name, jit):
    if jit:
        return run([str(PYIB), "--jit", str(script)], env)
    return run_aot(script, env, name)

# --- Runtime tag switches -------------------------------------------------
#
# An operation on a value whose tag is unknown at compile time goes through one
# total entry in runtime/protocol.c (emitted by src/compiler/protocol.rs), which
# answers every tag or raises CPython's TypeError. A runtime tag switch in the
# compiler is the bug class that entry replaces: a chain of `tag == TAG_X`
# arms whose last arm reads the payload as a list id or a number, so a kind
# nobody listed indexes the wrong table. The switches below existed when that
# rule was introduced. Each either selects an inline fast path for kinds the
# protocol also answers, or ends in a raise, a trap or a protocol call. The
# unknown-tag switches that defaulted to a list or number read (iteration,
# subscript, slice, contains, len, except matching, the walking builtins) were
# replaced by protocol calls then.
#
# The count per function is a ratchet. A new runtime tag compare outside
# protocol.rs fails this check. Route an unknown tag to the protocol instead.
# Or, if the switch is a fast path whose default arm calls the protocol or
# raises, raise its count here and say so in review. A count that drops must be
# lowered here, so the slack cannot hide a later switch.
TAG_SWITCHES = {
    'builtins/env.rs::emit_dict_method': 1,
    'builtins/numpy.rs::emit_array_abs': 1,
    'builtins/numpy.rs::emit_array_subscript': 1,
    'builtins/numpy.rs::emit_array_subscript_scalar': 1,
    'builtins/numpy.rs::emit_file_loader': 1,
    'builtins/numpy.rs::emit_np_arange': 1,
    'builtins/numpy.rs::emit_untyped_array_attribute': 1,
    'builtins/numpy.rs::emit_untyped_slice': 1,
    'builtins/pathlib.rs::emit_dynamic_truediv': 3,  # default arm calls the protocol
    'builtins/pathlib.rs::emit_path_truediv': 1,  # default arm calls the protocol
    'builtins/pathlib.rs::emit_wfile_method': 1,
    'builtins/re.rs::text_operand': 1,
    'builtins/stdlib.rs::call_os_getenvb': 2,
    'builtins/tk.rs::emit_tcl_trace_dispatch': 1,
    'codegen/dispatch.rs::emit_attribute_store_protocol': 1,
    'codegen/dispatch.rs::emit_int_variant_call': 2,  # default arm calls the tagged function
    'codegen/dispatch.rs::emit_lookup_with_getattr': 2,
    'codegen/dispatch.rs::emit_object_or_builtin_method': 3,
    'codegen/dispatch.rs::emit_raw_attribute_store': 1,
    'codegen/dispatch.rs::emit_untyped_array_method': 1,
    'codegen/dispatch.rs::emit_untyped_slice_attribute': 1,
    'codegen/inst.rs::emit_inst': 18,
    'codegen/numeric.rs::coerce_complex': 4,
    'codegen/numeric.rs::emit_scalar_neg': 4,
    'codegen/numeric.rs::emit_unary_number': 1,  # default arm calls the protocol
    'codegen/numeric.rs::emit_untyped_number_arm': 1,
    'codegen/numeric.rs::refuse_bigint': 1,
    'emit/builtin_types.rs::emit_container_type_call': 1,
    'emit/builtin_types.rs::emit_native_class_name': 1,
    'emit/calls.rs::emit_binary_subscr': 6,  # default arm calls the protocol
    'emit/calls.rs::emit_numeric_conversion': 3,
    'emit/calls.rs::emit_plain_store_subscr': 4,  # default arm calls the protocol
    'emit/calls.rs::emit_shared_method': 1,
    'emit/calls.rs::emit_store_subscr': 1,
    'emit/calls.rs::emit_untyped_list_subscript': 1,  # default arm calls the protocol
    'emit/dicts.rs::emit_dict_or_list_pop': 1,
    'emit/dunder.rs::emit_object_hash_function': 1,
    'emit/dunder.rs::emit_tuple_protocol_function': 1,
    'emit/equality.rs::emit_deep_equal_call': 2,
    'emit/exceptions.rs::emit_checked_integer_result': 1,
    'emit/exceptions.rs::emit_exception_instance': 1,
    'emit/exceptions.rs::emit_exception_message': 1,
    'emit/exceptions.rs::emit_release_handled_exception': 1,
    'emit/exceptions.rs::emit_restore_exception': 1,
    'emit/generators.rs::emit_dynamic_iterable': 1,
    'emit/generators.rs::emit_next': 1,
    'emit/iteration.rs::emit_dict_iteration_check': 1,
    'emit/lists.rs::emit_iter_item': 3,  # default arm calls the protocol
    'emit/lists.rs::emit_list_index_value': 1,
    'emit/lists.rs::emit_list_slice_operands': 3,  # default arm calls the protocol
    'emit/lists.rs::emit_plain_list_slice_operands': 2,  # default arm calls the protocol
    'emit/lists.rs::emit_sequence_slice_operands': 1,
    'emit/lists.rs::emit_slice_object_operands': 1,
    'emit/objects.rs::emit_class_load_const': 1,
    'emit/objects.rs::emit_class_or_object_load_const': 1,
    'emit/objects.rs::emit_dynamic_load_attr': 1,
    'emit/objects.rs::emit_function_call_with_targets': 1,
    'emit/objects.rs::emit_instance_dispatch_class': 1,
    'emit/objects.rs::emit_instantiate_dynamic': 1,
    'emit/objects.rs::emit_method_receiver_class': 1,
    'emit/objects.rs::emit_namedtuple_attribute': 1,
    'emit/objects.rs::emit_object_load_attr': 5,
    'emit/objects.rs::emit_property_load': 1,
    'emit/objects.rs::emit_property_modify': 2,
    'emit/objects.rs::emit_require_object': 1,
    'emit/objects.rs::emit_store_attr': 1,
    'emit/objects.rs::emit_store_plain_attr': 3,
    'emit/ops.rs::emit_binary_op': 2,
    'emit/ops.rs::emit_binary_op_operands': 6,
    'emit/ops.rs::emit_binary_op_settled': 2,  # default arm calls the protocol
    'emit/ops.rs::emit_checked_scalar_arithmetic': 1,
    'emit/ops.rs::emit_checked_scalar_division': 1,
    'emit/ops.rs::emit_contains_dynamic': 3,  # default arm calls the protocol
    'emit/ops.rs::emit_contains_op': 1,
    'emit/ops.rs::emit_divmod_divisor_check': 1,
    'emit/ops.rs::emit_divmod_operand_checks': 1,
    'emit/ops.rs::emit_dynamic_add': 5,
    'emit/ops.rs::emit_instance_dunder_with': 1,
    'emit/ops.rs::emit_numeric_result_tag': 2,
    'emit/ops.rs::emit_refuse_bigint_operands': 2,
    'emit/ops.rs::emit_shift_value': 2,
    'emit/printing.rs::emit_percent_arg_dispatch': 1,
    'emit/runtime_methods.rs::emit_install_runtime_method': 1,
    'emit/runtime_methods.rs::emit_method_call_branches': 1,
    'emit/runtime_methods.rs::emit_refuse_runtime_method_value': 1,
    'emit/runtime_methods.rs::emit_runtime_method_call': 4,
    'emit/runtime_methods.rs::lookup_class': 1,
    'emit/sets.rs::emit_iterable_as_set': 3,
    'emit/string_methods.rs::emit_string_method': 1,
    'emit/thread_local.rs::emit_ensure_local_receiver': 1,
    'emit/thread_local.rs::emit_local_initializers': 1,
    'types.rs::boxed': 1,
}

def tag_switch_sites():
    """Count runtime tag dispatches per (file, function) in src/compiler."""
    dispatch = re.compile(r"\b(build_int_compare|build_switch|emit_tag_in)\(")
    sites = {}
    compiler_dir = ROOT / "src/compiler"
    for path in sorted(compiler_dir.rglob("*.rs")):
        if path.name == "protocol.rs":
            continue
        rel = path.relative_to(compiler_dir).as_posix()
        lines = path.read_text(encoding="utf-8").splitlines()
        function = "?"
        for number, line in enumerate(lines):
            found = re.match(r"\s*(?:pub(?:\([a-z]+\))?\s+)?fn\s+(\w+)", line)
            if found:
                function = found.group(1)
            if not dispatch.search(line) or "fn emit_tag_in" in line:
                continue
            # `emit_tag_in` is always a runtime tag test. A compare or a switch
            # is one when its operands put a runtime tag against a `TAG_*` kind.
            window = " ".join(lines[number:number + 6])
            if "emit_tag_in(" not in line and (
                    "tag" not in window.lower() or not re.search(r"\bTAG_[A-Z_]+", window)):
                continue
            key = f"{rel}::{function}"
            sites[key] = sites.get(key, 0) + 1
    return sites

def check_tag_switches():
    sites = tag_switch_sites()
    problems = []
    for key, count in sorted(sites.items()):
        allowed = TAG_SWITCHES.get(key)
        if allowed is None:
            problems.append(f"{key}: new runtime tag switch ({count} compare(s)); "
                            "route an unknown tag to runtime/protocol.c")
        elif count > allowed:
            problems.append(f"{key}: {count} runtime tag compares, {allowed} allowed; "
                            "route an unknown tag to runtime/protocol.c")
        elif count < allowed:
            problems.append(f"{key}: {count} runtime tag compares, {allowed} allowed; "
                            "lower its count in TAG_SWITCHES")
    for key in sorted(set(TAG_SWITCHES) - set(sites)):
        problems.append(f"{key}: no runtime tag switch left; remove it from TAG_SWITCHES")
    assert not problems, "runtime tag switches outside src/compiler/protocol.rs:\n  " + "\n  ".join(problems)

def main():
    if sys.argv[1:] == ["--list-tag-switches"]:
        for key, count in sorted(tag_switch_sites().items()):
            print(f"    {key!r}: {count},")
        return 0
    check_tag_switches()
    ARTIFACTS.mkdir(parents=True, exist_ok=True)
    env = dict(os.environ)
    for key in ("PYIB_NO_OPT", "PYIB_EMIT_IR", "PYIB_TIMINGS", "PYIB_JIT_BITCODE", "PYIB_NO_BITCODE", "PYIB_DISABLE_NEW_OPTIMIZATIONS"):
        env.pop(key, None)
    jit = jit_supported(env)
    # Sanitizer builds have only the instrumented archive. Keep their AOT,
    # generic/specialized, source-frontend and emitted-IR checks active.
    bitcode_modes = (False, True) if jit else (False,)
    if not jit:
        print("note: sanitizer build -- using AOT; JIT and runtime bitcode unavailable")
    checks = 1  # check_tag_switches above
    for fixture in ("architecture_contracts.py", "architecture_analysis.py", "source_dict_literals.py",
                    "native_rich/dispatch_architecture.py"):
        script = ROOT / "tests" / fixture if fixture.startswith("native_rich/") else resolve_case(fixture)
        expected = run([sys.executable, str(script)], env)
        assert expected.returncode == 0, expected.stderr
        for bitcode in bitcode_modes:
            selected = {**env, "PYIB_FRONTEND": "bytecode", "PYIB_GC_STRESS": "1"}
            selected["PYIB_JIT_BITCODE" if bitcode else "PYIB_NO_BITCODE"] = "1"
            for generic in (False, True):
                settings = {**selected, **({"PYIB_DISABLE_NEW_OPTIMIZATIONS": "1"} if generic else {})}
                mode = "bitcode" if bitcode else "archive"
                name = script.stem + "_" + mode + ("_generic" if generic else "_specialized")
                actual = execute(script, settings, name, jit)
                assert (actual.returncode, actual.stdout) == (0, expected.stdout), (fixture, actual.stderr, actual.stdout, expected.stdout)
                checks += 1
                if jit:
                    actual = run_aot(script, settings, name)
                    assert (actual.returncode, actual.stdout) == (0, expected.stdout), (fixture, actual.stderr, actual.stdout)
                    checks += 1
    script = ROOT / "tests/cases/source_dict_literals.py"
    expected = run([sys.executable, str(script)], env)
    actual = execute(script, {**env, "PYIB_FRONTEND": "source-only"}, "source_dict_literals_source", jit)
    assert (actual.returncode, actual.stdout) == (0, expected.stdout), actual.stderr
    checks += 1
    # Narrow IR assertions use unoptimized archive IR, before LLVM can hide
    # the compiler's decision by inlining or deleting an entire function.
    shapes = ARTIFACTS / "shapes.py"
    shapes.write_text('''def scalar(n):
    xs = [n, n + 1]
    alias = xs
    return alias[0] + xs[-1] + len(alias)
def counts(n):
    d = {"x": 1}
    return d["x"] + n
class A:
    def method(self):
        return 3
class B:
    def method(self):
        return 4
def mono():
    a = A()
    return a.method()
print(scalar(2), counts(2), mono())
''')
    ir = {}
    for generic in (False, True):
        settings = {**env, "PYIB_FRONTEND": "bytecode", "PYIB_NO_OPT": "1", "PYIB_NO_BITCODE": "1"}
        if generic: settings["PYIB_DISABLE_NEW_OPTIMIZATIONS"] = "1"
        name = "shapes_generic" if generic else "shapes_specialized"
        if jit:
            actual = execute(shapes, settings, name, jit)
            assert (actual.returncode, actual.stdout) == (0, b"7 3 3\n"), (actual.stderr, actual.stdout)
        actual = run_aot(shapes, settings, name)
        assert (actual.returncode, actual.stdout) == (0, b"7 3 3\n"), (actual.stderr, actual.stdout)
        binary = ARTIFACTS / name
        ir[generic] = binary.with_suffix(".ll").read_text()
    assert "call double @pyib_list_new" not in body(ir[False], "scalar")
    assert "call double @pyib_list_new" in body(ir[True], "scalar")
    assert "llvm.sadd.with.overflow.i64" in body(ir[False], "counts")
    assert "pyib_int_binary" in body(ir[False], "counts")
    assert "add_concat" not in body(ir[False], "counts")
    assert "add_concat" in body(ir[True], "counts")
    assert "dispatch_hit" not in body(ir[False], "mono")
    assert "dispatch_hit" in body(ir[True], "mono")
    checks += 6
    # An attribute set on a function somewhere makes every untyped attribute
    # access branch on whether the receiver is a function. The attribute name
    # is a runtime str only that arm needs; built before the branch, it was a
    # string allocation per instance attribute read and store, which cost
    # binary_trees and chaos more than half their time.
    attrs = ARTIFACTS / "attr_names.py"
    attrs.write_text("""class Node:
    def __init__(self, left=None, right=None):
        self.left = left
        self.right = right
def make(d):
    return Node(make(d - 1), make(d - 1)) if d > 0 else Node()
def count(node):
    if node.left is None:
        return 1
    return 1 + count(node.left) + count(node.right)
def tagged(fn):
    fn.marked = True
    return fn
@tagged
def helper():
    return 1
print(count(make(3)), helper.marked)
""")
    settings = {**env, "PYIB_FRONTEND": "bytecode", "PYIB_NO_OPT": "1", "PYIB_NO_BITCODE": "1"}
    actual = run_aot(attrs, settings, "attr_names")
    assert (actual.returncode, actual.stdout) == (0, b"15 True\n"), (actual.stderr, actual.stdout)
    attr_ir = (ARTIFACTS / "attr_names").with_suffix(".ll").read_text()
    for function in ("Node___init__", "count"):
        label, callers = "entry", []
        for line in body(attr_ir, function).splitlines():
            found = re.match(r"^([A-Za-z0-9_.]+):", line)
            if found:
                label = found.group(1)
            elif "@pyib_str_new(" in line:
                callers.append(label)
        assert callers and all(block.startswith("function_attr_") for block in callers), (function, callers)
    checks += 1
    chain = ARTIFACTS / "long_chain.py"
    chain.write_text("def f0(n):\n    return n + 1\n" + "".join(
        f"def f{i}(n):\n    return f{i-1}(n)\n" for i in range(1, 100)) + "print(f99(2))\n")
    actual = execute(chain, {**env, "PYIB_FRONTEND": "source-only", "PYIB_TIMINGS": "1"}, "long_chain", jit)
    assert (actual.returncode, actual.stdout) == (0, b"3\n"), actual.stderr
    records = [json.loads(line.removeprefix(b"pyib-timing ")) for line in actual.stderr.splitlines() if line.startswith(b"pyib-timing ")]
    assert any(r.get("converged") and r.get("unit_caps") == 0 for r in records), records
    assert all(r.get("caps", 0) == 0 for r in records), records
    assert any(r.get("phase") == "codegen_facts" and r.get("calls") == 1 for r in records), records
    checks += 1
    error_cases = [
        ("uncaught_eq", "class Bomb:\n    def __eq__(self, other):\n        raise ValueError('boom')\nx = Bomb()\ny = Bomb()\nprint(x == y)\nprint('after')\n", b"ValueError"),

        ("unsupported_list", "a=[1]\na -= [1]\nprint(a)\n", b"list -= is not supported"),
    ]
    import importlib.util
    if importlib.util.find_spec("numpy") is not None:
        error_cases.append(("unsupported_array", "import numpy as np\ndef add(v):\n    v <<= 2\n    return v\nfunctions = [add]\nprint(functions[0](np.array([1,2])))\nprint('after')\n", b"array <<= is not supported"))
    else:
        print("note: 4 array-refusal checks skipped -- numpy unavailable")
    for name, text, message in error_cases:
        path = ARTIFACTS / (name + ".py"); path.write_text(text)
        for bitcode in bitcode_modes:
            settings = {**env, "PYIB_FRONTEND": "bytecode", ("PYIB_JIT_BITCODE" if bitcode else "PYIB_NO_BITCODE"): "1"}
            if jit:
                actual = execute(path, settings, name + str(bitcode), jit)
                assert actual.returncode == 1 and message in actual.stderr and b"after" not in actual.stdout, (name, actual.stderr, actual.stdout)
                checks += 1
            actual = run_aot(path, settings, name + str(bitcode))
            assert actual.returncode == 1 and message in actual.stderr, (name, actual.stderr)
            assert b"after" not in actual.stdout, (name, actual.stdout)
            checks += 1
    print(f"{checks} architecture contract and emitted-IR checks passed")
    return 0

if __name__ == "__main__":
    raise SystemExit(main())
