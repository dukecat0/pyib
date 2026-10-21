# User-defined exception classes, and `raise ... from`.
class ConfigError(Exception):
    pass


class MissingKey(ConfigError):
    pass


try:
    raise ConfigError("bad config")
except ConfigError as e:
    print("caught", e)

# A subclass is caught by a handler for its base, and for Exception.
try:
    raise MissingKey("no such key")
except ConfigError as e:
    print("base handler", e)

try:
    raise MissingKey("again")
except Exception as e:
    print("exception handler", e)

# A base is not caught by a handler for its subclass.
try:
    try:
        raise ConfigError("outer only")
    except MissingKey:
        print("wrong handler")
except ConfigError as e:
    print("right handler", e)

# Custom classes propagate across calls like builtins.
def load(name):
    if name == "":
        raise MissingKey("empty name")
    return name


try:
    load("")
except MissingKey as e:
    print("propagated", e)

print(load("ok"))

# raise ... from
try:
    try:
        raise ValueError("inner")
    except ValueError as inner:
        raise RuntimeError("outer") from inner
except RuntimeError as e:
    print(e)
    print(e.__cause__)
    print(str(e.__cause__))

# `from None` clears the cause.
try:
    raise ValueError("plain")
except ValueError as e:
    print(e.__cause__)

try:
    try:
        raise ValueError("hidden")
    except ValueError:
        raise KeyError("shown") from None
except KeyError as e:
    print(e)
    print(e.__cause__)
