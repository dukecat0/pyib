"""Lower statically described dataclasses to ordinary native class methods.

This pass reads annotations before they are erased. It never imports dataclasses
or executes a source class, decorator, field expression, or default factory.
"""
import ast
import copy
import os


def lower_dataclasses(tree, resolve_module=None, class_specs=None):
    aliases = {}
    available = {}
    imports = []
    special_annotations = {"ClassVar", "InitVar", "KW_ONLY"}
    # Container type objects do not yet have a native first-class layout. A
    # proven builtin factory can instead be represented by an internal native
    # function returning the corresponding empty container.
    module_bound = set()
    class ModuleBindings(ast.NodeVisitor):
        def visit_Name(self, node):
            if isinstance(node.ctx, (ast.Store, ast.Del)):
                module_bound.add(node.id)

        def visit_FunctionDef(self, node):
            module_bound.add(node.name)

        visit_AsyncFunctionDef = visit_FunctionDef
        visit_ClassDef = visit_FunctionDef

        def visit_Import(self, node):
            module_bound.update(a.asname or a.name.split(".")[0] for a in node.names)

        def visit_ImportFrom(self, node):
            module_bound.update(a.asname or a.name for a in node.names)
            if any(a.name == "*" for a in node.names):
                module_bound.update({"list", "dict", "set", "tuple"})

    ModuleBindings().visit(tree)
    module_bound.update(name for n in ast.walk(tree) if isinstance(n, ast.Global) for name in n.names)
    for statement in tree.body:
        if isinstance(statement, ast.ImportFrom) and statement.module in {"dataclasses", "typing"} and not statement.level:
            special_annotations.update(a.asname or a.name for a in statement.names
                                       if a.name in {"ClassVar", "InitVar", "KW_ONLY"})
        if isinstance(statement, ast.ImportFrom) and statement.module == "dataclasses" and not statement.level:
            imports.append(statement)
            for alias in statement.names:
                if alias.name in {"dataclass", "field"}:
                    aliases[alias.asname or alias.name] = alias.name
                    available.setdefault(alias.asname or alias.name, statement.lineno)

        elif isinstance(statement, ast.Import):
            for alias in statement.names:
                if alias.name == "dataclasses":
                    imports.append(statement)
                    aliases[alias.asname or alias.name] = "module"
                    available.setdefault(alias.asname or alias.name, statement.lineno)

    if aliases and resolve_module is not None:
        resolved = resolve_module("dataclasses")
        standard_dirs = [os.path.dirname(os.__file__)]
        if os.environ.get("PYIB_STDLIB_PATH"):
            standard_dirs.extend(
                p or os.curdir for p in os.environ["PYIB_STDLIB_PATH"].split(os.pathsep)
            )
        standard_sources = {
            os.path.realpath(os.path.join(directory, "dataclasses.py"))
            for directory in standard_dirs
        }
        if resolved is not None and (resolved[0] is None or
                                     os.path.realpath(resolved[0]) not in standard_sources):
            # A local package can own this name. Its decorator is ordinary user
            # code, regardless of whether it exports the stdlib's spellings.
            return tree, {}

    # A shadowed decorator must retain ordinary Python call semantics. Even a
    # binding in another scope conservatively disables recognizing that alias.
    shadowed = {n.id for n in ast.walk(tree) if isinstance(n, ast.Name) and isinstance(n.ctx, (ast.Store, ast.Del))}
    shadowed.update(n.name for n in ast.walk(tree) if isinstance(n, (ast.FunctionDef, ast.AsyncFunctionDef, ast.ClassDef)))
    shadowed.update(n.arg for n in ast.walk(tree) if isinstance(n, ast.arg))
    shadowed.update(n.name for n in ast.walk(tree) if isinstance(n, ast.ExceptHandler) and n.name)
    for node in ast.walk(tree):
        if isinstance(node, ast.ImportFrom):
            for alias in node.names:
                if alias.name == "*":
                    shadowed.update(aliases)
                if node not in tree.body or node.module != "dataclasses" or node.level:
                    shadowed.add(alias.asname or alias.name)
        elif isinstance(node, ast.Import):
            for alias in node.names:
                if node not in tree.body or alias.name != "dataclasses":
                    shadowed.add(alias.asname or alias.name.split(".")[0])
        elif isinstance(node, ast.Attribute) and isinstance(node.ctx, (ast.Store, ast.Del)) and isinstance(node.value, ast.Name):
            shadowed.add(node.value.id)
    aliases = {name: kind for name, kind in aliases.items() if name not in shadowed}
    errors = {}
    serial = 0

    def intrinsic(node, kind):
        return (isinstance(node, ast.Name) and aliases.get(node.id) == kind and node.lineno >= available[node.id] or
                isinstance(node, ast.Attribute) and node.attr == kind and
                isinstance(node.value, ast.Name) and aliases.get(node.value.id) == "module" and
                node.lineno >= available[node.value.id])

    def scalar(node):
        if isinstance(node, ast.Constant):
            return node.value is None or type(node.value) in (bool, int, float, str)
        return (isinstance(node, ast.UnaryOp) and isinstance(node.op, (ast.UAdd, ast.USub)) and
                isinstance(node.operand, ast.Constant) and type(node.operand.value) in (int, float))

    def boolean(node, label):
        if not isinstance(node, ast.Constant) or type(node.value) is not bool:
            raise ValueError(label + " must be a literal boolean")
        return node.value

    def method(name, arguments, body, location):
        result = ast.FunctionDef(name=name, args=arguments, body=body or [ast.Pass()],
                                 decorator_list=[], returns=None, type_comment=None)
        result._pyib_dataclass_method = True
        return ast.copy_location(result, location)

    def arguments(names, defaults=(), keywords=(), keyword_defaults=()):
        return ast.arguments(posonlyargs=[], args=[ast.arg(arg=n) for n in names],
                             vararg=None, kwonlyargs=[ast.arg(arg=n) for n in keywords],
                             kw_defaults=list(keyword_defaults), kwarg=None, defaults=list(defaults))

    def attr(receiver, name):
        return ast.Attribute(value=ast.Name(id=receiver, ctx=ast.Load()), attr=name, ctx=ast.Load())

    class Lower(ast.NodeTransformer):
        scope = ()
        depth = 0

        def visit_FunctionDef(self, node):
            self.depth += 1
            previous = self.scope
            self.scope += (node.name, "<locals>")
            node = self.generic_visit(node)
            self.scope = previous
            self.depth -= 1
            return node

        visit_AsyncFunctionDef = visit_FunctionDef

        def visit_For(self, node):
            self.depth += 1
            node = self.generic_visit(node)
            self.depth -= 1
            return node

        visit_While = visit_For

        def visit_ClassDef(self, node):
            decorators = [d for d in node.decorator_list if intrinsic(d.func if isinstance(d, ast.Call) else d, "dataclass")]
            native_fields = None
            if decorators:
                try:
                    native_fields = self.lower_class(node, decorators)
                except ValueError as error:
                    errors[".".join((*self.scope, node.name))] = "native dataclass: " + str(error) + " (not supported)"
                    # Return the diagnostic without descending into unsupported
                    # field recipes or running their decorators.
                    node.decorator_list = [d for d in node.decorator_list if d not in decorators]
                    node.body = [ast.copy_location(ast.Pass(), node)]
            if class_specs is not None and not self.depth:
                class_specs.record(node, native_fields)
            previous = self.scope
            self.scope += (node.name,)
            self.depth += 1
            node = self.generic_visit(node)
            self.depth -= 1
            self.scope = previous
            before = getattr(node, "_pyib_dataclass_before", [])
            return [*before, node] if before else node

        def lower_class(self, node, decorators):
            nonlocal serial
            if self.depth or len(decorators) != 1 or len(node.decorator_list) != 1 or node.keywords:
                raise ValueError("decorated, nested, repeated, or custom-metaclass dataclass namespaces")
            if class_specs is None and node.bases:
                raise ValueError("dataclass bases need static class recipes")
            base_mro = class_specs.bases(node) if class_specs is not None else []
            module = class_specs.module if class_specs is not None else "__main__"
            if class_specs is not None and sum(isinstance(site[1], ast.ClassDef)
                                               for site in class_specs.bindings[node.name]) != 1:
                raise ValueError("repeated dataclass declarations")
            options = {"init": True, "repr": True, "eq": True, "order": False, "unsafe_hash": False,
                       "frozen": False, "match_args": True, "kw_only": False, "slots": False, "weakref_slot": False}
            decorator = decorators[0]
            if isinstance(decorator, ast.Call):
                if decorator.args:
                    raise ValueError("positional decorator arguments")
                seen = set()
                for keyword in decorator.keywords:
                    if keyword.arg not in options or keyword.arg in seen:
                        raise ValueError("unknown or repeated decorator option")
                    seen.add(keyword.arg)
                    options[keyword.arg] = boolean(keyword.value, keyword.arg)
            for name in ("order", "unsafe_hash", "slots", "weakref_slot"):
                if options[name]:
                    raise ValueError(name + " dataclasses")

            fields = {}
            factories = {}
            factory_modules = {}
            for base in reversed(base_mro):
                for name, info in (class_specs.registry[base]["fields"] or {}).items():
                    fields[name] = (copy.deepcopy(info["settings"]), copy.deepcopy(info["default"]))
                    if info["factory"] is None:
                        factories.pop(name, None)
                        factory_modules.pop(name, None)
                    else:
                        factories[name] = info["factory"]
                        factory_modules[name] = info["module"]
            own_fields = set()
            field_names = {s.target.id for s in node.body if isinstance(s, ast.AnnAssign) and isinstance(s.target, ast.Name)}
            methods = {s.name for s in node.body if isinstance(s, (ast.FunctionDef, ast.AsyncFunctionDef))}
            if "__hash__" in methods:
                raise ValueError("custom dataclass hash methods")
            replacements = {}
            class_names = field_names | methods
            for statement in node.body:
                if isinstance(statement, ast.Assign):
                    class_names.update(n.id for t in statement.targets for n in ast.walk(t) if isinstance(n, ast.Name))
            sentinel = None
            before = []
            for statement in node.body:
                if getattr(statement, "_pyib_overload_binding", False):
                    continue
                if isinstance(statement, ast.AnnAssign) and isinstance(statement.target, ast.Name):
                    name = statement.target.id
                    if name in own_fields:
                        raise ValueError("repeated field annotations")
                    own_fields.add(name)
                    factories.pop(name, None)
                    factory_modules.pop(name, None)
                    if name.startswith("__") or name in methods:
                        raise ValueError("descriptor or special-name fields")
                    # These annotations change constructor semantics. They must
                    # not be mistaken for ordinary instance fields after erasure.
                    annotation = statement.annotation
                    if isinstance(annotation, ast.Constant) and isinstance(annotation.value, str):
                        try:
                            annotation = ast.parse(annotation.value, mode="eval").body
                        except SyntaxError:
                            raise ValueError("unresolved field annotations")
                    if any(isinstance(n, ast.Name) and n.id in special_annotations or
                           isinstance(n, ast.Attribute) and n.attr in {"ClassVar", "InitVar", "KW_ONLY"}
                           for n in ast.walk(annotation)):
                        raise ValueError("ClassVar, InitVar, or KW_ONLY fields")
                    settings = {"init": True, "repr": True, "compare": True, "kw_only": options["kw_only"]}
                    default = statement.value
                    if default is None and class_specs is not None:
                        default = class_specs.default(base_mro, name)
                    factory = None
                    has_factory = False
                    if isinstance(default, ast.Call) and intrinsic(default.func, "field"):
                        if default.args:
                            raise ValueError("positional field arguments")
                        seen = set()
                        default_value = None
                        for keyword in default.keywords:
                            if keyword.arg in seen:
                                raise ValueError("repeated field option")
                            seen.add(keyword.arg)
                            if keyword.arg == "default":
                                default_value = keyword.value
                            elif keyword.arg == "default_factory":
                                factory = keyword.value
                                has_factory = True
                            elif keyword.arg in settings:
                                settings[keyword.arg] = boolean(keyword.value, keyword.arg)
                            else:
                                raise ValueError("field option " + str(keyword.arg))
                        if has_factory and "default" in seen:
                            raise ValueError("a field cannot have both default and default_factory")
                        default = default_value
                    prelude = []
                    if has_factory:
                        if any(isinstance(n, ast.Name) and n.id in class_names for n in ast.walk(factory)):
                            raise ValueError("factory expressions reading class-local names")
                        serial += 1
                        captured = "$pyib$dataclass_factory$" + str(serial)
                        if isinstance(factory, ast.Name) and factory.id in {"list", "dict", "set"}:
                            if factory.id not in module_bound:
                                empty = {"list": lambda: ast.List(elts=[], ctx=ast.Load()),
                                         "dict": lambda: ast.Dict(keys=[], values=[]),
                                         "set": lambda: ast.Set(elts=[])}[factory.id]()
                                wrapper = captured + "$call"
                                prelude.append(method(wrapper, arguments([]), [ast.Return(value=empty)], statement))
                                factory = ast.Name(id=wrapper, ctx=ast.Load())
                            else:
                                # Capturing builtin container values while that
                                # builtin name is rebound needs first-class
                                # container type objects, a separate feature.
                                raise ValueError("rebound builtin container factory " + factory.id)
                        prelude.append(ast.copy_location(ast.Assign(
                            targets=[ast.Name(id=captured, ctx=ast.Store())], value=factory), statement))
                        factories[name] = captured
                        factory_modules[name] = module
                        if settings["init"]:
                            if sentinel is None:
                                serial += 1
                                sentinel = "$pyib$dataclass_missing$" + str(serial)
                                before.append(ast.copy_location(ast.Assign(
                                    targets=[ast.Name(id=sentinel, ctx=ast.Store())],
                                    value=ast.List(elts=[], ctx=ast.Load())), node))
                            default = ast.copy_location(ast.Name(id=sentinel, ctx=ast.Load()), statement)
                    if default is not None and not scalar(default):
                        if not has_factory:
                            raise ValueError("non-scalar or computed field defaults")
                    if isinstance(default, ast.UnaryOp):
                        default = ast.copy_location(ast.Constant(value=ast.literal_eval(default)), default)
                    fields[name] = (settings, default)
                    replacements[id(statement)] = ast.copy_location(ast.AnnAssign(
                        target=statement.target, annotation=statement.annotation,
                        value=None if has_factory or statement.value is None else copy.deepcopy(default), simple=1), statement)
                    replacements[id(statement)]._pyib_definition_prelude = prelude
                elif (isinstance(statement, (ast.FunctionDef, ast.AsyncFunctionDef, ast.Pass)) or
                      isinstance(statement, ast.Expr) and isinstance(statement.value, ast.Constant)):
                    continue
                elif isinstance(statement, ast.Assign) and scalar(statement.value):
                    if any(not isinstance(t, ast.Name) or t.id in field_names or
                           t.id in {"__init__", "__repr__", "__eq__", "__post_init__"} for t in statement.targets):
                        raise ValueError("rebinding annotated or special members")
                    if any(isinstance(t, ast.Name) and t.id == "__hash__" for t in statement.targets):
                        if not isinstance(statement.value, ast.Constant) or statement.value.value is not None:
                            raise ValueError("custom dataclass hash values")
                    continue
                else:
                    raise ValueError("computed class body statements")

            for name, captured in list(factories.items()):
                if factory_modules[name] != module:
                    serial += 1
                    temporary = "$pyib$dataclass_import$" + str(serial)
                    local = "$pyib$dataclass_factory$" + str(serial)
                    before.append(ast.copy_location(ast.ImportFrom(module=factory_modules[name],
                        names=[ast.alias(name=captured, asname=temporary)], level=0), node))
                    before.append(ast.copy_location(ast.Assign(targets=[ast.Name(id=local, ctx=ast.Store())],
                        value=ast.Name(id=temporary, ctx=ast.Load())), node))
                    factories[name] = local
                    factory_modules[name] = module
                settings, _ = fields[name]
                if settings["init"] and name not in own_fields:
                    if sentinel is None:
                        serial += 1
                        sentinel = "$pyib$dataclass_missing$" + str(serial)
                        before.append(ast.copy_location(ast.Assign(targets=[ast.Name(id=sentinel, ctx=ast.Store())],
                            value=ast.List(elts=[], ctx=ast.Load())), node))
                    fields[name] = (settings, ast.copy_location(ast.Name(id=sentinel, ctx=ast.Load()), node))

            positional = [(n, d) for n, (s, d) in fields.items() if s["init"] and not s["kw_only"]]
            keywords = [(n, d) for n, (s, d) in fields.items() if s["init"] and s["kw_only"]]
            found_default = False
            for name, default in positional:
                if default is not None:
                    found_default = True
                elif found_default:
                    raise ValueError("required positional field following a default")
            generated = []
            receiver = "__dataclass_self__" if "self" in fields else "self"
            if options["init"] and "__init__" not in methods:
                body = []
                for name, (settings, _) in fields.items():
                    if not settings["init"] and name not in factories:
                        continue
                    value = ast.Name(id=name, ctx=ast.Load())
                    if name in factories:
                        call = ast.Call(func=ast.Name(id=factories[name], ctx=ast.Load()), args=[], keywords=[])
                        value = ast.IfExp(test=ast.Compare(left=value, ops=[ast.Is()],
                            comparators=[ast.Name(id=sentinel, ctx=ast.Load())]), body=call, orelse=value) if settings["init"] else call
                    body.append(ast.Assign(targets=[ast.Attribute(value=ast.Name(id=receiver, ctx=ast.Load()),
                                                                 attr=name, ctx=ast.Store())], value=value))
                if "__post_init__" in methods or class_specs is not None and class_specs.post_init(base_mro, methods):
                    body.append(ast.Expr(value=ast.Call(func=attr(receiver, "__post_init__"), args=[], keywords=[])))
                generated.append(method("__init__", arguments([receiver] + [n for n, _ in positional],
                    [copy.deepcopy(d) for _, d in positional if d is not None],
                    [n for n, _ in keywords], [copy.deepcopy(d) for _, d in keywords]), body, node))
            if options["repr"] and "__repr__" not in methods:
                serial += 1
                active = "$pyib$dataclass_repr$" + str(serial)
                before.append(ast.copy_location(ast.Assign(
                    targets=[ast.Name(id=active, ctx=ast.Store())], value=ast.List(elts=[], ctx=ast.Load())), node))
                parts = [ast.FormattedValue(value=ast.Attribute(value=attr("self", "__class__"),
                    attr="__qualname__", ctx=ast.Load()), conversion=-1, format_spec=None), ast.Constant(value="(")]
                names = [n for n, (s, _) in fields.items() if s["repr"]]
                for index, name in enumerate(names):
                    parts += [ast.Constant(value=(", " if index else "") + name + "="),
                              ast.FormattedValue(value=attr("self", name), conversion=114, format_spec=None)]
                parts.append(ast.Constant(value=")"))
                guard = ast.For(target=ast.Name(id="$pyib$active", ctx=ast.Store()),
                    iter=ast.Name(id=active, ctx=ast.Load()), body=[ast.If(
                        test=ast.Compare(left=ast.Name(id="$pyib$active", ctx=ast.Load()), ops=[ast.Is()],
                                         comparators=[ast.Name(id="self", ctx=ast.Load())]),
                        body=[ast.Return(value=ast.Constant(value="..."))], orelse=[])], orelse=[])
                call = lambda name, args: ast.Expr(value=ast.Call(func=ast.Attribute(
                    value=ast.Name(id=active, ctx=ast.Load()), attr=name, ctx=ast.Load()), args=args, keywords=[]))
                generated.append(method("__repr__", arguments(["self"]), [guard,
                    call("append", [ast.Name(id="self", ctx=ast.Load())]),
                    ast.Try(body=[ast.Return(value=ast.JoinedStr(values=parts))], handlers=[], orelse=[],
                            finalbody=[call("pop", [])])], node))
            if options["eq"] and "__eq__" not in methods:
                names = [n for n, (s, _) in fields.items() if s["compare"]]
                values = lambda who: ast.Tuple(elts=[attr(who, n) for n in names], ctx=ast.Load())
                generated.append(method("__eq__", arguments(["self", "other"]), [
                    ast.If(test=ast.Compare(left=attr("self", "__class__"), ops=[ast.Is()], comparators=[attr("other", "__class__")]),
                           body=[ast.Return(value=ast.Compare(left=values("self"), ops=[ast.Eq()], comparators=[values("other")]))], orelse=[]),
                    ast.Return(value=ast.Constant(value=False))], node))
            if options["frozen"] and options["eq"]:
                # A frozen dataclass with eq hashes by its compared fields, the
                # way `dataclasses` generates `__hash__` for it.
                names = [n for n, (s, _) in fields.items() if s["compare"]]
                generated.append(method("__hash__", arguments(["self"]), [ast.Return(value=ast.Call(
                    func=ast.Name(id="hash", ctx=ast.Load()),
                    args=[ast.Tuple(elts=[attr("self", n) for n in names], ctx=ast.Load())], keywords=[]))], node))
            elif options["eq"] or "__eq__" in methods:
                generated.append(ast.copy_location(ast.Assign(targets=[ast.Name(id="__hash__", ctx=ast.Store())], value=ast.Constant(value=None)), node))
            if options["frozen"]:
                # Assignment to a field after `__init__` raises in CPython;
                # pyib cannot intercept it, so the module is checked below for
                # any such assignment and refused if one exists.
                frozen_fields.update(fields)
                for statement in generated:
                    if isinstance(statement, ast.FunctionDef) and statement.name == "__init__":
                        statement._pyib_frozen_init = True
            node.body = [replacements.get(id(s), s) for s in node.body] + generated
            node.decorator_list = []
            node._pyib_dataclass_before = before
            node._pyib_native_dataclass = True
            return {name: {"settings": copy.deepcopy(settings), "default": copy.deepcopy(default),
                           "factory": factories.get(name), "module": factory_modules.get(name, module)}
                    for name, (settings, default) in fields.items()}

    frozen_fields = set()
    tree = Lower().visit(tree)
    if frozen_fields:
        class FrozenStores(ast.NodeVisitor):
            def visit_FunctionDef(self, node):
                if not getattr(node, "_pyib_frozen_init", False):
                    self.generic_visit(node)

            visit_AsyncFunctionDef = visit_FunctionDef

            def visit_Attribute(self, node):
                if isinstance(node.ctx, (ast.Store, ast.Del)) and node.attr in frozen_fields:
                    errors.setdefault("<module>", "native dataclass: assigning '" + node.attr +
                                      "', a field name of a frozen dataclass (not supported)")
                self.generic_visit(node)

        FrozenStores().visit(tree)
    if class_specs is not None:
        class_specs.publish()
    # Only imports entirely consumed by the static lowering disappear. Other
    # dataclasses APIs remain ordinary imports and receive normal diagnostics.
    used = {n.id for n in ast.walk(tree) if isinstance(n, ast.Name) and isinstance(n.ctx, ast.Load)}
    for statement in imports:
        statement.names = [a for a in statement.names if
                           (a.asname or a.name) in used or (a.asname or a.name) not in aliases]
    tree.body = [s for s in tree.body if not isinstance(s, (ast.Import, ast.ImportFrom)) or s.names]
    return tree, errors
