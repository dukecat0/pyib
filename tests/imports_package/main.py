# Packages: `__init__.py`, relative imports, and dotted module names.
#
# The import graph here is deliberately awkward: `shapes` re-exports a name from
# `shapes.base`, `shapes.plane` reaches back up to it with `..`, and the script
# names the same submodule three different ways. Module bodies run in the order
# Python runs them, which the prints pin.

from shapes import VERSION, area_of
import shapes.plane.square
from shapes.plane import describe
from shapes import plane

print("main body")

# Re-exported through the package: `shapes:area_of` is only an alias for
# `shapes.base:area_of`, so resolving it takes two hops.
print(area_of(3))
print(VERSION)

# `import shapes.plane.square` binds only `shapes`; the rest is attribute
# access, one module marker per step.
print(shapes.plane.square.side_length(16))

# Defined in a subpackage's `__init__`, and calls a name it imported with `..`.
print(describe(2))

# `from pkg import submodule` binds a module, not a member.
print(plane.square.side_length(25))
print(plane.side_length(81))
