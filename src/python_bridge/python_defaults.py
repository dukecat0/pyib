"""Expose class-definition evaluation to native module initialization."""
import ast
import copy


def lower_method_defaults(tree):
    bindings = {}
    errors = {}
    decorated = {}
    runtime_classes = set()
    serial = 0

    class Lower(ast.NodeTransformer):
        depth = 0
        scope = ()

        def visit_FunctionDef(self, node):
            self.depth += 1
            previous = self.scope
            self.scope += (node.name, "<locals>")
            result = self.generic_visit(node)
            self.scope = previous
            self.depth -= 1
            return result

        visit_AsyncFunctionDef = visit_FunctionDef

        def visit_For(self, node):
            self.depth += 1
            result = self.generic_visit(node)
            self.depth -= 1
            return result

        visit_While = visit_For

        def visit_ClassDef(self, node):
            nonlocal serial
            class_decorators = node.decorator_list
            class_before, captured_decorators = [], []
            if class_decorators:
                name = ".".join((*self.scope, node.name))
                if (node not in tree.body or node.keywords or getattr(node, "type_params", ()) or
                        any(not isinstance(base, (ast.Name, ast.Attribute)) for base in node.bases) or
                        sum(isinstance(s, ast.ClassDef) and s.name == node.name for s in tree.body) != 1):
                    errors[name] = "class decorators require a single module-level declaration with static bases and no metaclass"
                    return node
                # Evaluate expressions before the class body and its captured
                # defaults; CPython applies these values after class creation.
                # Keep the final STORE_NAME after all applications so a
                # decorator still observes the previous binding of the name.
                for expression in class_decorators:
                    serial += 1
                    temporary = "$pyib$class_decorator$" + str(serial)
                    class_before.append(ast.copy_location(ast.Assign(
                        targets=[ast.Name(id=temporary, ctx=ast.Store())],
                        value=expression), expression))
                    captured_decorators.append(ast.copy_location(ast.Name(id=temporary, ctx=ast.Load()), expression))
                node.decorator_list = []
                runtime_classes.add(node.name)
            methods = [s for s in node.body if isinstance(s, (ast.FunctionDef, ast.AsyncFunctionDef))]
            def structural(d):
                return (isinstance(d, ast.Name) and d.id in {"staticmethod", "classmethod", "property", "abstractmethod"} or
                        isinstance(d, ast.Attribute) and d.attr in {"property", "abstractmethod", "setter", "deleter"})

            custom = {id(m): [d for d in m.decorator_list if not structural(d)] for m in methods}
            has_decorators = any(custom.values())
            selected = [m for m in methods if m.args.defaults or any(d is not None for d in m.args.kw_defaults)]
            # Preserve the existing positional-constant path for classes which
            # need no lowered defaults. Once participating, capture *all*
            # method defaults so their side effects retain definition order.
            participates = bool(class_decorators) or any(m.args.kwonlyargs or getattr(m, "_pyib_dataclass_method", False)
                               or getattr(m, "_pyib_namedtuple_method", False)
                               or getattr(node, "_pyib_native_namedtuple", False)
                               or getattr(m, "_pyib_overload_stub", False)
                               or getattr(node, "_pyib_native_overloads", False)
                               or getattr(node, "_pyib_native_dataclass", False) for m in selected)
            if not participates and not has_decorators:
                selected = []
            has_preludes = any(getattr(s, "_pyib_definition_prelude", ()) for s in node.body)
            # A class-level container (`SPECIAL_TOKENS = ["bos", "eos"]`) is a
            # rooted module global shared by class and instance reads; enums,
            # NamedTuples and TypedDicts keep their own member handling.
            special_base = any(isinstance(b, (ast.Name, ast.Attribute)) and
                               (b.id if isinstance(b, ast.Name) else b.attr) in
                               {"Enum", "IntEnum", "StrEnum", "Flag", "IntFlag", "NamedTuple", "TypedDict"}
                               for b in node.bases)
            has_containers = not special_base and any(
                isinstance(s, (ast.Assign, ast.AnnAssign))
                and isinstance(s.value, (ast.List, ast.Dict, ast.Set, ast.Tuple, ast.Call))
                for s in node.body)
            has_metaclass = any(kw.arg == "metaclass" for kw in node.keywords)
            if not selected and not has_preludes and not has_decorators and not class_decorators and not has_containers and not has_metaclass:
                self.depth += 1
                previous = self.scope
                self.scope += (node.name,)
                result = self.generic_visit(node)
                self.scope = previous
                self.depth -= 1
                return result
            # Straight-line class data and defaults are evaluated by native
            # module initialization, in source order. Each assignment gets its
            # own capture: rebinding a class name must not change older defaults.
            safe_statement = lambda s: (
                isinstance(s, (ast.FunctionDef, ast.AsyncFunctionDef, ast.Pass)) or
                isinstance(s, ast.Expr) and isinstance(s.value, ast.Constant) or
                isinstance(s, ast.Delete) and all(isinstance(t, ast.Name) for t in s.targets) or
                isinstance(s, (ast.Assign, ast.AnnAssign)) and
                all(isinstance(t, ast.Name) for t in
                    (s.targets if isinstance(s, ast.Assign) else [s.target])))
            def recognized(method):
                if not custom[id(method)]:
                    return True
                if isinstance(method, ast.AsyncFunctionDef):
                    return False
                # Ordinary methods, optionally enclosed in one structural
                # static/class method decorator. Other descriptor layouts and
                # special-method callbacks need their own binding support.
                if method.name.startswith("__") or method.name.startswith("$pyib$"):
                    return False
                outer = [d for d in method.decorator_list if structural(d)]
                return (not outer or len(outer) == 1 and outer[0] is method.decorator_list[0] and
                        isinstance(outer[0], ast.Name) and outer[0].id in {"staticmethod", "classmethod"})

            # Comprehensions and lambdas have different lookup rules from the
            # surrounding class. Namespace introspection and named expressions
            # likewise need a real runtime class frame, not capture substitution.
            forbidden = (ast.Lambda, ast.ListComp, ast.SetComp, ast.DictComp,
                         ast.GeneratorExp, ast.NamedExpr, ast.Yield, ast.YieldFrom, ast.Await)
            namespace_names = {"locals", "globals", "vars", "eval", "exec", "super",
                               "__class__", "__dict__", "__module__", "__qualname__", "__annotations__"}
            expressions = [s.value for s in node.body
                           if isinstance(s, (ast.Assign, ast.AnnAssign)) and s.value is not None]
            expressions += [d for m in selected for d in [*m.args.defaults, *m.args.kw_defaults] if d is not None]
            expressions += [d for m in methods for d in custom[id(m)]]
            bound_methods = set()
            reads_method = False
            for s in node.body:
                values = ([s.value] if isinstance(s, (ast.Assign, ast.AnnAssign)) and s.value is not None
                          else [d for d in [*s.args.defaults, *s.args.kw_defaults] if d is not None]
                          if isinstance(s, (ast.FunctionDef, ast.AsyncFunctionDef)) else [])
                reads_method |= any(isinstance(n, ast.Name) and n.id in bound_methods
                                    for value in values for n in ast.walk(value))
                if isinstance(s, (ast.FunctionDef, ast.AsyncFunctionDef)):
                    reads_method |= any(isinstance(n, ast.Name) and n.id in bound_methods
                                        for value in custom[id(s)] for n in ast.walk(value))
                if isinstance(s, (ast.FunctionDef, ast.AsyncFunctionDef)):
                    bound_methods.add(s.name)
                elif isinstance(s, (ast.Assign, ast.AnnAssign)) and s.value is not None:
                    bound_methods.difference_update(t.id for t in
                        (s.targets if isinstance(s, ast.Assign) else [s.target]) if isinstance(t, ast.Name))
            def literal_slots(expression):
                if isinstance(expression, ast.Constant) and isinstance(expression.value, str):
                    return [expression.value]
                if isinstance(expression, (ast.Tuple, ast.List)) and all(
                    isinstance(item, ast.Constant) and isinstance(item.value, str)
                    for item in expression.elts
                ):
                    return [item.value for item in expression.elts]
                return None

            simple = (not self.depth and not node.decorator_list and not node.keywords and
                      all(isinstance(b, (ast.Name, ast.Attribute)) for b in node.bases) and
                      all(safe_statement(s) for s in node.body) and all(recognized(m) for m in methods) and
                      (not has_decorators or len({m.name for m in methods}) == len(methods)) and
                      not any(isinstance(s, (ast.Assign, ast.AnnAssign)) and s.value is not None and
                          not getattr(s, "_pyib_overload_binding", False) and
                          not isinstance(s.value, ast.Constant) and any(isinstance(t, ast.Name) and
                              t.id.startswith("__") and t.id.endswith("__") and
                              not (t.id == "__slots__" and literal_slots(s.value) is not None)
                              for t in (s.targets if isinstance(s, ast.Assign) else [s.target])) for s in node.body) and
                      not reads_method and not any(isinstance(n, forbidden) or
                          isinstance(n, ast.Name) and n.id in namespace_names
                          for value in expressions for n in ast.walk(value)))
            if class_decorators and not simple:
                errors[".".join((*self.scope, node.name))] = "class decorators requiring a runtime class namespace are not supported"
            before = []
            extra_slots = []
            namespace = {}
            class Capture(ast.NodeTransformer):
                def visit_Name(self, expression):
                    if isinstance(expression.ctx, ast.Load) and expression.id in namespace:
                        return ast.copy_location(copy.deepcopy(namespace[expression.id]), expression)
                    return expression

            for method in node.body:
                before.extend(getattr(method, "_pyib_definition_prelude", ()))
                decorator_values = []
                if isinstance(method, (ast.FunctionDef, ast.AsyncFunctionDef)) and custom[id(method)]:
                    name = ".".join((*self.scope, node.name, method.name))
                    if not simple:
                        errors[name] = "method decorators requiring a runtime class namespace or descriptor layout are not supported"
                    else:
                        # Python evaluates decorator expressions top-to-bottom
                        # before defaults, then applies them bottom-to-top.
                        for expression in custom[id(method)]:
                            serial += 1
                            temporary = "$pyib$decorator$" + str(serial)
                            before.append(ast.copy_location(ast.Assign(targets=[ast.Name(id=temporary, ctx=ast.Store())],
                                value=Capture().visit(copy.deepcopy(expression))), expression))
                            decorator_values.append(temporary)
                        method.decorator_list = [d for d in method.decorator_list if structural(d)]
                if simple and isinstance(method, ast.Delete):
                    for t in method.targets:
                        namespace.pop(t.id, None)
                    continue
                if simple and isinstance(method, (ast.Assign, ast.AnnAssign)) and method.value is not None:
                    expression = Capture().visit(copy.deepcopy(method.value))
                    targets = method.targets if isinstance(method, ast.Assign) else [method.target]
                    if any(isinstance(t, ast.Name) and t.id == "__slots__" for t in targets):
                        parsed_slots = literal_slots(expression)
                        if parsed_slots is not None:
                            extra_slots.append(ast.copy_location(ast.Assign(
                                targets=[ast.Name(id="$pyib$slots$", ctx=ast.Store())],
                                value=ast.Constant(value="\n".join(parsed_slots))), method))
                    # Keep literal scalar stores available to the existing
                    # constant/hash/enum machinery. Other values use rooted
                    # module globals, shared by class and instance lookups.
                    if isinstance(expression, ast.Constant):
                        replacement = expression
                    else:
                        serial += 1
                        prefix = "$pyib$overload_binding$" if getattr(method, "_pyib_overload_binding", False) else "$pyib$class_value$"
                        temporary = prefix + str(serial)
                        before.append(ast.copy_location(ast.Assign(
                            targets=[ast.Name(id=temporary, ctx=ast.Store())], value=expression), method))
                        replacement = ast.copy_location(ast.Name(id=temporary, ctx=ast.Load()), expression)
                    method.value = replacement
                    namespace.update((t.id, replacement) for t in targets)
                if method not in selected and not decorator_values:
                    if isinstance(method, (ast.FunctionDef, ast.AsyncFunctionDef)):
                        namespace.pop(method.name, None)
                    continue
                name = ".".join((*self.scope, node.name, method.name))
                arguments = [*method.args.posonlyargs, *method.args.args]
                positional = list(zip(arguments[len(arguments) - len(method.args.defaults):], method.args.defaults))
                keyword = [(a, d) for a, d in zip(method.args.kwonlyargs, method.args.kw_defaults) if d is not None]
                if not simple:
                    if all(isinstance(expression, ast.Constant) for _, expression in positional + keyword):
                        continue
                    errors[name] = "method defaults requiring a runtime class namespace are not supported"
                    continue
                mapping = {}
                replacements = {}
                for argument, expression in positional + keyword:
                    serial += 1
                    temporary = "$pyib$method_default$" + str(serial)
                    assignment = ast.Assign(targets=[ast.Name(id=temporary, ctx=ast.Store())],
                                            value=Capture().visit(copy.deepcopy(expression)))
                    before.append(ast.copy_location(assignment, expression))
                    replacements[id(expression)] = ast.copy_location(ast.Name(id=temporary, ctx=ast.Load()), expression)
                    parameter = argument.arg
                    if parameter.startswith("__") and not parameter.endswith("__") and node.name.lstrip("_"):
                        parameter = "_" + node.name.lstrip("_") + parameter
                    mapping[parameter] = temporary
                method.args.defaults = [replacements[id(d)] for d in method.args.defaults]
                method.args.kw_defaults = [None if d is None else replacements[id(d)] for d in method.args.kw_defaults]
                bindings[name] = mapping
                if decorator_values:
                    # This unspellable native symbol refers to the raw compiled
                    # class method; its body retains its class's lexical scope.
                    value = ast.Name(id="$pyib$raw_method$" + ".".join((*self.scope, node.name, method.name)), ctx=ast.Load())
                    for temporary in reversed(decorator_values):
                        value = ast.Call(func=ast.Name(id=temporary, ctx=ast.Load()), args=[value], keywords=[])
                    serial += 1
                    captured = "$pyib$method$" + str(serial)
                    before.append(ast.copy_location(ast.Assign(targets=[ast.Name(id=captured, ctx=ast.Store())], value=value), method))
                    decorated[name] = captured
                namespace.pop(method.name, None)
            # A chained assignment shares its capture but each STORE_NAME must
            # load it explicitly, so bytecode collection can recognize every name.
            body = []
            for statement in node.body:
                if simple and isinstance(statement, ast.Assign) and len(statement.targets) > 1:
                    body.extend(ast.copy_location(ast.Assign(targets=[target],
                        value=copy.deepcopy(statement.value)), statement) for target in statement.targets)
                else:
                    body.append(statement)
            body.extend(extra_slots)
            for kw in node.keywords:
                if kw.arg == "metaclass":
                    meta_name = (
                        kw.value.id if isinstance(kw.value, ast.Name)
                        else kw.value.attr if isinstance(kw.value, ast.Attribute)
                        else None
                    )
                    if meta_name and meta_name != "ABCMeta":
                        body.append(ast.copy_location(ast.Assign(
                            targets=[ast.Name(id="$pyib$metaclass$", ctx=ast.Store())],
                            value=ast.Constant(value=meta_name)), node))
            node.body = body
            # Method bodies still need visiting for nested-class diagnostics.
            self.depth += 1
            previous = self.scope
            self.scope += (node.name,)
            node = self.generic_visit(node)
            self.scope = previous
            self.depth -= 1
            node.decorator_list = captured_decorators
            return [*class_before, *before, node]

    return Lower().visit(tree), bindings, errors, decorated, sorted(runtime_classes)
