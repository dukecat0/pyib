# The caller only touches what pyib can build, so the program compiles and is
# correct -- even though the module it imports contains a generator, a `with`
# block, and an import of a module pyib has no answer for.
#
# The parts that could not be lowered are still present as bodies that write a
# line to stderr and exit(1). Calling `counted`, `describe`, or `parse` would
# hit one; nothing here does.

from helper import double

print(double(21))
print(double(double(3)))
print("used only what pyib can build")
