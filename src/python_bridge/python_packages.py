"""Read pure-Python packages without importing or executing their code.

Embedded in the bytecode extractor, which runs with Python's site hooks disabled.
Python is used at build time only; discovered modules become native code units.
"""
import ast
import os
from importlib.machinery import PathFinder, SOURCE_SUFFIXES


def package_install_paths():
    """Honor pyvenv.cfg even on Python versions where -S resets sys.prefix."""
    import site
    import sys
    import sysconfig

    executable_dir = os.path.dirname(os.path.abspath(sys.executable))
    for prefix in (executable_dir, os.path.dirname(executable_dir)):
        config_path = os.path.join(prefix, "pyvenv.cfg")
        if not os.path.isfile(config_path):
            continue
        with open(config_path, encoding="utf-8") as stream:
            config = dict((key.strip().lower(), value.strip())
                          for line in stream if "=" in line
                          for key, value in [line.split("=", 1)])
        paths = site.getsitepackages([prefix])
        variables = {"base": prefix, "platbase": prefix}
        scheme = sysconfig.get_paths(scheme="venv", vars=variables)
        paths.extend(scheme[key] for key in ("purelib", "platlib"))
        include_system = config.get("include-system-site-packages", "false").lower() == "true"
        if include_system:
            paths.extend(site.getsitepackages([sys.base_prefix, sys.base_exec_prefix]))
        return paths, include_system
    paths = site.getsitepackages()
    config = sysconfig.get_paths()
    paths.extend(config[key] for key in ("purelib", "platlib") if key in config)
    return paths, True


def stdlib_search_paths():
    """Pure-Python stdlib directories: PYIB_STDLIB_PATH or host CPython stdlib."""
    import sysconfig

    setting = os.environ.get("PYIB_STDLIB_PATH")
    if setting:
        raw = [p or os.curdir for p in setting.split(os.pathsep)]
    else:
        stdlib = sysconfig.get_paths().get("stdlib")
        raw = [stdlib] if stdlib else []
    return list(dict.fromkeys(os.path.abspath(path) for path in raw if path))


def _expand_pth_paths(directories):
    # Declarative .pth paths are useful for editable installations. Executable
    # lines deliberately stay disabled, just as they do for the extractor.
    expanded = []
    for directory in directories:
        expanded.append(directory)
        if not os.path.isdir(directory):
            continue
        for filename in sorted(os.listdir(directory)):
            if not filename.endswith(".pth"):
                continue
            with open(os.path.join(directory, filename), encoding="utf-8-sig") as stream:
                for line in stream:
                    line = line.rstrip()
                    if not line or line.startswith(("#", "import ", "import\t")):
                        continue
                    expanded.append(os.path.join(directory, line))
    return expanded


def package_search_paths():
    # Importing site under -S defines its path helpers without running main(),
    # .pth executable lines, sitecustomize, or usercustomize.
    import site
    import sys

    override_paths = []
    for variable in ("PYIB_PACKAGE_PATH", "PYTHONPATH"):
        setting = os.environ.get(variable)
        if setting:
            override_paths.extend(p or os.curdir for p in setting.split(os.pathsep))
    stdlib_paths = stdlib_search_paths()
    site_paths = []
    installed, allow_user = package_install_paths()
    if allow_user and not sys.flags.no_user_site and not os.environ.get("PYTHONNOUSERSITE"):
        user = site.getusersitepackages()
        site_paths.extend([user] if isinstance(user, str) else user)
    site_paths.extend(installed)
    # Precedence after local script dir and exact native builtins:
    #   1. PYIB_PACKAGE_PATH / PYTHONPATH (with declarative .pth)
    #   2. Pure-Python stdlib fallback (PYIB_STDLIB_PATH or host stdlib)
    #   3. Installed site-packages (with declarative .pth)
    expanded = (
        _expand_pth_paths(override_paths)
        + stdlib_paths
        + _expand_pth_paths(site_paths)
    )
    return list(dict.fromkeys(os.path.abspath(path) for path in expanded))


