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

#[derive(Debug, Deserialize, Clone)]
pub struct PyInstruction {
    pub opname: String,
    pub arg: Option<i64>,
    pub argval: Value,
    pub argrepr: String,
    pub offset: usize,
}

#[derive(Debug, Deserialize, Clone, PartialEq, Eq)]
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
            "is_generator": bool(code_obj.co_flags & CO_GENERATOR),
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
                  "all", "min", "max", "round")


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


def import_targets(tree, module, is_package):
    """Absolute module names imported by `tree`, in source order."""
    names = []
    for node in ast.walk(tree):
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
    return names


path = os.path.realpath(sys.argv[1])
root = os.path.dirname(path)
main_module = "__main__"
resolver = PackageResolver(root, json.loads(sys.argv[2]))

# Walk the import graph depth-first, emitting a module's units only after
# everything it imports, so `main` can run the initialisers in list order.
units = []
done = set()
native_class_specs = {}


def find_module(name):
    return resolver.find(name)


def load(module, file_path, is_package):
    if module in done:
        return
    done.add(module)
    if file_path is None:
        source = ""
        file_path = "<namespace %s>" % module
    else:
        # PEP 263 encoding cookies are part of Python source, including packages.
        import tokenize
        with tokenize.open(file_path) as stream:
            source = stream.read()
    tree = ast.parse(source, str(file_path))
    tree = erase_type_checking(tree, module)
    try:
        tree, has_overloads = lower_overloads(tree, find_module)
        tree = lower_namedtuples(tree, find_module)
    except ValueError as error:
        sys.stderr.write(module + ": " + str(error) + "\n")
        raise SystemExit(1)
    if has_overloads and OVERLOAD_MODULE not in done:
        done.add(OVERLOAD_MODULE)
        dummy = native_overload_runtime()
        dummy.name = OVERLOAD_DUMMY
        runtime_tree = ast.fix_missing_locations(ast.Module(body=[dummy], type_ignores=[]))
        units.extend(convert_code(compile(runtime_tree, "<native typing.overload>", "exec"), OVERLOAD_MODULE, False, {}))
    tree = lower_property_accessors(tree)
    for name in import_targets(tree, module, is_package):
        # Importing `a.b.c` runs `a` and `a.b` first, so the ancestors are
        # loaded ahead of it -- the order Python itself uses, which matters
        # because a package's __init__ can have side effects the submodule
        # depends on.
        parts = name.split(".")
        for depth in range(1, len(parts) + 1):
            ancestor = ".".join(parts[:depth])
            found = find_module(ancestor)
            if found:
                load(ancestor, found[0], found[1])

    tree, dataclass_errors = lower_dataclasses(tree, find_module,
        NativeClassSpecs(tree, module, is_package, native_class_specs))
    if dataclass_errors:
        scope, error = next(iter(dataclass_errors.items()))
        sys.stderr.write(module + ":" + scope + ": " + error + "\n")
        raise SystemExit(1)
    tree, method_defaults, method_default_errors, method_decorators, runtime_classes = lower_method_defaults(tree)

    tree = EraseAnnotations().visit(tree)
    tree = WrapBuiltinValues(tree).visit(tree)
    tree = IterAsGenerator(tree).visit(tree)
    tree = BoundMethodKeys(tree).visit(tree)
    ast.fix_missing_locations(tree)
    converted = convert_code(compile(tree, str(file_path), "exec"), module, is_package, {})
    for unit in converted:
        scope = unit["name"].split(":", 1)[1]
        unit["method_default_globals"] = method_defaults.get(scope, {})
        unit["method_default_error"] = method_default_errors.get(scope)
        unit["method_decorator_global"] = method_decorators.get(scope)
        unit["runtime_class_bindings"] = runtime_classes if unit["is_module_body"] else []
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

        let output = match command
            // This helper only reads source and stdlib bytecode metadata. It
            // never imports the user's dependencies, so site initialization
            // and its arbitrary startup hooks have no work to do here.
            .arg("-S")
            .arg("-c")
            .arg(EXTRACT_SCRIPT)
            .arg(script_path)
            .arg(serde_json::to_string(&crate::compiler::builtin_module_names())?)
            .output()
        {
            Ok(output) => output,
            Err(err) if err.kind() == io::ErrorKind::NotFound && explicit.is_none() => continue,
            Err(err) => return Err(err.into()),
        };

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
