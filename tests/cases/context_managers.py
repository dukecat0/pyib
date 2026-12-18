"""`with` over a class's instances: `__enter__`'s result is what `as` binds,
`__exit__` runs on every way out -- normally, through `return`, and with an
exception, which it may swallow by answering true."""

from pathlib import Path


class Mode:
    def __init__(self):
        self.enabled = True


GRAD = Mode()


class NoGrad:
    def __init__(self, label):
        self.label = label
        self.prev = True

    def __enter__(self):
        print("enter", self.label)
        self.prev = GRAD.enabled
        GRAD.enabled = False
        return self

    def __exit__(self, kind, value, tb):
        GRAD.enabled = self.prev
        print("exit", self.label, kind is None, value is None)
        return False


class Swallow:
    def __init__(self, kinds):
        self.kinds = kinds

    def __enter__(self):
        return 42

    def __exit__(self, kind, value, tb):
        if kind is None:
            print("clean exit")
            return False
        print("exit with", str(value))
        return kind is ValueError


with NoGrad("a") as g:
    print("inside", g.label, GRAD.enabled)
print("after", GRAD.enabled)

with NoGrad("outer"):
    with NoGrad("inner"):
        print("nested", GRAD.enabled)
print("after nested", GRAD.enabled)

with Swallow("v") as n:
    print("n =", n)
    raise ValueError("boom")
print("swallowed")

with Swallow("none"):
    print("no exception")


def not_swallowed():
    with Swallow("k"):
        raise KeyError("k")


try:
    not_swallowed()
except KeyError as e:
    print("propagated", e)


def failing():
    with NoGrad("f"):
        raise KeyError("inner")


try:
    failing()
except KeyError as e:
    print("propagated", e, GRAD.enabled)


def early(flag):
    with NoGrad("ret"):
        if flag:
            return "early"
    return "late"


print(early(True), early(False))

for i in range(3):
    with NoGrad("loop" + str(i)):
        if i == 1:
            continue
        print("body", i)

root = Path("/tmp/pyib_context_managers")
root.mkdir(exist_ok=True)
path = root / "out.txt"
with path.open("w") as handle:
    handle.write("written\n")
with path.open() as handle:
    print(handle.read().strip())