class PackageResolver:
    def __init__(self, root, native_modules, native_members=None):
        self.root = root
        self.native_modules = set(native_modules)
        self.native_members = {
            mod: set(members) for mod, members in (native_members or {}).items()
        }
        self.specs = {}
        self.local_specs = {}
        self.search_paths = None
        self._stdlib_roots = None

    def stdlib_roots(self):
        if self._stdlib_roots is None:
            self._stdlib_roots = [os.path.realpath(path) for path in stdlib_search_paths()]
        return self._stdlib_roots

    def is_stdlib_source(self, file_path):
        if not file_path:
            return False
        real = os.path.realpath(file_path)
        for root in self.stdlib_roots():
            if real == root or real.startswith(root + os.sep):
                return True
        return False

    def _get_search_paths(self):
        if self.search_paths is None:
            self.search_paths = package_search_paths()
        return self.search_paths

    @staticmethod
    def spec(name, paths):
        # Only metadata is needed. A bare component avoids PathFinder's dynamic
        # namespace path consulting sys.modules[parent], which would require
        # importing and executing that parent. Freeze the locations immediately.
        spec = PathFinder.find_spec(name.rsplit(".", 1)[-1], paths)
        if spec is not None and spec.submodule_search_locations is not None:
            spec.submodule_search_locations = list(spec.submodule_search_locations)
        return spec

    def _locate_local_spec(self, name):
        if name not in self.local_specs:
            parent, dot, _ = name.rpartition(".")
            if dot:
                parent_spec = self._locate_local_spec(parent)
                paths = parent_spec.submodule_search_locations if parent_spec else None
                spec = self.spec(name, paths) if paths is not None else None
            else:
                spec = self.spec(name, [self.root])
            if spec is not None and (spec.loader is None or spec.origin is None):
                spec = None
            self.local_specs[name] = spec
        return self.local_specs[name]

    def _locate_spec(self, name):
        if name not in self.specs:
            parent, dot, _ = name.rpartition(".")
            if dot:
                parent_spec = self._locate_spec(parent)
                paths = parent_spec.submodule_search_locations if parent_spec else None
                spec = self.spec(name, paths) if paths is not None else None
            else:
                spec = self.spec(name, [self.root])
                if spec is None or spec.loader is None:
                    # An earlier namespace portion does not hide a later
                    # regular package. Search all portions in one operation.
                    spec = self.spec(name, [self.root, *self._get_search_paths()])
            self.specs[name] = spec
        return self.specs[name]

    def classify(self, name):
        """Classify a module name as 'native', 'source', 'binary', or 'missing'."""
        if name in self.native_modules:
            spec = self._locate_local_spec(name)
            if spec is None:
                return "native"
        else:
            spec = self._locate_spec(name)
        if spec is None:
            return "missing"
        package = spec.submodule_search_locations is not None
        if spec.origin is None and package:
            return "source"
        if spec.origin and any(spec.origin.endswith(suffix) for suffix in SOURCE_SUFFIXES):
            return "source"
        return "binary"

    def find(self, name):
        if name in self.native_modules:
            # Local script directory beats native builtins; external packages
            # and stdlib source never replace an exact native module, while
            # unregistered submodules of a native package still resolve via
            # `_locate_spec` without loading the native parent from source.
            spec = self._locate_local_spec(name)
        else:
            spec = self._locate_spec(name)
        if spec is None:
            return None
        package = spec.submodule_search_locations is not None
        if spec.origin is None and package:
            return None, True  # namespace package: an empty initializer
        if spec.origin and any(spec.origin.endswith(suffix) for suffix in SOURCE_SUFFIXES):
            return spec.origin, package
        raise ValueError(
            "cannot compile module %r from %r: pyib requires Python source or a "
            "native builtin implementation; binary extension modules and "
            "sourceless bytecode are unsupported" % (name, spec.origin)
        )


