#!/usr/bin/env python3
"""Source-only semantic regressions against CPython, without bytecode fallback."""
import os
from pathlib import Path
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[1]

CASES = {
    "comprehension_scopes": '''
x = "global"
print([x * x for x in range(5) if x % 2 == 0], x)
print([(x, y) for x in range(3) for y in range(x + 1) if y != 1], x)
print([[x * y for x in range(3)] for y in range(3)], x)
print([x for x in [x]])
print({x: x + 1 for x in range(3)}, x)
print(sorted({x % 3 for x in range(8)}), x)
print([a + b for a, b in [(1, 2), (3, 4)]])
def build(values):
    x = "local"
    result = [x for x in values if x > 0]
    print(result, x)
    print([[x for x in range(y)] for y in range(3)], x)
    return {x: x * 2 for x in values}
print(build([-1, 0, 1, 2]))
class Box:
    def __init__(self, values):
        self.values = values
    def scaled(self, factor):
        return [x * factor for x in self.values]
print(Box([1, 2, 3]).scaled(4))
def make_strings():
    return {f"item{x}" for x in range(4)}
print(sorted(make_strings()))
def nested_dict():
    print({x: [y for y in range(x)] for x in range(4)})
nested_dict()
''',
    "comprehension_errors_and_order": '''
x = "outer"
try:
    print(sum([int(x) for x in ["1", "bad", "2"]]))
except ValueError:
    print("caught", x)
events = []
def mark(value):
    events.append(value)
    return value
print([mark(x) for x in range(5) if mark(x + 10) % 2 == 0 if mark(x + 20) > 20])
print(events)
events = []
print({mark(x): mark(x + 10) for x in range(3)})
print(events)
''',
    "fstrings": '''
x = "hello"
n = 17
v = 2.675
print(f"{x=}", f"{ n = }", f"{x=:>12}")
print(f"[{x!r:>10}] [{n!s:>5}] {n:04x} {v:.2f}")
print("prefix " f"{x}" " suffix")
print(f"{{{{escaped}}}} {n + 1} {x!s}")
print(f"", f"literal", f"{[1, 2]!r}")
print([f"{i:02d}:{i*i}" for i in range(4)])
for value in [-17, 0, 17]:
    print(f"{value:+06d}", f"{value:06x}", f"{value:>06d}", f"{value:0>6d}", f"{value:*<06d}")
print(f"{x:08}", f"{v:08.2f}", f"{-v:08.2f}")
''',
    "generators_and_globals": '''
counter = 0
def tick():
    global counter
    counter += 1
    return counter
def sequence(n):
    for i in range(n):
        sent = yield [tick(), i]
        if sent is not None:
            print("sent", sent)
    return "done"
print(counter)
g = sequence(2)
print(next(g), counter)
print(g.send("resume"), counter)
try:
    next(g)
except StopIteration as error:
    print("returned", error.args, counter)
try:
    next(g)
except StopIteration as error:
    print("exhausted", error.args)
def empty():
    if False:
        yield 1
print(list(empty()))
def no_value():
    yield
print(list(no_value()))
def nested_global():
    if True:
        global counter
    counter = "changed"
nested_global()
print(counter)
''',
    "lazy_generators_and_delegation": '''
events = []
def source():
    events.append("source")
    return [1, 2, 3]
def transform(x):
    events.append(x)
    return x * 10
g = (transform(x) for x in source() if x % 2)
print(events)
print(next(g), events)
print(list(g), events)
print(list((x, y) for x in range(3) for y in range(x) if y != 1))
print(sum(sum(b * b for b in row) for row in [[1, 2], [3]]))
def build(values):
    return (x * 2 for x in values)
print(list(build([2, 3])))
offset = 10
g = (x + offset for x in range(3))
offset = 20
print(list(g))
def child():
    sent = yield 1
    yield sent
    return "finished"
def parent():
    result = yield from child()
    yield result
    yield from "éZ"
g = parent()
print(next(g), g.send(7), next(g), list(g))
''',
    "variadics_defaults_and_unpacking": '''
events = []
def mark(x):
    events.append(x)
    return x
def collect(first=mark(10), *rest, **kw):
    return first, rest, kw
print(events, collect(), collect(1, 2, 3, key=4), collect(first=5, key=6))
def remember(values=[]):
    values.append(1)
    return values
print(remember(), remember())
base = [11]
def capture(value=base):
    return value
base = [99]
print(capture())
def count(*values):
    return len(values)
def relay(*values):
    return count(*values)
print(relay(), relay(1, 2, 3))
print([0, *range(3), 4], (0, *[1, 2]), sorted({0, *range(3), 2}))
a, *middle, z = range(5)
print(a, middle, z)
tail = "outer"
print([sum(tail) for a, *tail in [(1, 2, 3), (4, 5)]], tail)
print([(a, tail) for a, *tail in [(1, 2), (3, 4, 5)]])
class Box:
    def __init__(self, x=2, **options):
        self.x = x
    @property
    def doubled(self):
        return self.x * 2
    @staticmethod
    def add(a, b):
        return a + b
    @classmethod
    def make(cls, x):
        return cls(x)
class Child(Box):
    def __init__(self, x):
        super().__init__(x + 1)
print(Child.make(3).doubled, Box.add(2, 3), Box().add(3, 4))
''',
    "complex_rendering": '''
print(1j, 2 + 3j, -4j, abs(3 + 4j), (-9223372036854775808) >> 63)
def negate(z):
    return -z
print(negate(2j), negate(complex(-0.0, -0.0)))
print(complex(0.0, -0.0), complex(-0.0, 0.0), complex(1.0, -0.0))
for value in [float("nan"), -float("nan"), float("inf"), -float("inf")]:
    print(complex(1, value), complex(value, 1), complex(0, value))
''',
    "file_context_cleanup": '''
from pathlib import Path
p = Path("WITH_ROOT") / "one.txt"
q = Path("WITH_ROOT") / "two.txt"
with p.open("w") as stream:
    stream.write("normal")
print(p.open().read())
try:
    with p.open("w") as stream:
        stream.write("exception")
        raise ValueError("boom")
except ValueError as error:
    print(error, p.open().read())
try:
    with p.open("w") as first, q.open("w") as second:
        first.write("first")
        second.write("second")
        raise TypeError("both")
except TypeError:
    print(p.open().read(), q.open().read())
try:
    with p.open("w") as first, (Path("WITH_ROOT") / str(1 // 0)).open("w") as second:
        print("unreachable")
except ZeroDivisionError:
    print("second enter failed", p.open().read())
def read(path):
    with path.open() as stream:
        content = stream.read()
    return content
print(read(q))
with p.open("w") as stream:
    for i in range(4):
        if i == 1:
            continue
        if i == 3:
            break
        stream.write(str(i))
print(read(p))
''',
    "handler_loop_exits": '''
for i in range(5):
    try:
        raise ValueError(i)
    except ValueError:
        if i < 2:
            continue
        break
print(i)
try:
    raise ValueError("outer")
except ValueError:
    for i in range(3):
        try:
            raise TypeError("inner")
        except TypeError:
            if i < 2:
                continue
            break
    try:
        raise
    except ValueError as error:
        print("restored", error)
''',
}

