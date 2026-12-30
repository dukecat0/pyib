try:
    from _json import _pyib_no_such_scanner as c_make_scanner
except ImportError:
    c_make_scanner = None

try:
    from posix import getcwd as c_getcwd
except ImportError:
    c_getcwd = None

try:
    from posix import _pyib_no_such_normpath as normpath
except ImportError:
    def normpath(path):
        return "py:" + path

try:
    from _csv import QUOTE_MINIMAL as qmin
except ImportError:
    qmin = -1

try:
    from _csv import missing_symbol as c_missing
except ImportError:
    def c_missing(x):
        return x * 2

assert c_make_scanner is None
assert len(c_getcwd()) > 0
assert normpath("a/b") == "py:a/b"
assert qmin == 0
assert c_missing(21) == 42
print("optional_native_imports ok")