def erase_type_checking(tree, module=None):
    """Fold typing and module-name guards before traversing imports.

    A scope-insensitive alias is unsafe when a function shadows TYPE_CHECKING.
    Any competing binding anywhere in the module disables this optimization for
    that name. This deliberately sacrifices folding rather than changing which
    branch Python would execute. Runtime typing expressions stay intact.
    """
    flags = {}
    modules = {}
    for node in tree.body:
        if isinstance(node, ast.ImportFrom) and node.module == "typing" and not node.level:
            for alias in node.names:
                if alias.name == "TYPE_CHECKING":
                    flags[alias.asname or alias.name] = node.lineno
        elif isinstance(node, ast.Import):
            for alias in node.names:
                if alias.name == "typing":
                    modules[alias.asname or alias.name] = node.lineno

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
        elif isinstance(node, ast.MatchAs) and node.name:
            invalid.add(node.name)
        elif isinstance(node, ast.MatchStar) and node.name:
            invalid.add(node.name)
        elif isinstance(node, ast.MatchMapping) and node.rest:
            invalid.add(node.rest)
        elif isinstance(node, ast.ImportFrom):
            for alias in node.names:
                if alias.name == "*":
                    invalid.update(flags)
                    invalid.update(modules)
                    invalid.add("__name__")
                elif node.module != "typing" or node.level or alias.name != "TYPE_CHECKING":
                    invalid.add(alias.asname or alias.name)
        elif isinstance(node, ast.Import):
            for alias in node.names:
                if alias.name != "typing":
                    invalid.add(alias.asname or alias.name.split(".")[0])
        elif (isinstance(node, ast.Attribute) and node.attr == "TYPE_CHECKING"
              and isinstance(node.ctx, (ast.Store, ast.Del))
              and isinstance(node.value, ast.Name)):
            invalid.add(node.value.id)

    class Fold(ast.NodeTransformer):
        def guard(self, node):
            if (module is not None and "__name__" not in invalid
                    and isinstance(node, ast.Compare) and len(node.ops) == 1
                    and isinstance(node.ops[0], (ast.Eq, ast.NotEq))):
                left, right = node.left, node.comparators[0]
                if isinstance(left, ast.Constant):
                    left, right = right, left
                if (isinstance(left, ast.Name) and left.id == "__name__"
                        and isinstance(right, ast.Constant) and isinstance(right.value, str)):
                    equal = module == right.value
                    return equal if isinstance(node.ops[0], ast.Eq) else not equal
            if isinstance(node, ast.Name) and node.id in flags and node.id not in invalid:
                if node.lineno > flags[node.id]:
                    return False
            if (isinstance(node, ast.Attribute) and node.attr == "TYPE_CHECKING"
                    and isinstance(node.value, ast.Name) and node.value.id in modules
                    and node.value.id not in invalid and node.lineno > modules[node.value.id]):
                return False
            if isinstance(node, ast.UnaryOp) and isinstance(node.op, ast.Not):
                value = self.guard(node.operand)
                if value is not None:
                    return not value
            return None

        def visit_If(self, node):
            value = self.guard(node.test)
            if value is None:
                return self.generic_visit(node)
            branch = node.body if value else node.orelse
            # A removed branch inside a function/class/try may leave its body
            # empty. Pass preserves a syntactically valid suite in every case.
            replacement = ast.copy_location(ast.Pass(), node)
            result = []
            for statement in branch:
                visited = self.visit(statement)
                result.extend(visited if isinstance(visited, list) else [visited])
            return result or [replacement]

    return Fold().visit(tree)


def _catches_import_error(handler_type, shadowed):
    if handler_type is None:
        return False
    if isinstance(handler_type, ast.Name):
        return (
            handler_type.id in ("ImportError", "ModuleNotFoundError")
            and handler_type.id not in shadowed
        )
    if isinstance(handler_type, ast.Tuple):
        return any(_catches_import_error(elt, shadowed) for elt in handler_type.elts)
    return False


def _uses_name(statements, name):
    if not name:
        return False
    for stmt in statements:
        for node in ast.walk(stmt):
            if isinstance(node, ast.Name) and node.id == name:
                return True
    return False


def _import_fails(stmt, module, is_package, resolver):
    def ancestors_available(fullname):
        parts = fullname.split(".")
        for depth in range(1, len(parts) + 1):
            if resolver.classify(".".join(parts[:depth])) in ("binary", "missing"):
                return False
        return True

    if isinstance(stmt, ast.Import):
        return any(not ancestors_available(alias.name) for alias in stmt.names)
    if isinstance(stmt, ast.ImportFrom):
        if stmt.level == 0:
            base = stmt.module or ""
            if not base or not ancestors_available(base):
                return True
        else:
            parts = [] if module == "__main__" else module.split(".")
            if not is_package:
                parts = parts[:-1]
            drop = stmt.level - 1
            if not parts or drop >= len(parts):
                return True
            prefix = ".".join(parts[:len(parts) - drop])
            base = prefix + "." + stmt.module if stmt.module else prefix
            if not ancestors_available(base):
                return True
        base_is_native = resolver.classify(base) == "native"
        for alias in stmt.names:
            if alias.name == "*":
                continue
            if (
                base_is_native
                and base in resolver.native_members
                and alias.name not in resolver.native_members[base]
            ):
                return True
            if resolver.classify(base + "." + alias.name) == "binary":
                return True
        return False
    return False