CASES.update({
    "finally_exits": '''
def work(mode):
    try:
        for i in range(4):
            try:
                if i == 0:
                    continue
                if mode == "return":
                    return ["result", i]
                if mode == "raise":
                    raise ValueError("body")
                break
            finally:
                print("inner", i)
        else:
            print("loop else")
    except ValueError as error:
        print("handled", error)
        return ["caught"]
    else:
        print("try else")
    finally:
        print("outer", mode)
    return ["normal"]
for mode in ["return", "raise", "break"]:
    print(work(mode))
def nested():
    try:
        try:
            return 1
        finally:
            print("before replacement")
            raise KeyError("replacement")
    except KeyError:
        return 2
print(nested())
def cleanup_error():
    try:
        return "original"
    finally:
        print("cleanup once")
        raise TypeError("cleanup")
try:
    cleanup_error()
except TypeError as error:
    print(error)
''',
    "finally_overrides_and_chaining": '''
def override(throws):
    try:
        if throws:
            raise ValueError("suppressed")
        return "original"
    finally:
        return "replacement"
print(override(False), override(True))
def break_override():
    for i in range(2):
        try:
            return "wrong"
        finally:
            break
    return "break wins"
print(break_override())
def continue_override():
    for i in range(3):
        try:
            return "wrong"
        finally:
            continue
    return "continue wins"
print(continue_override())
def reraise_after_return():
    try:
        raise ValueError("outer")
    except ValueError:
        try:
            try:
                raise TypeError("inner")
            except TypeError:
                return [1, 2]
        finally:
            raise
try:
    reraise_after_return()
except ValueError as error:
    print("restored", error)
try:
    try:
        raise ValueError("cause")
    except ValueError as error:
        raise RuntimeError("outer") from error
except RuntimeError as error:
    print(error, error.__cause__)
try:
    raise KeyError("hidden") from None
except KeyError as error:
    print(error, error.__cause__)
try:
    raise
except RuntimeError:
    print("no stale exception")
''',
    "with_control_exits": '''
from pathlib import Path
p = Path("WITH_ROOT") / "exits.txt"
def save(path):
    with path.open("w") as stream:
        stream.write("start")
        try:
            return ["saved"]
        finally:
            stream.write("-finally")
print(save(p), p.open().read())
for i in range(3):
    with p.open("w") as stream:
        stream.write(str(i))
        if i < 2:
            continue
        break
print(p.open().read())
def close_before_finally(path):
    try:
        with path.open("w") as stream:
            stream.write("closed")
            return "return"
    finally:
        print(path.open().read())
print(close_before_finally(p))
''',
    "enum_lambda_and_constant_tuples": '''
from enum import Enum, IntEnum, StrEnum, Flag, auto
class Numbers(IntEnum):
    LOW = auto()
    HIGH = auto()
class Text(StrEnum):
    A = auto()
class Bits(Flag):
    A = auto()
    B = auto()
print(Numbers.LOW < 5, Numbers.HIGH > Numbers.LOW, Text.A == "a")
print(Bits.A | Bits.B, list(Bits.A | Bits.B))
class Vector:
    def __init__(self, n):
        self.n = n
    def __mul__(self, k):
        return Vector(self.n * k)
    __rmul__ = __mul__
print((3 * Vector(4)).n)
print([m.name for m in sorted(Numbers, key=lambda m: -m.value)])
print((lambda: 7)(), (lambda x: x + 2)(3))
def make(values):
    return sorted(values, key=lambda x: -x)
print(make([1, 3, 2]))
defaulted = lambda value=7: value
print(defaulted(), defaulted(8))
print((1, 2) * 3, 2 * ("a", None), (1,) * -2, () * 1000000000)
''',
})

