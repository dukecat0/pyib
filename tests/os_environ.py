import os
import os.path
from os import getenv

# `os.environ` is a real dict built from the process environment, so ordinary
# dict operations work on it. Only variables guaranteed to be set are read, and
# results are compared rather than printed where the value differs per machine.
print("HOME" in os.environ)
print("PYIB_DEFINITELY_NOT_SET_1234" in os.environ)
print(len(os.environ) > 0)
print(os.environ["HOME"] == os.environ.get("HOME"))
print(len(os.environ["HOME"]) > 0)

# .get() returns the default (None when omitted) for a missing key.
print(os.environ.get("PYIB_DEFINITELY_NOT_SET_1234"))
print(os.environ.get("PYIB_DEFINITELY_NOT_SET_1234") is None)
print(os.environ.get("PYIB_DEFINITELY_NOT_SET_1234", "fallback"))
print(os.environ.get("PYIB_DEFINITELY_NOT_SET_1234", 7))
print(os.environ.get("HOME", "unused") == os.environ["HOME"])

# os.getenv agrees with the dict, and takes the same default.
print(getenv("HOME") == os.environ["HOME"])
print(os.getenv("HOME") == os.environ["HOME"])
print(os.getenv("PYIB_DEFINITELY_NOT_SET_1234"))
print(os.getenv("PYIB_DEFINITELY_NOT_SET_1234") is None)
print(os.getenv("PYIB_DEFINITELY_NOT_SET_1234", "other"))
print(os.getenv("PYIB_DEFINITELY_NOT_SET_1234", "other") == "other")

# Values behave like ordinary strings.
home = os.environ["HOME"]
print(home == os.getenv("HOME"))
print(home.startswith("/") or home.startswith("\\"))
print(len(home) == len(os.getenv("HOME")))

# expanduser uses HOME for `~` and `~/...`, and leaves everything else alone.
print(os.path.expanduser("~") == home)
print(os.path.expanduser("~/child") == home + "/child")
print(os.path.expanduser("~/a/b") == home + "/a/b")
print(os.path.expanduser("plain"))
print(os.path.expanduser(""))
print(os.path.expanduser("/absolute/path"))
print(os.path.expanduser("a~b"))
print(os.path.expanduser("./~"))

# Composed with the other path builtins.
print(os.path.normpath(os.path.expanduser("~/a/../b")) == home + "/b")
print(os.path.basename(os.path.expanduser("~/leaf")))
print(os.path.join(os.path.expanduser("~"), "sub") == home + "/sub")


# Inside functions and methods.
def config_root(name):
    return os.path.join(os.environ.get("XDG_CONFIG_HOME", os.path.expanduser("~/.config")), name)


print(config_root("app").endswith("/app"))


class Paths:
    def __init__(self, app):
        self.app = app

    def data(self):
        return os.path.join(os.path.expanduser("~"), ".local", "share", self.app)


print(Paths("demo").data() == home + "/.local/share/demo")
print(os.path.basename(Paths("demo").data()))

# Membership and lookup cover what a program normally needs from the
# environment; iterating a dict is not supported yet and is rejected rather
# than silently looping zero times.
print("HOME" in os.environ and len(os.environ["HOME"]) > 0)

# Assigning to os.environ is visible to getenv and expanduser as well, since
# all three read the same mapping. CPython gets this via setenv.
os.environ["PYIB_TEST_VAR"] = "assigned"
print(os.environ["PYIB_TEST_VAR"])
print(os.getenv("PYIB_TEST_VAR"))
print(os.environ.get("PYIB_TEST_VAR"))
print("PYIB_TEST_VAR" in os.environ)

os.environ["HOME"] = "/tmp/pyib-fake-home"
print(os.path.expanduser("~"))
print(os.path.expanduser("~/child"))
print(os.getenv("HOME"))
print(os.environ["HOME"])