def _import_succeeds_statically(stmt, resolver):
    if isinstance(stmt, ast.Import):
        return all(
            resolver.classify(alias.name) == "native"
            and alias.name in resolver.native_members
            for alias in stmt.names
        )
    if isinstance(stmt, ast.ImportFrom) and stmt.level == 0:
        base = stmt.module or ""
        if (
            not base
            or resolver.classify(base) != "native"
            or base not in resolver.native_members
        ):
            return False
        members = resolver.native_members[base]
        return all(alias.name != "*" and alias.name in members for alias in stmt.names)
    return False


def fold_import_errors(tree, module, is_package, resolver):
    """Statically fold `try/except (ImportError, ModuleNotFoundError)` blocks
    whose direct import resolves to an unavailable module or binary extension.

    Runs after `erase_type_checking` and before import traversal so optional C
    accelerators (such as `_bisect` or `_heapq`) take their pure-Python branch
    without aborting module discovery, while unguarded binary-extension imports
    remain hard compile errors.
    """
    shadowed = set()
    for node in ast.walk(tree):
        if isinstance(node, ast.Name) and isinstance(node.ctx, (ast.Store, ast.Del)):
            shadowed.add(node.id)
        elif isinstance(node, ast.arg):
            shadowed.add(node.arg)
        elif isinstance(node, (ast.FunctionDef, ast.AsyncFunctionDef, ast.ClassDef)):
            shadowed.add(node.name)
        elif isinstance(node, ast.ExceptHandler) and node.name:
            shadowed.add(node.name)
        elif isinstance(node, ast.ImportFrom):
            for alias in node.names:
                if alias.name != "*":
                    shadowed.add(alias.asname or alias.name)
        elif isinstance(node, ast.Import):
            for alias in node.names:
                shadowed.add(alias.asname or alias.name.split(".")[0])

    class Fold(ast.NodeTransformer):
        def visit_Try(self, node):
            matching = None
            for handler in node.handlers:
                if _catches_import_error(handler.type, shadowed):
                    matching = handler
                    break
            if matching is None or _uses_name(matching.body, matching.name):
                return self.generic_visit(node)

            failing_index = None
            for index, stmt in enumerate(node.body):
                if _import_fails(stmt, module, is_package, resolver):
                    failing_index = index
                    break
            if failing_index is None:
                if node.body and all(
                    _import_succeeds_statically(stmt, resolver) for stmt in node.body
                ):
                    combined = list(node.body) + list(node.orelse)
                    for stmt in node.finalbody:
                        visited = self.visit(stmt)
                        combined.extend(visited if isinstance(visited, list) else [visited])
                    return combined
                return self.generic_visit(node)

            prefix = node.body[:failing_index]
            if prefix and node.handlers[0] is not matching:
                return self.generic_visit(node)

            replacement = ast.copy_location(ast.Pass(), node)
            folded_prefix = []
            for stmt in prefix:
                visited = self.visit(stmt)
                folded_prefix.extend(visited if isinstance(visited, list) else [visited])
            folded_handler = []
            for stmt in matching.body:
                visited = self.visit(stmt)
                folded_handler.extend(visited if isinstance(visited, list) else [visited])
            combined = folded_prefix + folded_handler
            if node.finalbody:
                folded_finally = []
                for stmt in node.finalbody:
                    visited = self.visit(stmt)
                    folded_finally.extend(visited if isinstance(visited, list) else [visited])
                return ast.copy_location(
                    ast.Try(
                        body=combined or [replacement],
                        handlers=[],
                        orelse=[],
                        finalbody=folded_finally or [replacement],
                    ),
                    node,
                )
            return combined or [replacement]

    return Fold().visit(tree)
