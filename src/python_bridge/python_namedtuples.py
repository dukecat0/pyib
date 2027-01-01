"""Describe immutable tuple field layouts without executing typing's metaclass."""
import ast
import copy
import os
import types


NAMEDTUPLE_LAYOUT = "$pyib$namedtuple_layout$"

# Reject runtime hooks whose dispatch is not implemented for tuple storage.
# Application-defined method names have ordinary method binding, including
# names with double underscores. Classify hooks from Python's builtin types
# rather than granting individual libraries exceptions to the naming rule.
NAMEDTUPLE_RUNTIME_HOOKS = {
    name for kind in (object, type, tuple, str, int, float, bool, complex, bytes,
                      bytearray, list, dict, set, frozenset, types.GeneratorType,
                      types.CoroutineType, types.AsyncGeneratorType)
    for name in kind.__dict__ if name.startswith("__")
} | {
    "__enter__", "__exit__", "__aenter__", "__aexit__", "__get__", "__set__",
    "__delete__", "__set_name__", "__mro_entries__", "__fspath__", "__buffer__",
    "__release_buffer__", "__trunc__", "__floor__", "__ceil__", "__getinitargs__",
    "__getnewargs_ex__", "__setstate__", "__missing__", "__length_hint__",
    "__getattr__", "__matmul__", "__rmatmul__", "__iadd__", "__isub__",
    "__imul__", "__imatmul__", "__itruediv__", "__ifloordiv__", "__imod__",
    "__ipow__", "__ilshift__", "__irshift__", "__iand__", "__ixor__", "__ior__",
}


