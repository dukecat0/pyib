# Keyword-only parameters, and calls that unpack into them: the signatures a
# torch-style API is built from (`zeros(*size, dtype=None)`).


def zeros(*size, dtype=None):
    if len(size) == 1 and isinstance(size[0], tuple):
        size = size[0]
    return (size, dtype)


def full(shape, value, *, dtype="float32", device=None):
    return (shape, value, dtype, device)


def required(a, *, b):
    return a + b


def mixed(a, b=2, *rest, c, d=4, **extra):
    return (a, b, rest, c, d, sorted(extra.items()))


def only_star(*items):
    return len(items)


class Tensor:
    def __init__(self, data, *, requires_grad=False):
        self.data = data
        self.requires_grad = requires_grad

    def sum(self, dim=None, *, keepdim=False):
        return (self.data, dim, keepdim)

    def view(self, *shape, copy=False):
        return (shape, copy)

    def to(self, dtype, *, non_blocking=False, scale=1 + 1):
        return (dtype, non_blocking, scale)


def rand(*size, dtype=None):
    return ("rand", size, dtype)


def forward_shape(*shape):
    return rand(*shape)


def forward_dtype(*shape, dtype=None):
    return rand(*shape, dtype=dtype)


def forward_all(*args, **kwargs):
    return mixed(*args, **kwargs)


print(zeros(2, 3))
print(zeros((4, 5), dtype="int64"))
print(zeros())
print(full((2,), 1.5))
print(full((2,), 1.5, device="cpu", dtype="f"))
print(required(1, b=2))
print(mixed(1, c=3))
print(mixed(1, 5, 6, 7, c=8, d=9, z=10, y=11))

t = Tensor([1, 2], requires_grad=True)
print(t.data, t.requires_grad)
print(Tensor([3]).requires_grad)
print(t.sum())
print(t.sum(1, keepdim=True))
print(t.view(2, 3))
print(t.view(2, 3, copy=True))
print(t.to("f"), t.to("d", scale=5))

print(forward_shape(2, 3))
print(forward_dtype(4, dtype="x"))
args = (7, 8)
print(rand(*args))
print(rand(*args, dtype="y"))
print(required(*[5], b=6))
options = {"d": 40, "k": 1}
print(mixed(1, *args, c=3, **options))
print(mixed(*[1], **{"c": 2}))
print(forward_all(1, 2, 3, c=4, e=5))
print(only_star(*args, 9))

# A star call is bound at run time, so a value supplied twice or a
# keyword-only parameter left out is CPython's TypeError there. (The same
# mistakes in a plain call are refused at compile time.)
for attempt in range(3):
    try:
        if attempt == 0:
            required(*[1], **{"a": 2, "b": 3})
        elif attempt == 1:
            required(*[1])
        else:
            required(*[1], **{"b": 3})
        print("bound")
    except TypeError:
        print("TypeError", attempt)

total = 0
for i in range(100):
    shape, dtype = zeros(i, i + 1, dtype="int64")
    total += shape[0] + shape[1] + len(dtype)
print(total)
