use crate::compiler::CodeUnit;
use serde::Deserialize;
use serde_json::Value;
use std::error::Error;
use std::io;
use std::path::Path;
use std::process::Command;

#[cfg(test)]
mod bigint_tests {
    use super::*;
    use serde_json::json;

    #[test]
    fn bridge_preserves_literals_beyond_cpython_decimal_safety_limit() {
        let digits = "1234567890".repeat(500);
        let path = std::env::temp_dir().join(format!("pyib_bigint_transport_{}.py", std::process::id()));
        std::fs::write(&path, format!("x = ({digits}, -{digits})\n")).unwrap();
        let result = extract_code_units(&path);
        std::fs::remove_file(&path).unwrap();
        let units = result.expect("compiler integer transport has no decimal digit limit");
        let expected = json!([{"__pyib_bigint__": digits}, {"__pyib_bigint__": format!("-{digits}")}]);
        assert!(units.iter().flat_map(|unit| &unit.instructions)
            .any(|instruction| instruction.opname == "LOAD_CONST" && instruction.argval == expected));
    }

    #[test]
    fn bridge_normalization_marks_large_ints_recursively_not_bools_or_floats() {
        let start = EXTRACT_SCRIPT.find("def normalize(value):").unwrap();
        let end = EXTRACT_SCRIPT.find("def convert_instruction(instruction):").unwrap();
        let script = format!("import json\n{}\nprint(json.dumps(normalize([True, False, 9007199254740991, -9007199254740991, 9007199254740992, -9007199254740992, 2**60, (10**100, [-10**100]), 9007199254740992.0])))", &EXTRACT_SCRIPT[start..end]);
        let output = Command::new("python3").args(["-S", "-c", &script]).output().unwrap();
        assert!(output.status.success(), "{}", String::from_utf8_lossy(&output.stderr));
        let actual: Value = serde_json::from_slice(&output.stdout).unwrap();
        let huge = format!("1{}", "0".repeat(100));
        assert_eq!(actual, json!([true, false, 9007199254740991i64, -9007199254740991i64,
            9007199254740992i64, -9007199254740992i64, 1152921504606846976i64,
            [{"__pyib_bigint__": huge}, [{"__pyib_bigint__": format!("-{huge}")}]],
            9007199254740992.0]));
    }
}

#[derive(Debug, serde::Serialize, Deserialize, Clone)]
pub struct PyInstruction {
    pub opname: String,
    pub arg: Option<i64>,
    pub argval: Value,
    pub argrepr: String,
    pub offset: usize,
}

#[derive(Debug, serde::Serialize, Deserialize, Clone, PartialEq, Eq)]
pub struct ExceptionEntry {
    pub start: usize,
    pub end: usize,
    pub target: usize,
    pub depth: usize,
    pub lasti: bool,
}

#[derive(Debug, Deserialize)]
struct ExtractedCodeUnit {
    name: String,
    #[serde(default)]
    simple_name: String,
    #[serde(default)]
    module: String,
    #[serde(default)]
    is_module_body: bool,
    #[serde(default)]
    is_package: bool,
    arg_count: usize,
    #[serde(default)]
    positional_count: Option<usize>,
    #[serde(default)]
    posonly_count: usize,
    #[serde(default)]
    method_default_globals: std::collections::HashMap<String, String>,
    #[serde(default)]
    method_default_error: Option<String>,
    #[serde(default)]
    method_decorator_global: Option<String>,
    #[serde(default)]
    runtime_class_bindings: Vec<String>,
    #[serde(default)]
    vararg_name: Option<String>,
    #[serde(default)]
    kwarg_name: Option<String>,
    #[serde(default)]
    is_generator: bool,
    #[serde(default)]
    stack_size: usize,
    varnames: Vec<String>,
    #[serde(default)]
    freevars: Vec<String>,
    #[serde(default)]
    doc: Option<String>,
    instructions: Vec<PyInstruction>,
    #[serde(default)]
    exception_table: Vec<ExceptionEntry>,
}