def lower_namedtuples(tree, resolve_module=None):
    aliases, modules, imports = {}, {}, set()
    for statement in tree.body:
        if isinstance(statement, ast.ImportFrom) and statement.module == "typing" and not statement.level:
            for alias in statement.names:
                if alias.name == "NamedTuple":
                    aliases[alias.asname or alias.name] = statement.lineno
                    imports.add(id(alias))
        elif isinstance(statement, ast.Import):
            for alias in statement.names:
                if alias.name == "typing":
                    modules[alias.asname or alias.name] = statement.lineno
                    imports.add(id(alias))
    if not aliases and not modules:
        return tree
    if resolve_module is not None:
        found = resolve_module("typing")
        standard = os.path.join(os.path.dirname(os.__file__), "typing.py")
        if found is not None and (found[0] is None or os.path.realpath(found[0]) != os.path.realpath(standard)):
            return tree
    invalid = set()
    for node in ast.walk(tree):
        if isinstance(node, ast.Name) and isinstance(node.ctx, (ast.Store, ast.Del)):
            invalid.add(node.id)
        elif isinstance(node, ast.arg):
            invalid.add(node.arg)
        elif isinstance(node, (ast.FunctionDef, ast.AsyncFunctionDef, ast.ClassDef)):
            invalid.add(node.name)
        elif isinstance(node, ast.ExceptHandler) and node.name:
            invalid.add(node.name)
        elif isinstance(node, (ast.MatchAs, ast.MatchStar)) and node.name:
            invalid.add(node.name)
        elif isinstance(node, ast.MatchMapping) and node.rest:
            invalid.add(node.rest)
        elif isinstance(node, (ast.Import, ast.ImportFrom)):
            for alias in node.names:
                if alias.name == "*":
                    invalid.update([*aliases, *modules])
                elif id(alias) not in imports:
                    invalid.add(alias.asname or alias.name.split(".")[0])
        elif isinstance(node, ast.Attribute) and isinstance(node.ctx, (ast.Store, ast.Del)):
            root = node.value
            while isinstance(root, ast.Attribute):
                root = root.value
            if isinstance(root, ast.Name):
                invalid.add(root.id)

    def intrinsic(node):
        return (isinstance(node, ast.Name) and node.id in aliases and node.id not in invalid
                and node.lineno > aliases[node.id] or
                isinstance(node, ast.Attribute) and node.attr == "NamedTuple" and
                isinstance(node.value, ast.Name) and node.value.id in modules and
                node.value.id not in invalid and node.lineno > modules[node.value.id])

    def fail(reason):
        raise ValueError("native NamedTuple: " + reason + " (not supported)")

    serial = 0
    class Lower(ast.NodeTransformer):
        def visit_ClassDef(self, node):
            nonlocal serial
            if not any(intrinsic(b.value if isinstance(b, ast.Subscript) else b) for b in node.bases):
                return self.generic_visit(node)
            if (node not in tree.body or node.keywords or len(node.bases) != 1
                    or not intrinsic(node.bases[0]) or getattr(node, "type_params", ())):
                fail("nested, generic, or multiple-base declarations")
            if sum(isinstance(n, ast.ClassDef) and n.name == node.name for n in tree.body) != 1:
                fail("repeated declarations")
            fields, defaults, body, namespace = [], [], [], {}
            methods = {s.name for s in node.body if isinstance(s, (ast.FunctionDef, ast.AsyncFunctionDef))}
            seen_methods = set()
            class Capture(ast.NodeTransformer):
                def visit_Name(self, expression):
                    if isinstance(expression.ctx, ast.Load) and expression.id in namespace:
                        return ast.copy_location(copy.deepcopy(namespace[expression.id]), expression)
                    return expression

            for statement in node.body:
                if isinstance(statement, ast.AnnAssign) and isinstance(statement.target, ast.Name):
                    name = statement.target.id
                    if name.startswith("_") or name in fields:
                        fail("private or repeated fields")
                    if defaults and statement.value is None:
                        fail("required field following a default")
                    fields.append(name)
                    if statement.value is not None:
                        forbidden = (ast.Lambda, ast.ListComp, ast.SetComp, ast.DictComp, ast.GeneratorExp,
                                     ast.NamedExpr, ast.Yield, ast.YieldFrom, ast.Await)
                        namespace_names = {"locals", "globals", "vars", "eval", "exec", "super", "__class__",
                                           "__dict__", "__module__", "__qualname__", "__annotations__"}
                        if any(isinstance(n, forbidden) or isinstance(n, ast.Name) and n.id in namespace_names
                               for n in ast.walk(statement.value)):
                            fail("field defaults requiring a runtime class namespace")
                        if any(isinstance(n, ast.Name) and n.id in {*fields, *methods, node.name} for n in ast.walk(statement.value)):
                            fail("defaults reading class-local fields")
                        # A field default runs at its original class-body site,
                        # interleaved with method defaults. The native constructor
                        # later reads the capture; it must not evaluate it again.
                        serial += 1
                        captured = ast.Name(id="$pyib$tuple_default$" + str(serial), ctx=ast.Load())
                        prelude = ast.copy_location(ast.Pass(), statement)
                        prelude._pyib_definition_prelude = [ast.copy_location(ast.Assign(
                            targets=[ast.Name(id=captured.id, ctx=ast.Store())], value=copy.deepcopy(statement.value)), statement)]
                        body.append(prelude)
                        namespace[name] = captured
                        defaults.append(copy.deepcopy(captured))
                elif isinstance(statement, (ast.FunctionDef, ast.AsyncFunctionDef)):
                    if isinstance(statement, ast.AsyncFunctionDef) or statement.name in seen_methods:
                        fail("async or repeated method declarations")
                    protocol = statement.name in {"__repr__", "__str__", "__bool__"}
                    if (statement.name in NAMEDTUPLE_RUNTIME_HOOKS and not protocol or
                            statement.name in {"count", "index", "_make", "_replace", "_asdict", "_fields", "_field_defaults", "_source"}):
                        fail("custom special or tuple method " + node.name + "." + statement.name)
                    if protocol and (statement.decorator_list or statement.args.defaults or
                            statement.args.kwonlyargs or statement.args.vararg or statement.args.kwarg or
                            len(statement.args.posonlyargs) + len(statement.args.args) != 1 or
                            any(isinstance(n, (ast.Yield, ast.YieldFrom)) for n in ast.walk(statement))):
                        fail("special methods require an undecorated one-receiver signature")
                    if len(statement.decorator_list) > 1 or any(not isinstance(d, ast.Name) or
                            d.id not in {"property", "staticmethod", "classmethod"} or d.id in invalid
                            for d in statement.decorator_list):
                        fail("custom, rebound, or writable method descriptors on " + node.name + "." + statement.name)
                    if any(isinstance(n, ast.Name) and n.id in {"super", "__class__"} for n in ast.walk(statement)):
                        fail("tuple base or lexical class-cell access")
                    seen_methods.add(statement.name)
                    statement.args.defaults = [Capture().visit(copy.deepcopy(d)) for d in statement.args.defaults]
                    statement.args.kw_defaults = [None if d is None else Capture().visit(copy.deepcopy(d))
                                                  for d in statement.args.kw_defaults]
                    body.append(statement)
                elif getattr(statement, "_pyib_overload_binding", False):
                    body.append(statement)
                elif isinstance(statement, ast.Pass) or isinstance(statement, ast.Expr) and isinstance(statement.value, ast.Constant):
                    body.append(statement)
                else:
                    fail("custom members or computed class namespaces")
            if set(fields) & methods:
                fail("methods or descriptors replacing fields")
            receiver = "$pyib$namedtuple_self$"
            initializer = ast.FunctionDef(name="__init__", args=ast.arguments(
                posonlyargs=[ast.arg(arg=receiver)], args=[ast.arg(arg=n) for n in fields],
                vararg=None, kwonlyargs=[], kw_defaults=[], kwarg=None, defaults=defaults),
                body=[ast.Return(value=ast.Tuple(elts=[ast.Name(id=n, ctx=ast.Load()) for n in fields], ctx=ast.Load()))],
                decorator_list=[], returns=None, type_comment=None)
            initializer._pyib_namedtuple_method = True
            body.append(ast.copy_location(initializer, node))
            body.append(ast.copy_location(ast.Assign(targets=[ast.Name(id=NAMEDTUPLE_LAYOUT, ctx=ast.Store())],
                value=ast.Constant(value="\n".join([node.name, *fields]))), node))
            node.body, node.bases = body, []
            node._pyib_native_namedtuple = True
            return node

    return ast.fix_missing_locations(Lower().visit(tree))
