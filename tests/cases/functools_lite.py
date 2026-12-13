"""functools.reduce (with and without an initial value, a builtin or a
lambda), and the lru_cache/cache/wraps decorators."""
import functools
from functools import reduce, lru_cache

calls = []


def traced(fn):
    @functools.wraps(fn)
    def wrapper(*args, **kwargs):
        calls.append(len(args))
        return fn(*args, **kwargs)
    return wrapper


@traced
def add(a, b=1):
    return a + b


print(add(2), add(2, b=5), calls)


@functools.lru_cache(maxsize=None)
def fib(n):
    return n if n < 2 else fib(n - 1) + fib(n - 2)


@lru_cache
def square(x):
    return x * x


@functools.cache
def tri(n):
    return 0 if n == 0 else n + tri(n - 1)


print(fib(25), square(9), tri(10))
words = ["ab", "cde", "f"]
print(reduce(lambda acc, w: acc + len(w), words, 0), functools.reduce(max, [3, 9, 2]),
      reduce(lambda a, b: a * b, range(1, 6)))
try:
    reduce(max, [])
except TypeError as e:
    print("TypeError", e)
