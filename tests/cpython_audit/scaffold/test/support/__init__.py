"""Minimal pyib-owned test.support scaffold (strangler-replaced by Lib/test/support).

Follows CPython's upstream guard semantics:
- `@cpython_only` and `check_impl_detail()` consult `sys.implementation.name`.
- All optional regrtest resources (`network`, `gui`, `audio`, `cpu`,
  `largefile`, `urlfetch`) are disabled.
- Never adds pyib-specific skips for interpreter-spawning tests (`sys.executable`,
  `test.support.script_helper`), which remain recorded as gaps.
"""
import sys
import unittest


class ResourceDenied(unittest.SkipTest):
    pass


verbose = 0
use_resources = []
C_RECURSION_LIMIT = 1000
NHASHBITS = 64


def _id(obj):
    return obj


def is_resource_enabled(resource):
    return resource in use_resources


def requires(resource, msg=None):
    if not is_resource_enabled(resource):
        if msg is None:
            msg = "Use of the '" + str(resource) + "' resource not enabled"
        raise ResourceDenied(msg)


def requires_resource(resource):
    if is_resource_enabled(resource):
        return _id
    msg = "Use of the '" + str(resource) + "' resource not enabled"
    return unittest.skip(msg)


def _parse_guards(guards):
    if len(guards) == 0:
        return ({"cpython": True}, False)
    first_val = None
    has_first = False
    for key in guards:
        val = guards[key]
        if not has_first:
            first_val = val
            has_first = True
        else:
            assert val == first_val
    return (guards, not first_val)


def check_impl_detail(**guards):
    parsed = _parse_guards(guards)
    guard_map = parsed[0]
    default = parsed[1]
    impl_name = sys.implementation.name
    if impl_name in guard_map:
        result = guard_map[impl_name]
    else:
        result = default
    if not result:
        unittest._mark_impl_detail_false()
    return result


def impl_detail(msg=None, **guards):
    if check_impl_detail(**guards):
        return _id
    if msg is None:
        parsed = _parse_guards(guards)
        guard_map = parsed[0]
        default = parsed[1]
        names = ", ".join(list(guard_map.keys()))
        if default:
            msg = "implementation detail not available on " + names
        else:
            msg = "implementation detail specific to " + names
    return unittest._skip_out_of_scope(msg)


def cpython_only(test):
    return impl_detail(cpython=True)(test)


def no_tracing(func):
    return func


def refcount_test(test):
    return no_tracing(cpython_only(test))


def requires_IEEE_754(test):
    return test


def requires_docstrings(test):
    return test


def gc_collect():
    pass


class _AlwaysEq:
    def __eq__(self, other):
        return True

    def __ne__(self, other):
        return False


class _NeverEq:
    def __eq__(self, other):
        return False

    def __ne__(self, other):
        return True


class _Largest:
    def __lt__(self, other):
        return False

    def __le__(self, other):
        return isinstance(other, _Largest)

    def __gt__(self, other):
        return not isinstance(other, _Largest)

    def __ge__(self, other):
        return True


class _Smallest:
    def __lt__(self, other):
        return not isinstance(other, _Smallest)

    def __le__(self, other):
        return True

    def __gt__(self, other):
        return False

    def __ge__(self, other):
        return isinstance(other, _Smallest)


ALWAYS_EQ = _AlwaysEq()
NEVER_EQ = _NeverEq()
LARGEST = _Largest()
SMALLEST = _Smallest()