const EXTRACT_SCRIPT: &str = concat!(
    include_str!("python_bytecode.py"),
    include_str!("python_packages.py"),
    include_str!("python_overloads.py"),
    include_str!("python_namedtuples.py"),
    include_str!("python_descriptors.py"),
    include_str!("python_class_specs.py"),
    include_str!("python_dataclasses.py"),
    include_str!("python_defaults.py"),
    r#"
import ast
import dis
import json
import os
import sys

# These are compiler input/output, not runtime int(str) calls. Preserve every
# digit even when source exceeds CPython's configurable conversion limit.
sys.set_int_max_str_digits(0)


# Normalize known CPython dialects before the Rust analyses see them. Keep a
# version fence: unknown future bytecode must not silently acquire 3.12 meaning.
if sys.implementation.name != "cpython" or sys.version_info[:2] not in SUPPORTED_VERSIONS:
    sys.stderr.write(
        "PYIB_VERSION_MISMATCH %d.%d\n" % (sys.version_info[0], sys.version_info[1])
    )
    raise SystemExit(3)


def normalize(value):
    # bool subclasses int: keep its language/runtime tag before classifying ints.
    if isinstance(value, bool):
        return value
    if isinstance(value, int):
        if -(1 << 63) <= value < (1 << 63) and int(float(value)) == value:
            return value
        return {"__pyib_bigint__": str(value)}
    if isinstance(value, (float, str)) or value is None:
        return value
    if isinstance(value, (tuple, list)):
        return [normalize(item) for item in value]
    # A set literal is constant-folded to a frozenset the module loads and
    # `SET_UPDATE`s. Handing it over as its elements *in this interpreter's
    # iteration order* is what makes the compiled program's table come out the
    # way CPython's does -- the order is a property of the hashes, and here we
    # are running the interpreter whose hashes they are.
    if isinstance(value, (set, frozenset)):
        return [normalize(item) for item in value]
    # A bytes constant goes over as its byte values, tagged so it can never be
    # mistaken for a list or a str; `lower_const` builds it with `bytes(...)`.
    if isinstance(value, bytes):
        return {"__pyib_bytes__": list(value)}
    # A complex constant (`0j`, or one the peephole folded) would otherwise go
    # over as `repr(value)` -- indistinguishable from the *string* `"0j"`. The
    # tag is what `const_from` in src/ir/lower.rs looks for.
    if isinstance(value, complex):
        return {"__pyib_complex__": [value.real, value.imag]}
    # `...` is a value in its own right: as `repr` it would be the string
    # "Ellipsis", which indexing could not tell from one. See `lower_const`.
    if value is Ellipsis:
        return {"__pyib_ellipsis__": True}
    return repr(value)


def convert_instruction(instruction):
    return {
        "opname": instruction.opname,
        "arg": instruction.arg,
        "argval": normalize(instruction.argval),
        "argrepr": instruction.argrepr or "",
        "offset": instruction.offset,
    }


def exception_table(code_obj):
    try:
        entries = dis.Bytecode(code_obj).exception_entries
    except AttributeError:
        return []
    return [
        {
            "start": bytecode_offset(e.start),
            "end": bytecode_offset(e.end),
            "target": bytecode_offset(e.target),
            "depth": e.depth,
            "lasti": bool(e.lasti),
        }
        for e in entries
    ]


CO_VARARGS = 0x04
CO_VARKEYWORDS = 0x08
CO_GENERATOR = 0x20
CO_COROUTINE = 0x80


def vararg_name(code_obj):
    """The `*args` parameter's name, or None.

    It sits in `co_varnames` right after the positional and keyword-only
    parameters, so its index is not `co_argcount` whenever there are
    keyword-only ones.
    """
    if not code_obj.co_flags & CO_VARARGS:
        return None
    index = code_obj.co_argcount + code_obj.co_kwonlyargcount
    if index >= len(code_obj.co_varnames):
        return None
    return code_obj.co_varnames[index]


def kwarg_name(code_obj):
    """The `**kwargs` parameter's name, or None."""
    if not code_obj.co_flags & CO_VARKEYWORDS:
        return None
    index = code_obj.co_argcount + code_obj.co_kwonlyargcount
    if code_obj.co_flags & CO_VARARGS:
        index += 1
    if index >= len(code_obj.co_varnames):
        return None
    return code_obj.co_varnames[index]


def convert_code(code_obj, module, is_package, seen, rename_from="", rename_to=""):
    original = getattr(code_obj, "co_qualname", code_obj.co_name)
    # Sibling units of one scope can share a qualname -- two genexps in the
    # same expression are both `<genexpr>` -- and pyib keys every table by
    # this name, where a collision would make the second construction build
    # the first one's body. Compiler-generated names (whose *simple* name is
    # one of the `<...>` spellings no program can reference) get a numeric
    # suffix in code-object order, which is the order their MAKE_FUNCTIONs
    # run. A repeated *written* name keeps its spelling: two defs of one name
    # are Python's shadowing, and keeping the last of them is deliberate --
    # see tests/cases/redefinition.py.
    #
    # A rename has to reach a renamed unit's *children*: CPython derives a
    # nested unit's qualname from the parent's original path (`<genexpr>.8`'s
    # child is `<genexpr>.<genexpr>`, whatever the parent was renamed to), so
    # the prefix is rewritten on the way down -- which is also what keeps the
    # lowerer's scope-based resolution able to find the child at all.
    display = original
    if rename_from and original.startswith(rename_from):
        display = rename_to + original[len(rename_from):]
    count = seen.get(original, 0)
    qualname = display
    if count and code_obj.co_name.startswith("<"):
        qualname = display + "." + str(count)
    seen[original] = count + 1
    units = [
        {
            # Qualified by module *and* by enclosing scope, so neither two
            # modules' `greet` nor two classes' `__init__` can collide.
            "name": module + ":" + qualname,
            "module": module,
            "simple_name": code_obj.co_name,
            "is_module_body": original == "<module>",
            # Relative imports resolve against the importing module's package,
            # which is the module itself for a package's __init__ and its
            # parent otherwise -- so the compiler needs to know which this is.
            "is_package": is_package,
            "arg_count": code_obj.co_argcount + code_obj.co_kwonlyargcount,
            "positional_count": code_obj.co_argcount,
            "posonly_count": code_obj.co_posonlyargcount,
            "vararg_name": vararg_name(code_obj),
            "kwarg_name": kwarg_name(code_obj),
            # A generator suspends and resumes, so its frame outlives each call
            # and cannot live in allocas like every other unit's.
            "is_generator": bool(code_obj.co_flags & (CO_GENERATOR | CO_COROUTINE)),
            "stack_size": code_obj.co_stacksize,
            "varnames": list(code_obj.co_varnames),
            # The names this unit closes *over*, in the order the enclosing
            # unit pushes their cells before `MAKE_FUNCTION`. A `LOAD_DEREF`
            # names its variable, and this is what turns that name into the
            # slot the cell arrived in -- the one fact about a closure that
            # cannot be recovered from the nested unit's own bytecode.
            "freevars": list(code_obj.co_freevars),
            "instructions": normalized_instructions(code_obj, convert_instruction),
            "exception_table": exception_table(code_obj),
        }
    ]

    # Each scope counts its own repeats, so a child's siblings cannot shift
    # another scope's numbering.
    children = {}
    for const in code_obj.co_consts:
        if hasattr(const, "co_code"):
            units.extend(convert_code(const, module, is_package, children,
                                      original + ".", qualname + "."))

    # A genexp that closes over its scope's variables is a generator, and a
    # generator has no function value to carry a closure. Its cells arrive
    # instead as a second parameter, `.closure`, which the enclosing unit's
    # lowering passes beside the iterable (see `PendingGenexp::cells`).
    if (code_obj.co_name == "<genexpr>" and code_obj.co_freevars
            and code_obj.co_flags & CO_GENERATOR):
        unit = units[0]
        unit["arg_count"] += 1
        unit["positional_count"] += 1
        unit["varnames"].insert(code_obj.co_argcount, ".closure")

    return units


class EraseAnnotations(ast.NodeTransformer):
    """Remove annotations, which pyib has no way to read.

    Not just tidying -- each of these was a wrong answer:

    * A bare `x: int` exists only to write `__annotations__`, so compiling it
      means evaluating an arbitrary typing expression (`Tuple[Union[int, str],
      ...]`) to fill a dict nothing can read, and emitting SETUP_ANNOTATIONS
      to hold it.
    * A function annotation sets MAKE_FUNCTION's 0x04 flag and pushes its own
      operands, which shifts the defaults tuple away from where the compiler
      looks for it -- so `def f(a, b: int = 7)` read its defaults off the
      annotations instead.

    `from __future__ import annotations` already turns annotations into strings
    that are never evaluated, so erasing them is what the common case does
    anyway.
    """

    def visit_AnnAssign(self, node):
        self.generic_visit(node)
        if node.value is None:
            return None
        return ast.copy_location(
            ast.Assign(targets=[node.target], value=node.value), node
        )

    def visit_FunctionDef(self, node):
        self.generic_visit(node)
        node.returns = None
        args = node.args
        for arg in [*args.posonlyargs, *args.args, *args.kwonlyargs]:
            arg.annotation = None
        for arg in (args.vararg, args.kwarg):
            if arg is not None:
                arg.annotation = None
        return node

    visit_AsyncFunctionDef = visit_FunctionDef

    def generic_visit(self, node):
        filled = {
            field: bool(getattr(node, field))
            for field in ("body", "orelse", "finalbody")
            if isinstance(getattr(node, field, None), list)
        }
        node = super().generic_visit(node)
        for field, had_statements in filled.items():
            # Removing the only statement in a block leaves it empty, which the
            # compiler rejects. Only a block that *had* statements can end up
            # illegally empty: a `try`/`finally` has an empty `orelse` to begin
            # with, and giving it one would mean an `else` with no `except`.
            if had_statements and not getattr(node, field):
                setattr(node, field, [ast.copy_location(ast.Pass(), node)])
        return node


# Builtins pyib can call but not hold as a value, by the arity a value of
# them is called with: `sorted(xs, key=len)`, `map(int, parts)`. A use of one
# of these names anywhere but a call's callee becomes a one-argument lambda,
# which pyib passes around like any function -- unless the module binds the
# name itself, in which case it is that binding and is left alone.
# Types (`str`, `int`, `list`, ...) are not here: they are values already, and
# `isinstance(x, list)` must keep receiving the type.
BUILTIN_VALUES = ("len", "abs", "repr", "ord", "chr", "hex", "sorted", "reversed", "sum", "any",
                  "all", "min", "max", "round", "iter", "hash", "id", "next")


class WrapBuiltinValues(ast.NodeTransformer):
    def __init__(self, tree):
        bound = set()
        for node in ast.walk(tree):
            if isinstance(node, ast.Name) and isinstance(node.ctx, (ast.Store, ast.Del)):
                bound.add(node.id)
            elif isinstance(node, (ast.FunctionDef, ast.AsyncFunctionDef, ast.ClassDef)):
                bound.add(node.name)
            elif isinstance(node, ast.arg):
                bound.add(node.arg)
            elif isinstance(node, (ast.Import, ast.ImportFrom)):
                for alias in node.names:
                    bound.add((alias.asname or alias.name).split(".")[0])
            elif isinstance(node, ast.ExceptHandler) and node.name:
                bound.add(node.name)
            elif isinstance(node, (ast.Global, ast.Nonlocal)):
                bound.update(node.names)
        self.wrap = set(BUILTIN_VALUES) - bound

    def visit_Call(self, node):
        # The callee is a call, not a value; its arguments may be values.
        if isinstance(node.func, ast.Name):
            node.args = [self.visit(arg) for arg in node.args]
            node.keywords = [self.visit(keyword) for keyword in node.keywords]
            return node
        return self.generic_visit(node)

    def visit_Name(self, node):
        if node.id not in self.wrap or not isinstance(node.ctx, ast.Load):
            return node
        parameter = "_pyib_value"
        body = ast.Call(func=ast.Name(id=node.id, ctx=ast.Load()),
                        args=[ast.Name(id=parameter, ctx=ast.Load())], keywords=[])
        arguments = ast.arguments(posonlyargs=[], args=[ast.arg(arg=parameter)], vararg=None,
                                  kwonlyargs=[], kw_defaults=[], kwarg=None, defaults=[])
        return ast.copy_location(ast.Lambda(args=arguments, body=body), node)


class BoundMethodKeys(ast.NodeTransformer):
    """`key=obj.method` -- `max(scores, key=scores.get)` -- as
    `key=lambda v: obj.method(v)`. pyib has no bound-method values, and a
    lambda is a function value it does have; the receiver is a plain name
    read when the key is called, which is the same object here. Module
    members (`key=operator.itemgetter`-style names) and builtin types
    (`key=str.lower`) are left alone."""

    TYPES = {"str", "int", "float", "bool", "list", "dict", "set", "tuple", "bytes", "object"}

    def __init__(self, tree):
        self.modules = set()
        for node in ast.walk(tree):
            if isinstance(node, ast.Import):
                for alias in node.names:
                    self.modules.add((alias.asname or alias.name).split(".")[0])

    def visit_keyword(self, node):
        self.generic_visit(node)
        value = node.value
        if (node.arg == "key" and isinstance(value, ast.Attribute) and isinstance(value.ctx, ast.Load)
                and isinstance(value.value, ast.Name) and value.value.id not in self.modules
                and value.value.id not in self.TYPES):
            parameter = "_pyib_key"
            body = ast.Call(func=value, args=[ast.Name(id=parameter, ctx=ast.Load())], keywords=[])
            arguments = ast.arguments(posonlyargs=[], args=[ast.arg(arg=parameter)], vararg=None,
                                      kwonlyargs=[], kw_defaults=[], kwarg=None, defaults=[])
            node.value = ast.copy_location(ast.Lambda(args=arguments, body=body), value)
        return node


class FunctoolsLite(ast.NodeTransformer):
    """The `functools` most programs use, without the module (pyib has no
    source for it): `reduce` calls a helper added to the module, and the
    `lru_cache`/`cache`/`wraps` decorators are removed -- caching changes how
    often a pure function runs, not what it returns, and `wraps` copies
    metadata. Applied only when every use of the module is one of those
    and no `cache_info`/`cache_clear` is read; otherwise the program is left
    alone and the import refuses as before. The import is dropped."""

    SUPPORTED = {"reduce", "lru_cache", "cache", "wraps", "partial"}
    DECORATORS = {"lru_cache", "cache", "wraps"}

    def __init__(self, tree):
        self.module_names = set()
        self.member_names = {}
        for node in ast.walk(tree):
            if isinstance(node, ast.Import):
                for alias in node.names:
                    if alias.name == "functools":
                        self.module_names.add(alias.asname or alias.name)
            elif isinstance(node, ast.ImportFrom) and node.module == "functools" and node.level == 0:
                for alias in node.names:
                    self.member_names[alias.asname or alias.name] = alias.name
        self.applies = bool(self.module_names or self.member_names) and self.check(tree)
        self.needs_helper = False
        self.needs_partial = False

    def member(self, node):
        """Which functools member `node` names, if it names one."""
        if isinstance(node, ast.Attribute) and isinstance(node.value, ast.Name) \
                and node.value.id in self.module_names:
            return node.attr
        if isinstance(node, ast.Name) and node.id in self.member_names:
            return self.member_names[node.id]
        return None

    def check(self, tree):
        if any(member not in self.SUPPORTED for member in self.member_names.values()):
            return False
        for node in ast.walk(tree):
            if isinstance(node, ast.Attribute) and node.attr in ("cache_info", "cache_clear", "cache_parameters"):
                return False
            if isinstance(node, ast.Attribute) and isinstance(node.value, ast.Name) \
                    and node.value.id in self.module_names and node.attr not in self.SUPPORTED:
                return False
        # `partial(len, ...)`: a builtin passed as the function would reach
        # the helper as a one-argument wrapper, so such a program is left alone.
        for node in ast.walk(tree):
            if isinstance(node, ast.Call) and self.member(node.func) == "partial" and node.args \
                    and isinstance(node.args[0], ast.Name) and node.args[0].id in BUILTIN_VALUES:
                return False
        # A bare module name anywhere but as `functools.member` is a use this
        # cannot follow.
        attribute_heads = {id(node.value) for node in ast.walk(tree) if isinstance(node, ast.Attribute)}
        for node in ast.walk(tree):
            if isinstance(node, ast.Name) and node.id in self.module_names and id(node) not in attribute_heads:
                return False
        return True

    def strip_decorators(self, node):
        kept = []
        wrapped_exprs = []
        for decorator in node.decorator_list:
            target = decorator.func if isinstance(decorator, ast.Call) else decorator
            member = self.member(target)
            if member == "wraps" and isinstance(decorator, ast.Call) and len(decorator.args) == 1 and not decorator.keywords:
                wrapped_exprs.append(decorator.args[0])
                continue
            if member not in self.DECORATORS:
                kept.append(decorator)
        node.decorator_list = kept
        return wrapped_exprs

    def visit_FunctionDef(self, node):
        self.generic_visit(node)
        if not self.applies:
            return node
        wrapped_exprs = self.strip_decorators(node)
        if not wrapped_exprs:
            return node
        stmts = [node]
        for idx, expr in enumerate(wrapped_exprs):
            tmp = f"_pyib_wraps_{idx}"
            stmts.append(ast.copy_location(
                ast.Assign(targets=[ast.Name(id=tmp, ctx=ast.Store())], value=expr), node))
            for attr in ("__module__", "__name__", "__qualname__", "__doc__"):
                stmts.append(ast.copy_location(
                    ast.Assign(
                        targets=[ast.Attribute(value=ast.Name(id=node.name, ctx=ast.Load()), attr=attr, ctx=ast.Store())],
                        value=ast.Attribute(value=ast.Name(id=tmp, ctx=ast.Load()), attr=attr, ctx=ast.Load()),
                    ), node))
            stmts.append(ast.copy_location(
                ast.Assign(
                    targets=[ast.Attribute(value=ast.Name(id=node.name, ctx=ast.Load()), attr="__wrapped__", ctx=ast.Store())],
                    value=ast.Name(id=tmp, ctx=ast.Load()),
                ), node))
        return stmts

    visit_AsyncFunctionDef = visit_FunctionDef

    def visit_Call(self, node):
        self.generic_visit(node)
        if self.applies and self.member(node.func) == "partial":
            self.needs_partial = True
            node.func = ast.copy_location(ast.Name(id="_pyib_partial", ctx=ast.Load()), node.func)
            # A bound method (`partial(tok.encode, ...)`) is not a value pyib
            # has; a lambda forwarding to it is.
            if node.args and isinstance(node.args[0], ast.Attribute) and isinstance(node.args[0].ctx, ast.Load):
                target = node.args[0]
                arguments = ast.arguments(posonlyargs=[], args=[], vararg=ast.arg(arg="_pyib_args"),
                                          kwonlyargs=[], kw_defaults=[], kwarg=ast.arg(arg="_pyib_keywords"),
                                          defaults=[])
                body = ast.Call(func=target, args=[ast.Starred(value=ast.Name(id="_pyib_args", ctx=ast.Load()),
                                                               ctx=ast.Load())],
                                keywords=[ast.keyword(arg=None, value=ast.Name(id="_pyib_keywords", ctx=ast.Load()))])
                node.args[0] = ast.copy_location(ast.Lambda(args=arguments, body=body), target)
            return node
        if self.applies and self.member(node.func) == "reduce":
            self.needs_helper = True
            node.func = ast.copy_location(ast.Name(id="_pyib_reduce", ctx=ast.Load()), node.func)
            # A builtin passed as the function (`reduce(max, xs)`) is called
            # with two arguments; the one-argument wrapper the bridge gives a
            # builtin value elsewhere would not take them.
            if node.args and isinstance(node.args[0], ast.Name) and node.args[0].id in BUILTIN_VALUES:
                first, second = "_pyib_left", "_pyib_right"
                body = ast.Call(func=ast.Name(id=node.args[0].id, ctx=ast.Load()),
                                args=[ast.Name(id=first, ctx=ast.Load()), ast.Name(id=second, ctx=ast.Load())],
                                keywords=[])
                arguments = ast.arguments(posonlyargs=[], args=[ast.arg(arg=first), ast.arg(arg=second)],
                                          vararg=None, kwonlyargs=[], kw_defaults=[], kwarg=None, defaults=[])
                node.args[0] = ast.copy_location(ast.Lambda(args=arguments, body=body), node.args[0])
        return node

    def visit_Import(self, node):
        if not self.applies:
            return node
        node.names = [alias for alias in node.names if alias.name != "functools"]
        return node if node.names else None

    def visit_ImportFrom(self, node):
        if self.applies and node.module == "functools" and node.level == 0:
            return None
        return node

    def finish(self, tree):
        if self.needs_partial:
            # `partial(f, *bound, **keywords)`: the bound values are taken
            # once, at the call, and a later call's keywords override them.
            helper = ast.parse(
                "def _pyib_partial(function, *bound, **bound_keywords):\n"
                "    def call(*args, **keywords):\n"
                "        merged = dict(bound_keywords)\n"
                "        merged.update(keywords)\n"
                "        return function(*bound, *args, **merged)\n"
                "    return call\n").body[0]
            index = 0
            if tree.body and isinstance(tree.body[0], ast.Expr) and isinstance(tree.body[0].value, ast.Constant):
                index = 1
            while index < len(tree.body) and isinstance(tree.body[index], ast.ImportFrom) \
                    and tree.body[index].module == "__future__":
                index += 1
            tree.body.insert(index, helper)
        if self.needs_helper:
            helper = ast.parse(
                "def _pyib_reduce(function, iterable, *initial):\n"
                "    values = list(iterable)\n"
                "    if initial:\n"
                "        result = initial[0]\n"
                "        rest = values\n"
                "    else:\n"
                "        if not values:\n"
                "            raise TypeError('reduce() of empty iterable with no initial value')\n"
                "        result = values[0]\n"
                "        rest = values[1:]\n"
                "    for value in rest:\n"
                "        result = function(result, value)\n"
                "    return result\n").body[0]
            index = 0
            if tree.body and isinstance(tree.body[0], ast.Expr) and isinstance(tree.body[0].value, ast.Constant):
                index = 1
            while index < len(tree.body) and isinstance(tree.body[index], ast.ImportFrom) \
                    and tree.body[index].module == "__future__":
                index += 1
            tree.body.insert(index, helper)
        return tree


class AbstractInstantiation(ast.NodeTransformer):
    """`Base()` for an abstract class -- an ABC with abstract methods it does
    not implement (its own, or inherited and not overridden) -- raises
    CPython's TypeError. pyib has no metaclass to make that check, so a direct
    call to such a class by name calls a helper that raises it instead.
    Construction through a class value is not covered."""

    HELPER = "_pyib_abstract_class"

    def __init__(self, tree):
        self.abstract = {}
        classes = {node.name: node for node in tree.body if isinstance(node, ast.ClassDef)}
        abc_names = {"ABC", "ABCMeta"}

        def is_abstract_method(item):
            return isinstance(item, (ast.FunctionDef, ast.AsyncFunctionDef)) and any(
                (isinstance(d, ast.Name) and d.id == "abstractmethod")
                or (isinstance(d, ast.Attribute) and d.attr == "abstractmethod")
                for d in item.decorator_list)

        memo = {}

        def info(name, depth=0):
            if name in memo:
                return memo[name]
            node = classes.get(name)
            if node is None or depth > 50:
                return (False, set())
            is_abc = any(isinstance(k.value, (ast.Name, ast.Attribute)) and
                         getattr(k.value, "id", getattr(k.value, "attr", None)) == "ABCMeta"
                         for k in node.keywords if k.arg == "metaclass")
            inherited = set()
            for base in node.bases:
                base_name = base.id if isinstance(base, ast.Name) else base.attr if isinstance(base, ast.Attribute) else None
                if base_name in abc_names:
                    is_abc = True
                elif base_name in classes:
                    base_abc, base_abstract = info(base_name, depth + 1)
                    is_abc = is_abc or base_abc
                    inherited |= base_abstract
            defined = {item.name for item in node.body if isinstance(item, (ast.FunctionDef, ast.AsyncFunctionDef))}
            defined |= {t.id for item in node.body if isinstance(item, ast.Assign)
                        for t in item.targets if isinstance(t, ast.Name)}
            own = {item.name for item in node.body if is_abstract_method(item)}
            result = (is_abc, own | (inherited - defined))
            memo[name] = result
            return result

        rebound = {node.id for node in ast.walk(tree) if isinstance(node, ast.Name) and isinstance(node.ctx, ast.Store)}
        for name in classes:
            is_abc, missing = info(name)
            if is_abc:
                node = classes[name]
                marker = ast.Assign(
                    targets=[ast.Name(id="$pyib$abstract$", ctx=ast.Store())],
                    value=ast.Constant(value="\n".join(sorted(missing))),
                )
                ast.copy_location(marker, node)
                ast.fix_missing_locations(marker)
                node.body.insert(0, marker)
            if is_abc and missing and name not in rebound:
                names = sorted(missing)
                noun = "method" if len(names) == 1 else "methods"
                self.abstract[name] = ("Can't instantiate abstract class " + name +
                                       " without an implementation for abstract " + noun + " " +
                                       ", ".join("'" + n + "'" for n in names))
        self.needs_helper = False

    def visit_Call(self, node):
        self.generic_visit(node)
        if isinstance(node.func, ast.Name) and node.func.id in self.abstract:
            self.needs_helper = True
            node.args = [ast.Constant(value=self.abstract[node.func.id])] + node.args
            node.func = ast.copy_location(ast.Name(id=self.HELPER, ctx=ast.Load()), node.func)
            node.keywords = []
        return node

    def finish(self, tree):
        if self.needs_helper:
            helper = ast.parse("def _pyib_abstract_class(message, *args):\n"
                               "    raise TypeError(message)\n").body[0]
            index = 1 if tree.body and isinstance(tree.body[0], ast.Expr) \
                and isinstance(tree.body[0].value, ast.Constant) else 0
            tree.body.insert(index, helper)
        return tree


class StarredBuiltinCalls(ast.NodeTransformer):
    """`print(*xs)` and `zip(*rows)`, the star calls to builtins programs
    write most: pyib binds a run-time `*sequence` only against a compiled
    signature. `print(*xs, sep=s, end=e)` is `print(s.join(map(str, xs)),
    end=e)` -- the same text, an empty `xs` included -- when `sep` is absent
    or a str constant. `zip(*rows)` calls a transpose helper added to the
    module, which builds the tuples eagerly; consuming it reads the same."""

    HELPER = "_pyib_zip_star"

    def __init__(self, tree):
        self.shadowed = {
            node.id for node in ast.walk(tree)
            if isinstance(node, ast.Name) and isinstance(node.ctx, ast.Store)
        } | {
            node.name for node in ast.walk(tree)
            if isinstance(node, (ast.FunctionDef, ast.ClassDef))
        } | {
            node.arg for node in ast.walk(tree) if isinstance(node, ast.arg)
        }
        self.needs_helper = False

    @staticmethod
    def sole_star(node):
        return (len(node.args) == 1 and isinstance(node.args[0], ast.Starred))

    def visit_Call(self, node):
        self.generic_visit(node)
        if isinstance(node.func, ast.Name) and node.func.id == "enumerate" \
                and "enumerate" not in self.shadowed:
            return self.visit_enumerate(node)
        if not isinstance(node.func, ast.Name) or not self.sole_star(node):
            return node
        if node.func.id == "print" and "print" not in self.shadowed and "str" not in self.shadowed \
                and "map" not in self.shadowed:
            keywords = {k.arg: k for k in node.keywords}
            if None in keywords or not set(keywords) <= {"sep", "end"}:
                return node
            sep = keywords.get("sep")
            if sep is None:
                separator = ast.Constant(value=" ")
            elif isinstance(sep.value, ast.Constant) and isinstance(sep.value.value, str):
                separator = sep.value
            else:
                return node
            text = ast.Call(
                func=ast.Attribute(value=separator, attr="join", ctx=ast.Load()),
                args=[ast.Call(func=ast.Name(id="map", ctx=ast.Load()),
                               args=[ast.Name(id="str", ctx=ast.Load()), node.args[0].value], keywords=[])],
                keywords=[])
            node.args = [text]
            node.keywords = [k for k in node.keywords if k.arg == "end"]
            return node
        if node.func.id == "zip" and "zip" not in self.shadowed and not node.keywords:
            self.needs_helper = True
            return ast.copy_location(ast.Call(func=ast.Name(id=self.HELPER, ctx=ast.Load()),
                                              args=[node.args[0].value], keywords=[]), node)
        return node

    def visit_enumerate(self, node):
        """`enumerate(x, k)` / `enumerate(x, start=k)` as
        `((i + k, v) for i, v in enumerate(x))`, for a constant or a name `k`
        (read once per element, which is the same value)."""
        start = None
        if len(node.args) == 2 and not node.keywords:
            start = node.args[1]
        elif len(node.args) == 1 and len(node.keywords) == 1 and node.keywords[0].arg == "start":
            start = node.keywords[0].value
        simple = isinstance(start, (ast.Constant, ast.Name)) or (
            isinstance(start, ast.UnaryOp) and isinstance(start.operand, ast.Constant))
        if start is None or not simple or isinstance(node.args[0], ast.Starred):
            return node
        index, value = "_pyib_index", "_pyib_item"
        inner = ast.Call(func=ast.Name(id="enumerate", ctx=ast.Load()), args=[node.args[0]], keywords=[])
        element = ast.Tuple(elts=[ast.BinOp(left=ast.Name(id=index, ctx=ast.Load()), op=ast.Add(), right=start),
                                  ast.Name(id=value, ctx=ast.Load())], ctx=ast.Load())
        target = ast.Tuple(elts=[ast.Name(id=index, ctx=ast.Store()), ast.Name(id=value, ctx=ast.Store())],
                           ctx=ast.Store())
        generator = ast.GeneratorExp(elt=element, generators=[
            ast.comprehension(target=target, iter=inner, ifs=[], is_async=0)])
        return ast.copy_location(generator, node)

    def finish(self, tree):
        if self.needs_helper:
            helper = ast.parse(
                "def _pyib_zip_star(rows):\n"
                "    columns = [list(row) for row in rows]\n"
                "    if not columns:\n"
                "        return []\n"
                "    width = min(len(column) for column in columns)\n"
                "    return [tuple(column[i] for column in columns) for i in range(width)]\n").body[0]
            index = 0
            while index < len(tree.body) and isinstance(tree.body[index], (ast.Import, ast.ImportFrom)) \
                    or index < len(tree.body) and isinstance(tree.body[index], ast.Expr) \
                    and isinstance(tree.body[index].value, ast.Constant) and index == 0:
                index += 1
            tree.body.insert(index, helper)
        return tree


class IterAsGenerator(ast.NodeTransformer):
    """`iter(x)` as `(v for v in x)`: a generator is pyib's iterator, so
    `next()`, loops and every consumer of an iterable work on it, lazily, and
    `x`'s own iterator is still taken at the call (a TypeError there, as in
    CPython). Only the one-argument form of the unshadowed builtin."""

    def __init__(self, tree):
        self.shadowed = any(
            isinstance(node, ast.Name) and node.id == "iter" and isinstance(node.ctx, ast.Store)
            or isinstance(node, (ast.FunctionDef, ast.ClassDef)) and node.name == "iter"
            or isinstance(node, ast.arg) and node.arg == "iter"
            or isinstance(node, (ast.Import, ast.ImportFrom)) and any((a.asname or a.name) == "iter" for a in node.names)
            for node in ast.walk(tree))

    def visit_Call(self, node):
        self.generic_visit(node)
        if (not self.shadowed and isinstance(node.func, ast.Name) and node.func.id == "iter"
                and len(node.args) == 1 and not node.keywords and not isinstance(node.args[0], ast.Starred)):
            item = "__pyib_iter_item"
            generator = ast.GeneratorExp(
                elt=ast.Name(id=item, ctx=ast.Load()),
                generators=[ast.comprehension(target=ast.Name(id=item, ctx=ast.Store()),
                                              iter=node.args[0], ifs=[], is_async=0)])
            return ast.copy_location(generator, node)
        return node


def package_prefix(module, is_package, level):
    """The dotted prefix a `level`-dot relative import resolves against.

    Python counts the first dot as "the package I am in": for a submodule that
    is its parent, for a package's own __init__ it is the package itself.
    """
    if level == 0:
        return ""
    parts = [] if module == main_module else module.split(".")
    if not is_package:
        parts = parts[:-1]
    drop = level - 1
    if drop:
        parts = parts[:-drop] if drop <= len(parts) else []
    return "".join(part + "." for part in parts)


def import_targets(tree, module, is_package, skip_functions=False):
    """Absolute module names imported by `tree`, in source order."""
    names = []
    def walk(stmts):
        for node in stmts:
            if isinstance(node, ast.Import):
                names.extend(alias.name for alias in node.names)
            elif isinstance(node, ast.ImportFrom):
                prefix = package_prefix(module, is_package, node.level)
                if node.module:
                    names.append(prefix + node.module)
                    names.extend(prefix + node.module + "." + alias.name
                                 for alias in node.names if alias.name != "*")
                elif prefix:
                    # `from . import sub`: each name may itself be a submodule.
                    names.extend(prefix + alias.name for alias in node.names)
            elif isinstance(node, (ast.FunctionDef, ast.AsyncFunctionDef)):
                if not skip_functions:
                    walk(node.body)
            elif isinstance(node, (ast.ClassDef, ast.With, ast.AsyncWith)):
                walk(node.body)
            elif isinstance(node, (ast.If, ast.For, ast.AsyncFor, ast.While)):
                walk(node.body)
                walk(node.orelse)
            elif isinstance(node, ast.Try):
                walk(node.body)
                walk(node.orelse)
                walk(node.finalbody)
                for h in node.handlers:
                    walk(h.body)
    walk(tree.body)
    return names


path = os.path.realpath(sys.argv[1])
root = os.path.dirname(path)
main_module = "__main__"
builtin_exports = json.loads(sys.argv[3]) if len(sys.argv) > 3 else {}
virtual_stdlib = globals().get("_PYIB_VIRTUAL_STDLIB", {})
native_members = globals().get("_PYIB_NATIVE_MEMBERS", {})
resolver = PackageResolver(root, json.loads(sys.argv[2]), native_members)


def _extract_star_exports(tree):
    for stmt in tree.body:
        target_ok = (
            isinstance(stmt, ast.Assign) and len(stmt.targets) == 1
            and isinstance(stmt.targets[0], ast.Name) and stmt.targets[0].id == "__all__"
        ) or (
            isinstance(stmt, ast.AnnAssign) and isinstance(stmt.target, ast.Name)
            and stmt.target.id == "__all__" and stmt.value is not None
        )
        if target_ok and isinstance(stmt.value, (ast.List, ast.Tuple)):
            if all(isinstance(e, ast.Constant) and isinstance(e.value, str) for e in stmt.value.elts):
                out = []
                for e in stmt.value.elts:
                    if e.value not in out:
                        out.append(e.value)
                return out
    out = []
    def push(name):
        if name and not name.startswith("_") and name not in out:
            out.append(name)
    def walk_body(stmts):
        for stmt in stmts:
            if isinstance(stmt, (ast.FunctionDef, ast.AsyncFunctionDef, ast.ClassDef)):
                push(stmt.name)
            elif isinstance(stmt, ast.Assign):
                for t in stmt.targets:
                    if isinstance(t, ast.Name):
                        push(t.id)
            elif isinstance(stmt, ast.AnnAssign) and isinstance(stmt.target, ast.Name) and stmt.value is not None:
                push(stmt.target.id)
            elif isinstance(stmt, ast.Import):
                for a in stmt.names:
                    push((a.asname or a.name).split(".")[0])
            elif isinstance(stmt, ast.ImportFrom):
                for a in stmt.names:
                    if a.name != "*":
                        push(a.asname or a.name)
            elif isinstance(stmt, ast.If):
                walk_body(stmt.body)
                walk_body(stmt.orelse)
            elif isinstance(stmt, ast.Try):
                walk_body(stmt.body)
                walk_body(stmt.orelse)
                walk_body(stmt.finalbody)
                for h in stmt.handlers:
                    walk_body(h.body)
    walk_body(tree.body)
    return out


class ExpandStarImports(ast.NodeTransformer):
    def __init__(self, module, is_package):
        self.module = module
        self.is_package = is_package

    def visit_ImportFrom(self, node):
        if not any(a.name == "*" for a in node.names):
            return node
        prefix = package_prefix(self.module, self.is_package, node.level)
        target = prefix + (node.module or "")
        names = None
        found = find_module(target)
        if found is not None:
            file_path, sub_pkg = found
            if file_path is not None:
                import tokenize
                with tokenize.open(file_path) as stream:
                    sub_src = stream.read()
                sub_tree = ast.parse(sub_src, str(file_path))
                sub_tree = fold_import_errors(sub_tree, target, sub_pkg, resolver)
                sub_tree = erase_type_checking(sub_tree, target)
                names = _extract_star_exports(sub_tree)
            elif target in virtual_stdlib:
                sub_tree = ast.parse(virtual_stdlib[target], "<builtin %s>" % target)
                names = _extract_star_exports(sub_tree)
        elif target in builtin_exports:
            names = builtin_exports[target]
        elif target in virtual_stdlib:
            sub_tree = ast.parse(virtual_stdlib[target], "<builtin %s>" % target)
            names = _extract_star_exports(sub_tree)
        if names is not None:
            node.names = [ast.alias(name=n, asname=None) for n in names]
        return node

# Walk the import graph depth-first, emitting a module's units only after
# everything it imports, so `main` can run the initialisers in list order.
units = []
done = set()
failed_stdlib = set()
native_class_specs = {}
strict_mode = os.environ.get("PYIB_STRICT") == "1"


class _StdlibLoadFailed(Exception):
    pass


def find_module(name):
    found = resolver.find(name)
    if name in virtual_stdlib and (found is None or resolver.is_stdlib_source(found[0])):
        return (None, False)
    if found is not None:
        return found
    return None


def load_imports(tree, module, is_package, defer_stdlib_dataclasses=False, in_stdlib=False):
    for name in import_targets(tree, module, is_package, skip_functions=in_stdlib):
        # Importing `a.b.c` runs `a` and `a.b` first, so the ancestors are
        # loaded ahead of it -- the order Python itself uses, which matters
        # because a package's __init__ can have side effects the submodule
        # depends on.
        parts = name.split(".")
        for depth in range(1, len(parts) + 1):
            ancestor = ".".join(parts[:depth])
            if ancestor in failed_stdlib:
                if in_stdlib and not strict_mode:
                    raise _StdlibLoadFailed(ancestor)
                break
            try:
                found = find_module(ancestor)
            except ValueError as error:
                if in_stdlib and not strict_mode:
                    raise _StdlibLoadFailed(str(error))
                raise
            if found:
                is_stdlib = resolver.is_stdlib_source(found[0])
                if (defer_stdlib_dataclasses and ancestor == "dataclasses"
                        and is_stdlib):
                    continue
                if is_stdlib and not in_stdlib and not strict_mode:
                    saved_units = len(units)
                    saved_done = set(done)
                    saved_specs = dict(native_class_specs)
                    try:
                        load(ancestor, found[0], found[1], in_stdlib=True)
                    except _StdlibLoadFailed:
                        del units[saved_units:]
                        done.clear()
                        done.update(saved_done)
                        native_class_specs.clear()
                        native_class_specs.update(saved_specs)
                        failed_stdlib.add(ancestor)
                        break
                else:
                    load(ancestor, found[0], found[1], in_stdlib=in_stdlib or is_stdlib)


def load(module, file_path, is_package, in_stdlib=False):
    if module in done:
        return
    done.add(module)
    if file_path is None:
        if module in virtual_stdlib:
            source = virtual_stdlib[module]
            file_path = "<builtin %s>" % module
        else:
            source = ""
            file_path = "<namespace %s>" % module
    else:
        # PEP 263 encoding cookies are part of Python source, including packages.
        import tokenize
        with tokenize.open(file_path) as stream:
            source = stream.read()
    tree = ast.parse(source, str(file_path))
    functools_lite = FunctoolsLite(tree)
    tree = ast.fix_missing_locations(functools_lite.finish(functools_lite.visit(tree)))
    tree = fold_import_errors(tree, module, is_package, resolver)
    tree = erase_type_checking(tree, module)
    tree = ExpandStarImports(module, is_package).visit(tree)
    try:
        tree, has_overloads = lower_overloads(tree, find_module)
        tree = lower_namedtuples(tree, find_module)
    except ValueError as error:
        if in_stdlib and not strict_mode:
            raise _StdlibLoadFailed(module + ": " + str(error))
        sys.stderr.write(module + ": " + str(error) + "\n")
        raise SystemExit(1)
    if has_overloads and OVERLOAD_MODULE not in done:
        done.add(OVERLOAD_MODULE)
        dummy = native_overload_runtime()
        dummy.name = OVERLOAD_DUMMY
        runtime_tree = ast.fix_missing_locations(ast.Module(body=[dummy], type_ignores=[]))
        units.extend(convert_code(compile(runtime_tree, "<native typing.overload>", "exec"), OVERLOAD_MODULE, False, {}))
    tree = lower_property_accessors(tree)
    load_imports(tree, module, is_package, defer_stdlib_dataclasses=True, in_stdlib=in_stdlib)

    tree, dataclass_errors = lower_dataclasses(tree, find_module,
        NativeClassSpecs(tree, module, is_package, native_class_specs))
    if dataclass_errors:
        scope, error = next(iter(dataclass_errors.items()))
        if in_stdlib and not strict_mode:
            raise _StdlibLoadFailed(module + ":" + scope + ": " + error)
        sys.stderr.write(module + ":" + scope + ": " + error + "\n")
        raise SystemExit(1)
    load_imports(tree, module, is_package, defer_stdlib_dataclasses=False, in_stdlib=in_stdlib)
    tree, method_defaults, method_default_errors, method_decorators, runtime_classes = lower_method_defaults(tree)

    tree = EraseAnnotations().visit(tree)
    starred = StarredBuiltinCalls(tree)
    tree = starred.finish(starred.visit(tree))
    abstract = AbstractInstantiation(tree)
    tree = abstract.finish(abstract.visit(tree))
    tree = WrapBuiltinValues(tree).visit(tree)
    tree = IterAsGenerator(tree).visit(tree)
    tree = BoundMethodKeys(tree).visit(tree)
    ast.fix_missing_locations(tree)
    docstrings = {}
    def _collect_docs(body, prefix=""):
        for stmt in body:
            if isinstance(stmt, ast.ClassDef):
                qual = prefix + stmt.name
                doc = ast.get_docstring(stmt, clean=False)
                if doc is not None:
                    docstrings[qual] = doc
                _collect_docs(stmt.body, qual + ".")
            elif isinstance(stmt, (ast.FunctionDef, ast.AsyncFunctionDef)):
                qual = prefix + stmt.name
                doc = ast.get_docstring(stmt, clean=False)
                if doc is not None:
                    docstrings[qual] = doc
                _collect_docs(stmt.body, qual + ".<locals>.")
            elif isinstance(stmt, (ast.If, ast.For, ast.AsyncFor, ast.While, ast.With, ast.AsyncWith, ast.Try)):
                for attr in ("body", "orelse", "finalbody"):
                    sub = getattr(stmt, attr, None)
                    if sub:
                        _collect_docs(sub, prefix)
                for h in getattr(stmt, "handlers", ()):
                    _collect_docs(h.body, prefix)
    _collect_docs(tree.body)
    converted = convert_code(compile(tree, str(file_path), "exec"), module, is_package, {})
    for unit in converted:
        scope = unit["name"].split(":", 1)[1]
        unit["method_default_globals"] = method_defaults.get(scope, {})
        unit["method_default_error"] = method_default_errors.get(scope)
        unit["method_decorator_global"] = method_decorators.get(scope)
        unit["runtime_class_bindings"] = runtime_classes if unit["is_module_body"] else []
        unit["doc"] = docstrings.get(scope)
    units.extend(converted)


load(main_module, path, False)
print(json.dumps(units, separators=(",", ":")))
"#
);

