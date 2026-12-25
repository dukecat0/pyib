"""Lower proven typing.overload groups without executing Python decorators."""
import ast
import copy
import os


OVERLOAD_MODULE = "$pyib$typing"
OVERLOAD_DUMMY = "$pyib$overload_dummy$"


def native_overload_runtime():
    # Shared by every source module, matching typing's singleton dummy callable.
    return ast.parse('''def placeholder(*args, **kwargs):
 raise NotImplementedError("You should not call an overloaded function. A series of @overload-decorated functions outside a stub module should always be followed by an implementation that is not @overload-ed.")
''').body[0]


def lower_overloads(tree, resolve_module=None):
    aliases = {}
    modules = {}
    imports = set()
    for node in tree.body:
        if isinstance(node, ast.ImportFrom) and node.module == "typing" and not node.level:
            for alias in node.names:
                if alias.name == "overload":
                    aliases[alias.asname or alias.name] = node.lineno
                    imports.add(id(alias))
        elif isinstance(node, ast.Import):
            for alias in node.names:
                if alias.name == "typing":
                    modules[alias.asname or alias.name] = node.lineno
                    imports.add(id(alias))
    if not aliases and not modules:
        return tree, False
    if resolve_module is not None:
        resolved = resolve_module("typing")
        standard = os.path.join(os.path.dirname(os.__file__), "typing.py")
        if resolved is not None and (resolved[0] is None or os.path.realpath(resolved[0]) != os.path.realpath(standard)):
            return tree, False

    # Scope-insensitive invalidation deliberately gives up recognition when an
    # alias or builtin descriptor can be rebound, including in another scope.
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
                    invalid.update([*aliases, *modules, "staticmethod", "classmethod"])
                elif id(alias) not in imports:
                    invalid.add(alias.asname or alias.name.split(".")[0])
        elif isinstance(node, ast.Attribute) and isinstance(node.ctx, (ast.Store, ast.Del)):
            root = node.value
            while isinstance(root, ast.Attribute):
                root = root.value
            if isinstance(root, ast.Name):
                invalid.add(root.id)

    def overload(node):
        return (isinstance(node, ast.Name) and node.id in aliases and node.id not in invalid
                and node.lineno > aliases[node.id] or
                isinstance(node, ast.Attribute) and node.attr == "overload" and
                isinstance(node.value, ast.Name) and node.value.id in modules and
                node.value.id not in invalid and node.lineno > modules[node.value.id])

    def declaration(node):
        return isinstance(node, (ast.FunctionDef, ast.AsyncFunctionDef)) and any(overload(d) for d in node.decorator_list)

    serial = 0
    used = False

    class Lower(ast.NodeTransformer):
        depth = 0
        classes = 0
        in_protocol = False

        def is_protocol_class(self, node):
            for base in node.bases:
                target = base.value if isinstance(base, ast.Subscript) else base
                if isinstance(target, ast.Name) and target.id == "Protocol":
                    return True
                if isinstance(target, ast.Attribute) and target.attr == "Protocol":
                    return True
            return False

        def visit_FunctionDef(self, node):
            self.depth += 1
            result = self.generic_visit(node)
            self.depth -= 1
            return result

        visit_AsyncFunctionDef = visit_FunctionDef
        visit_For = visit_FunctionDef
        visit_AsyncFor = visit_FunctionDef
        visit_While = visit_FunctionDef

        def visit_ClassDef(self, node):
            self.classes += 1
            prev_protocol = self.in_protocol
            self.in_protocol = self.is_protocol_class(node)
            result = self.generic_visit(node)
            self.in_protocol = prev_protocol
            self.classes -= 1
            if any(getattr(s, "_pyib_overload_binding", False) for s in node.body):
                node._pyib_native_overloads = True
            return result

        def suite(self, body):
            nonlocal serial, used
            result = []
            index = 0
            while index < len(body):
                node = body[index]
                if not declaration(node):
                    result.append(self.visit(node))
                    index += 1
                    continue
                if self.depth or self.classes > 1:
                    raise ValueError("native overload: nested or loop-defined declarations are not supported")
                name = node.name
                stubs = []
                while index < len(body) and declaration(body[index]) and body[index].name == name:
                    stubs.append(body[index])
                    index += 1
                has_impl = not (index == len(body) or not isinstance(body[index], (ast.FunctionDef, ast.AsyncFunctionDef))
                        or body[index].name != name or declaration(body[index]))
                if not has_impl and not self.in_protocol:
                    raise ValueError("native overload: " + name + " requires a contiguous following implementation")
                descriptor = False
                for stub in stubs:
                    if descriptor and any(isinstance(n, ast.Name) and n.id == name
                            for value in [*stub.decorator_list, *stub.args.defaults, *stub.args.kw_defaults]
                            if value is not None for n in ast.walk(value)):
                        raise ValueError("native overload: references to a structural stub descriptor are not supported")
                    others = [d for d in stub.decorator_list if not overload(d)]
                    if (sum(overload(d) for d in stub.decorator_list) != 1 or
                            len(others) > 1 or others and not self.classes or any(not isinstance(d, ast.Name) or
                            d.id not in {"staticmethod", "classmethod"} or d.id in invalid for d in others)):
                        raise ValueError("native overload: extra or rebound stub decorators are not supported")
                    descriptor = bool(others and stub.decorator_list[0] is others[0])
                    serial += 1
                    helper = ast.copy_location(ast.FunctionDef(
                        name="$pyib$overload_stub$" + str(serial), args=copy.deepcopy(stub.args),
                        body=[ast.copy_location(ast.Pass(), stub)], decorator_list=[], returns=None,
                        type_comment=None), stub)
                    if hasattr(stub, "type_params"):
                        helper.type_params = copy.deepcopy(stub.type_params)
                    # Bodies cannot execute through the overload dummy. Keeping
                    # defaults on a hidden def preserves their native evaluation.
                    helper.body = [ast.copy_location(ast.Pass(), stub)]
                    helper.decorator_list = []
                    helper._pyib_overload_stub = True
                    result.append(helper)
                    binding = ast.copy_location(ast.Assign(targets=[ast.Name(id=name, ctx=ast.Store())],
                        value=ast.Name(id=OVERLOAD_DUMMY, ctx=ast.Load())), stub)
                    binding._pyib_overload_binding = True
                    result.append(binding)
                if not has_impl:
                    used = True
                    continue
                implementation = body[index]
                if descriptor and any(isinstance(n, ast.Name) and n.id == name
                        for value in [*implementation.decorator_list, *implementation.args.defaults,
                                      *implementation.args.kw_defaults]
                        if value is not None for n in ast.walk(value)):
                    raise ValueError("native overload: references to a structural stub descriptor are not supported")
                used = True
                # The final implementation retains its original body, name and
                # decorators; the next iteration visits it normally.
            return result

        def generic_visit(self, node):
            for field, old in ast.iter_fields(node):
                if isinstance(old, list):
                    if old and all(isinstance(item, ast.stmt) for item in old):
                        setattr(node, field, self.suite(old))
                    else:
                        setattr(node, field, [self.visit(item) if isinstance(item, ast.AST) else item for item in old])
                elif isinstance(old, ast.AST):
                    setattr(node, field, self.visit(old))
            return node

    tree = Lower().visit(tree)
    if used:
        capture = ast.ImportFrom(module=OVERLOAD_MODULE, names=[ast.alias(name=OVERLOAD_DUMMY)], level=0)
        position = 1 if tree.body and isinstance(tree.body[0], ast.Expr) and isinstance(tree.body[0].value, ast.Constant) and isinstance(tree.body[0].value.value, str) else 0
        while position < len(tree.body) and isinstance(tree.body[position], ast.ImportFrom) and tree.body[position].module == "__future__":
            position += 1
        tree.body.insert(position, ast.copy_location(capture, tree.body[position] if position < len(tree.body) else tree))
    return ast.fix_missing_locations(tree) if used else tree, used
