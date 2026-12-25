import functools


def orig(x):
    """Original doc."""
    return x + 1


def tag_wrap(fn):
    @functools.wraps(fn)
    def wrapper(x):
        """Wrapper doc."""
        return fn(x) * 2
    return wrapper


wrapped = tag_wrap(orig)
print(wrapped(4))
print(wrapped.__name__)
print(wrapped.__qualname__)
print(wrapped.__module__)
print(repr(wrapped.__doc__))
print(wrapped.__wrapped__ is orig)
print(hasattr(wrapped, "__wrapped__"))
print(getattr(wrapped, "__wrapped__") is orig)
print(getattr(wrapped, "__name__"))
print(repr(getattr(wrapped, "__doc__")))
