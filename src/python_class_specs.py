"""Static class namespaces used by native dataclass inheritance.

No class or decorator is executed here. Unknown bases, dynamic namespaces and
layout hooks remain explicit refusals instead of acquiring an object layout.
"""
import ast
import copy


class NativeClassSpecs:
    def __init__(self, tree, module, is_package, registry):
        self.tree = tree
        self.module = module
        self.registry = registry
        self.bindings = {}
        owner = self

        def bind(name, node, external=None):
            owner.bindings.setdefault(name, []).append((node.lineno, node, external))

        class Bindings(ast.NodeVisitor):
            def visit_Name(self, node):
                if isinstance(node.ctx, (ast.Store, ast.Del)):
                    bind(node.id, node)

            def visit_ClassDef(self, node):
                bind(node.name, node)

            visit_FunctionDef = visit_ClassDef
            visit_AsyncFunctionDef = visit_ClassDef

            def visit_Import(self, node):
                for alias in node.names:
                    bind(alias.asname or alias.name.split(".")[0], node,
                         alias.name if alias.asname else alias.name.split(".")[0])

            def visit_ImportFrom(self, node):
                parts = [] if module == "__main__" else module.split(".")
                if not is_package:
                    parts = parts[:-1]
                if node.level:
                    parts = parts[:len(parts) - node.level + 1]
                    source = ".".join([*parts, *([node.module] if node.module else [])])
                else:
                    source = node.module or ""
                for alias in node.names:
                    bind(alias.asname or alias.name, node, source + "." + alias.name)

        Bindings().visit(tree)
        for sites in self.bindings.values():
            sites.sort(key=lambda item: item[0])
        self.registry.setdefault("$builtins:object", {
            "mro": ["$builtins:object"], "fields": None, "values": {},
            "members": set(), "methods": set(), "exported": True,
        })
        self.registry.setdefault("$builtins:threading.local", {
            "mro": ["$builtins:threading.local", "$builtins:object"], "fields": None,
            "values": {}, "members": set(), "methods": set(), "exported": True,
        })

    def resolve(self, expression, node):
        parts = []
        while isinstance(expression, ast.Attribute):
            parts.insert(0, expression.attr)
            expression = expression.value
        if not isinstance(expression, ast.Name):
            raise ValueError("computed or generic base classes")
        name = expression.id
        sites = [s for s in self.bindings.get(name, ()) if s[0] < node.lineno]
        if not sites:
            if name == "object" and not parts and name not in self.bindings:
                return "$builtins:object"
            raise ValueError("base " + ast.unparse(expression) + " is not statically available")
        _, binding, external = sites[-1]
        if external is not None:
            full = ".".join([external, *parts])
            if full in {"threading.local", "_thread._local"}:
                return "$builtins:threading.local"
            module, _, class_name = full.rpartition(".")
            key = module + ":" + class_name
            info = self.registry.get(key)
            if info is None or not info.get("exported", False):
                raise ValueError("base " + full + " has no static native class recipe")
        else:
            key = self.module + ":" + name
            info = self.registry.get(key)
            if parts or not isinstance(binding, ast.ClassDef) or info is None or info.get("line") != binding.lineno or not info.get("exported"):
                raise ValueError("rebound or dynamic base " + name)
        if info.get("error"):
            raise ValueError("base " + key + ": " + info["error"])
        return info["mro"][0]

    def publish(self):
        # Explicit import aliases and package re-exports retain the canonical
        # class identity. Arbitrary assignments remain dynamic, not recipes.
        for name, sites in self.bindings.items():
            _, _, external = sites[-1]
            if external is not None:
                module, _, class_name = external.rpartition(".")
                target = self.registry.get(module + ":" + class_name)
                if target is not None and target.get("exported", False):
                    self.registry[self.module + ":" + name] = target

    def bases(self, node):
        bases = [self.resolve(base, node) for base in node.bases] or ["$builtins:object"]
        pending = [list(self.registry[base]["mro"]) for base in bases] + [list(bases)]
        result = []
        while any(pending):
            pending = [sequence for sequence in pending if sequence]
            head = next((sequence[0] for sequence in pending
                         if all(sequence[0] not in other[1:] for other in pending)), None)
            if head is None:
                raise ValueError("inconsistent or repeated base classes")
            result.append(head)
            for sequence in pending:
                if sequence[0] == head:
                    sequence.pop(0)
        return result

    def default(self, mro, name):
        for base in mro:
            info = self.registry[base]
            if name in info["values"]:
                return copy.deepcopy(info["values"][name])
            if name in info["members"]:
                raise ValueError("inherited descriptor or callable default for " + name)
        return None

    def post_init(self, mro, own_methods):
        if "__post_init__" in own_methods:
            return True
        for base in mro:
            info = self.registry[base]
            if "__post_init__" in info["members"]:
                if "__post_init__" not in info["methods"]:
                    raise ValueError("non-callable inherited __post_init__")
                return True
        return False

    def record(self, node, fields=None):
        if node not in self.tree.body:
            return
        key = self.module + ":" + node.name
        values, members, methods = {}, set(), set()
        info = {"line": node.lineno, "values": values, "members": members, "methods": methods,
                "fields": fields, "exported": self.bindings[node.name][-1][1] is node}
        try:
            if getattr(node, "_pyib_native_namedtuple", False):
                raise ValueError("native NamedTuple bases require immutable tuple layouts")
            if sum(isinstance(site[1], ast.ClassDef) for site in self.bindings[node.name]) != 1:
                raise ValueError("repeated class declarations")
            if node.decorator_list or node.keywords:
                raise ValueError("decorated or custom-metaclass namespace")
            mro = self.bases(node)
            info["mro"] = [key, *mro]
            for statement in node.body:
                if getattr(statement, "_pyib_overload_binding", False) or getattr(statement, "_pyib_overload_stub", False):
                    continue
                if isinstance(statement, (ast.FunctionDef, ast.AsyncFunctionDef)):
                    members.add(statement.name)
                    if not any(isinstance(d, ast.Name) and d.id == "property" or
                               isinstance(d, ast.Attribute) and d.attr == "property"
                               for d in statement.decorator_list):
                        methods.add(statement.name)
                elif isinstance(statement, (ast.Assign, ast.AnnAssign)):
                    if statement.value is None:
                        continue
                    targets = statement.targets if isinstance(statement, ast.Assign) else [statement.target]
                    for target in targets:
                        if not isinstance(target, ast.Name):
                            raise ValueError("computed class namespace")
                        value = ast.literal_eval(statement.value)
                        if value is not None and type(value) not in (str, int, float, bool):
                            raise ValueError("non-scalar class namespace")
                        values[target.id] = ast.copy_location(ast.Constant(value=value), statement.value)
                        members.add(target.id)
                elif not (isinstance(statement, ast.Pass) or
                          isinstance(statement, ast.Expr) and isinstance(statement.value, ast.Constant)):
                    raise ValueError("computed class namespace")
            if members & {"__new__", "__init_subclass__", "__getattribute__", "__getattr__",
                          "__setattr__", "__delattr__", "__mro_entries__"}:
                raise ValueError("custom allocation, attribute, or subclass hooks")
            if fields is None:
                info["fields"] = next((self.registry[base]["fields"] for base in mro
                                       if self.registry[base]["fields"] is not None), None)
        except (ValueError, TypeError) as error:
            info["error"] = str(error)
            info["mro"] = [key]
        self.registry[key] = info
