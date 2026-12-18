"""Preserve property accessor bodies as distinct native function units."""
import ast


def lower_property_accessors(tree):
    class Lower(ast.NodeTransformer):
        def visit_ClassDef(self, node):
            properties = set()
            for statement in node.body:
                if isinstance(statement, (ast.FunctionDef, ast.AsyncFunctionDef)):
                    decorators = statement.decorator_list
                    if any(isinstance(d, ast.Name) and d.id == "property" for d in decorators):
                        properties.add(statement.name)
                    if len(decorators) == 1:
                        decorator = decorators[0]
                        if (isinstance(decorator, ast.Attribute)
                                and decorator.attr in {"setter", "deleter"}
                                and isinstance(decorator.value, ast.Name)
                                and decorator.value.id == statement.name
                                and statement.name in properties):
                            # '$' cannot appear in a Python source identifier.
                            # The native lowerer uses this internal method name
                            # for an explicit, analyzable call on STORE_ATTR.
                            operation = "set" if decorator.attr == "setter" else "del"
                            statement.name = "$pyib$" + operation + "$" + statement.name
                            statement.decorator_list = []
                    if not statement.name.startswith("$pyib$") and not any(
                        isinstance(d, ast.Name) and d.id == "property" for d in decorators
                    ):
                        properties.discard(statement.name)
                elif isinstance(statement, (ast.Assign, ast.AnnAssign, ast.AugAssign)):
                    targets = statement.targets if isinstance(statement, ast.Assign) else [statement.target]
                    for target in targets:
                        if isinstance(target, ast.Name):
                            properties.discard(target.id)
            return self.generic_visit(node)

    return Lower().visit(tree)