CASES.update({
    "nested_closure_cells": """
def make(start):
    def middle():
        def add(step):
            nonlocal start
            start += step
            return start
        return add
    return middle()
a = make(10)
b = make(100)
print(a(1), a(2), b(3), a(4))
def forward_assignment():
    def get():
        return value
    value = [3]
    result = get()
    value = [4]
    return result, get()
print(forward_assignment())
def lambdas():
    n = 5
    first = lambda x: n + x
    second = lambda: first(2)
    n = 10
    return second
print(lambdas()())
def closures_in_comprehensions(n):
    functions = [lambda: n for x in range(2)]
    generators = [(x + n for x in range(2)) for y in range(2)]
    n = 20
    return [fn() for fn in functions], [list(g) for g in generators]
print(closures_in_comprehensions(5))
def arguments(*values, **options):
    def read():
        return values, options
    return read
print(arguments(1, 2, key=3)())
def recursion():
    def fact(n):
        if n < 2:
            return 1
        return n * fact(n - 1)
    return fact(6)
print(recursion())
def siblings():
    def first(n):
        return second(n) + 1
    def second(n):
        return n * 2
    return first(3)
print(siblings())
def redefined():
    def local():
        return 1
    first = local
    def local():
        return 2
    return first(), local()
print(redefined())
def late_binding():
    functions = []
    for n in range(4):
        functions.append(lambda: n)
    return functions
functions = late_binding()
print([fn() for fn in functions])
x = 50
def outer():
    x = 7
    def middle():
        global x
        def inner():
            return x
        return inner
    return middle()
print(outer()())
""",
    "decorator_order_and_assignment_expressions": """
events = []
def decorator(n):
    events.append(n)
    def apply(fn):
        events.append(n + 10)
        def wrapped(x):
            return fn(x) + n
        return wrapped
    return apply
@decorator(1)
@decorator(2)
def changed(x):
    return x * 3
print(events, changed(4))
def make():
    @decorator(3)
    def local(x):
        return x * 2
    return local
print(make()(4), events)
i = 0
while (value := i + 1) < 4:
    print(value)
    i += 1
print(value)
def named():
    def read():
        return n
    if (n := 6):
        print(read())
    return (n := n + 1), n
print(named())
""",
})

CASES.update({
    "generator_closure_cells": """
def make(n):
    g = (x + n for x in range(4))
    n = 10
    def update(value):
        nonlocal n
        n = value
    return g, update
g, update = make(2)
print(next(g))
update(20)
print(next(g), list(g))
def nested(n):
    def build():
        return (x + n for x in range(3))
    return build()
print(list(nested(4)))
def nested_generators(n):
    return ((x + y + n for y in range(2)) for x in range(3))
outer = nested_generators(10)
inner = next(outer)
print(next(inner))
next(outer)
print(list(inner))
print([list(row) for row in outer])
def target_closures():
    return (lambda: x for x in range(3))
g = target_closures()
first = next(g)
print(first())
second = next(g)
print(first(), second())
list(g)
print(first(), second())
def holds_values():
    values = [3]
    g = (values for x in range(2))
    values = [4]
    return g
g = holds_values()
for i in range(100):
    scratch = [i]
print(list(g))
def explicit_generator():
    value = 1
    def read():
        return value
    yield read
    value = 2
    yield read
g = explicit_generator()
read = next(g)
print(read())
print(next(g)(), read())
""",
    "source_slice_assignment": """
values = [1, 2, 3]
values[1:2] = values
print(values)
values[:2] = (8, 9, 10)
values[-2:] = []
print(values)
values[99:] = [4]
values[-99:-98] = [5]
print(values)
events = []
def mark(value):
    events.append(value)
    return value
values[mark(1):mark(2)] = [mark(20)]
print(events, values)
""",
})

