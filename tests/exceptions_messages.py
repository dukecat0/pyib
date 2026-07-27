# Exceptions carry a message and an args tuple, not just a type.

try:
    raise ValueError("boom")
except ValueError as e:
    print(e)
    print(str(e))
    print(e.args)
    print(len(e.args))
    print(e.args[0])

# No argument: the message is empty and args is an empty tuple.
try:
    raise RuntimeError()
except Exception as e:
    print(e)
    print(e.args)
    print(len(e.args))

# `raise Cls` (no call at all) is the same thing.
try:
    raise RuntimeError
except RuntimeError as e:
    print(e)
    print(e.args)

# Several arguments render as the args tuple.
try:
    raise ValueError(1, 2)
except ValueError as e:
    print(e)
    print(e.args)
    print(e.args[1])

# A non-string argument renders with str().
try:
    raise ValueError(42)
except ValueError as e:
    print(e)
    print(e.args)

try:
    raise ValueError(None)
except ValueError as e:
    print(e)

# KeyError renders its key with repr(), which is what adds the quotes.
try:
    raise KeyError("missing")
except KeyError as e:
    print(e)
    print(e.args)

try:
    raise KeyError(7)
except KeyError as e:
    print(e)

# The message survives being caught by a base-class handler and re-raised.
def failing():
    raise ValueError("from a function")


try:
    failing()
except Exception as e:
    print(e)

def relay():
    try:
        failing()
    except ValueError:
        raise


try:
    relay()
except ValueError as e:
    print(e)

# Built-in raises carry CPython's wording.
try:
    x = 10 // 0
except ZeroDivisionError as e:
    print(e)

try:
    x = 10 % 0
except ZeroDivisionError as e:
    print(e)

# assert with a message builds an AssertionError the same way.
try:
    assert 1 == 2, "not equal"
except AssertionError as e:
    print(e)

try:
    assert 1 == 2
except AssertionError as e:
    print(e)
    print(e.args)

# str()/f-strings/repr agree with CPython.
try:
    raise ValueError("shown")
except ValueError as e:
    print(f"caught: {e}")
    print("as str: " + str(e))
    print([e])
    print((e,))

# A message built at runtime.
name = "config"
try:
    raise ValueError("bad " + name)
except ValueError as e:
    print(e)

# An exception stored in a container keeps its message. (`.args` needs a
# receiver whose tag is known, which a container element's is not.)
try:
    raise ValueError("stored")
except ValueError as e:
    box = [e]
    print(str(box[0]))
    print(box)