pub fn extract_code_units(script_path: &Path) -> Result<Vec<CodeUnit>, Box<dyn Error>> {
    // Interpreters found but running the wrong version, so the error can name
    // them rather than saying nothing was on PATH.
    let mut wrong_version: Vec<String> = Vec::new();
    // An explicit interpreter is authoritative, including its errors. This
    // also lets differential tests extract and execute with the same CPython.
    let explicit = std::env::var_os("PYIB_PYTHON").filter(|value| !value.is_empty());
    let candidates: Vec<std::ffi::OsString> = if let Some(ref candidate) = explicit {
        vec![candidate.clone()]
    } else {
        [
            "python3",
            "python",
            "py",
            "python3.15",
            "python3.14",
            "python3.13",
            "python3.12",
        ]
        .into_iter()
        .map(Into::into)
        .collect()
    };
    for candidate in candidates {
        let mut command = Command::new(&candidate);
        if candidate == "py" {
            command.arg("-3");
        }

        // The script arrives on stdin (`-`) rather than as a `-c` argument:
        // past 128 KiB a single argument is refused by the kernel
        // (`E2BIG`), and the bridge has grown beyond that.
        let spawned = command
            // This helper only reads source and stdlib bytecode metadata. It
            // never imports the user's dependencies, so site initialization
            // and its arbitrary startup hooks have no work to do here.
            .arg("-S")
            .arg("-")
            .arg(script_path)
            .arg(serde_json::to_string(&crate::compiler::builtin_module_names())?)
            .arg(serde_json::to_string(&{
                let mut exports = std::collections::HashMap::new();
                for name in crate::compiler::builtin_module_names() {
                    if let Some(members) = crate::compiler::builtin_module_exports(name) {
                        exports.insert(name, members);
                    }
                }
                exports
            })?)
            .stdin(std::process::Stdio::piped())
            .stdout(std::process::Stdio::piped())
            .stderr(std::process::Stdio::piped())
            .spawn();
        let mut child = match spawned {
            Ok(child) => child,
            Err(err) if err.kind() == io::ErrorKind::NotFound && explicit.is_none() => continue,
            Err(err) => return Err(err.into()),
        };
        {
            use std::io::Write;
            let mut vmap = std::collections::HashMap::new();
            for (name, src) in crate::frontend::virtual_stdlib::VIRTUAL_STDLIB {
                vmap.insert(*name, *src);
            }
            let vmap_json = serde_json::to_string(&vmap)?;
            let vmap_literal = serde_json::to_string(&vmap_json)?;
            let nmem_json =
                serde_json::to_string(&crate::compiler::authoritative_native_members())?;
            let nmem_literal = serde_json::to_string(&nmem_json)?;
            let payload = EXTRACT_SCRIPT
                .replace(
                    "globals().get(\"_PYIB_VIRTUAL_STDLIB\", {})",
                    &format!("json.loads({vmap_literal})"),
                )
                .replace(
                    "globals().get(\"_PYIB_NATIVE_MEMBERS\", {})",
                    &format!("json.loads({nmem_literal})"),
                );
            let mut stdin = child.stdin.take().ok_or("python stdin was not captured")?;
            if let Err(err) = stdin.write_all(payload.as_bytes()) {
                if err.kind() != io::ErrorKind::BrokenPipe {
                    return Err(err.into());
                }
            }
        }
        let output = child.wait_with_output()?;

        let stderr = String::from_utf8_lossy(&output.stderr);
        // Unsupported platform defaults may coexist with a supported
        // versioned executable, so keep looking during automatic discovery.
        if let Some(found) = stderr
            .lines()
            .find_map(|line| line.strip_prefix("PYIB_VERSION_MISMATCH "))
        {
            wrong_version.push(format!(
                "{} is {}",
                candidate.to_string_lossy(),
                found.trim()
            ));
            continue;
        }
        if !output.status.success() {
            return Err(io::Error::new(
                io::ErrorKind::InvalidData,
                format!(
                    "{} failed to extract bytecode: {}",
                    candidate.to_string_lossy(),
                    stderr.trim()
                ),
            )
            .into());
        }

        let units: Vec<ExtractedCodeUnit> = serde_json::from_slice(&output.stdout)?;
        return Ok(units
            .into_iter()
            .map(|unit| CodeUnit {
                name: unit.name,
                simple_name: unit.simple_name,
                module: unit.module,
                is_module_body: unit.is_module_body,
                is_package: unit.is_package,
                arg_count: unit.arg_count,
                positional_count: unit.positional_count.unwrap_or(unit.arg_count),
                posonly_count: unit.posonly_count,
                method_default_globals: unit.method_default_globals,
                method_default_error: unit.method_default_error,
                method_decorator_global: unit.method_decorator_global,
                runtime_class_bindings: unit.runtime_class_bindings,
                vararg_name: unit.vararg_name,
                kwarg_name: unit.kwarg_name,
                is_generator: unit.is_generator,
                stack_size: unit.stack_size,
                varnames: unit.varnames,
                freevars: unit.freevars,
                doc: unit.doc,
                instructions: unit.instructions,
                exception_table: unit.exception_table,
            })
            .collect());
    }

    if !wrong_version.is_empty() {
        return Err(io::Error::new(
            io::ErrorKind::NotFound,
            format!(
                "pyib needs CPython 3.12–3.15 to read bytecode, but found {}. \
                 Set PYIB_PYTHON to a supported interpreter.",
                wrong_version.join(", ")
            ),
        )
        .into());
    }
    Err(io::Error::new(
        io::ErrorKind::NotFound,
        "No CPython 3.12–3.15 interpreter found; set PYIB_PYTHON to its executable",
    )
    .into())
}