CASES.update({
    "closure_captured_result": """
def result_from_capture():
    value = [3]
    def read():
        return value
    first = read()
    value = [4]
    return first, read()
print(result_from_capture())
""",
})

CASES.update({
    "keyword_only_parameters": """
def zeros(*size, dtype=None, fill=0):
    return (size, dtype, fill)
def required(a, *, b):
    return a + b
args = (2, 3)
options = {"fill": 1}
print(zeros(2, 3), zeros(*args, dtype="f", **options), required(1, b=2))
try:
    required(*[1])
except TypeError:
    print("missing b")
""",
})

REJECTIONS = {
    "generator_named": ('print(list((x := n) for n in range(3)))\n', "assignment expressions inside comprehensions"),
    "generator_function_capture": ('def f(n):\n    def g():\n        yield n\n    return g\n', "generator functions with captured variables"),
    "stepped_slice_store": ('xs = [1, 2, 3]\nxs[::2] = [4, 5]\n', "stepped slice assignment"),
    "nested_dynamic_defaults": ('def f(n):\n    def g(value=n):\n        return value\n    return g\n', "scalar constant defaults"),
    "comprehension_closure": ('print([lambda: x for x in range(3)])\n', "closures over comprehension targets"),
    "comprehension_named": ('print([(x := n) for n in range(3)])\n', "assignment expressions inside comprehensions"),
    "lambda_default_capture": ('def f(n):\n    return lambda value=n: value\n', "scalar constant defaults"),
    "computed_format": ('width = 3\nprint(f"{1:{width}}")\n', "computed f-string format spec"),
    "ascii_conversion": ('print(f"{1!a}")\n', "!a conversion"),
    "grouped_zero_padding": ('print(f"{1:08,}")\n', "zero padding"),
    "nested_keyword_only_default": (
        'def outer():\n    def f(*, flag=True):\n        return flag\n    return f()\nprint(outer())\n',
        "keyword-only defaults on nested source functions"),
    "with_yield": ('def f(p):\n    with open(p) as stream:\n        yield stream.read()\n', "yield inside with"),
}


def run(command, env):
    result = subprocess.run(command, cwd=ROOT, env=env, capture_output=True,
                            text=True, timeout=120)
    if result.returncode:
        raise AssertionError(f"{command}: exit {result.returncode}\n{result.stdout}\n{result.stderr}")
    return result.stdout


def main():
    compiler = os.environ.get("PYIB_COMPILER", str(ROOT / "target/release/pyib"))
    env = dict(os.environ, PYIB_FRONTEND="source-only", PYIB_STRICT="1",
               PYIB_PYTHON="/nonexistent/source-only-must-not-use-python")
    with tempfile.TemporaryDirectory(prefix="pyib-source-") as directory:
        for name, text in CASES.items():
            source = Path(directory) / (name + ".py")
            binary = Path(directory) / name
            source.write_text(text.replace("WITH_ROOT", directory))
            expected = run([sys.executable, str(source)], env)
            # Exercise the shared runtime fixes through bytecode as well. Its
            # nested-comprehension cleanup shapes exceed its current subset.
            frontends = ["source-only"]
            if name in {"fstrings", "generators_and_globals", "complex_rendering", "closure_captured_result"}:
                frontends.append("bytecode")
            for frontend in frontends:
                current = dict(env, PYIB_FRONTEND=frontend)
                if frontend == "bytecode":
                    current["PYIB_PYTHON"] = sys.executable
                run([compiler, str(source), str(binary)], current)
                actual = run([str(binary)], current)
                assert actual == expected, f"{name}: {frontend} AOT\nexpected {expected!r}\nactual {actual!r}"
                # A PYIB_SANITIZE=1 build has no JIT (its runtime is not bitcode).
                if os.environ.get("PYIB_SANITIZE") != "1":
                    actual = run([compiler, "--jit", str(source)], current)
                    assert actual == expected, f"{name}: {frontend} JIT\nexpected {expected!r}\nactual {actual!r}"
            print(name + ": CPython, " + "/".join(frontends) + " AOT and JIT matched")
        for name, (text, reason) in REJECTIONS.items():
            source = Path(directory) / (name + ".py")
            source.write_text(text)
            result = subprocess.run([compiler, str(source), str(binary)], cwd=ROOT,
                                    env=env, capture_output=True, text=True, timeout=120)
            assert result.returncode != 0 and reason in result.stderr, (name, result.stderr)
        print("Unsupported source forms received named refusals")


if __name__ == "__main__":
    main()
