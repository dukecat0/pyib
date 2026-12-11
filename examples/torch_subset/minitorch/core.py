"""Tensor, dtypes, creation functions and the grad-mode switch.

A Tensor wraps one NumPy array in `.data`; every operation unwraps its
operands, calls NumPy and wraps the result. There is no autograd: the
subset covers inference (`model.eval()`, `torch.no_grad()`), which is what
loading a trained model and running it needs."""

import math

import numpy as np


class dtype:
    def __init__(self, name, numpy_name, is_floating_point):
        self.name = name
        self.numpy_name = numpy_name
        self.is_floating_point = is_floating_point

    def __repr__(self):
        return "torch." + self.name


float32 = dtype("float32", "float32", True)
float64 = dtype("float64", "float64", True)
int64 = dtype("int64", "int64", False)
bool_ = dtype("bool", "bool", False)

DTYPES = [float32, float64, int64, bool_]


def dtype_of(array):
    name = str(array.dtype)
    for candidate in DTYPES:
        if candidate.numpy_name == name:
            return candidate
    raise TypeError("unsupported NumPy dtype " + name)


class GradMode:
    def __init__(self):
        self.enabled = True


GRAD_MODE = GradMode()


class no_grad:
    """`with torch.no_grad():` -- recorded, and nothing else changes, since
    nothing here records a graph."""

    def __init__(self):
        self.previous = True

    def __enter__(self):
        self.previous = GRAD_MODE.enabled
        GRAD_MODE.enabled = False
        return self

    def __exit__(self, kind, value, trace):
        GRAD_MODE.enabled = self.previous
        return False


def is_grad_enabled():
    return GRAD_MODE.enabled


def expand_dims(array, dim):
    rank = array.ndim + 1
    axis = dim % rank
    shape = []
    for index in range(array.ndim):
        if index == axis:
            shape.append(1)
        shape.append(array.shape[index])
    if axis == array.ndim:
        shape.append(1)
    return array.reshape(tuple(shape))


def unwrap(value):
    if isinstance(value, Tensor):
        return value.data
    return value


def normalize_shape(shape):
    if len(shape) == 1 and isinstance(shape[0], tuple):
        return shape[0]
    if len(shape) == 1 and isinstance(shape[0], list):
        return tuple(shape[0])
    return shape


class Tensor:
    def __init__(self, data, requires_grad=False):
        self.data = data
        self.requires_grad = requires_grad

    # -- metadata -----------------------------------------------------------

    @property
    def shape(self):
        return self.data.shape

    @property
    def dtype(self):
        return dtype_of(self.data)

    @property
    def ndim(self):
        return self.data.ndim

    @property
    def T(self):
        return Tensor(self.data.T)

    def dim(self):
        return self.data.ndim

    def size(self, dim=None):
        if dim is None:
            return self.data.shape
        return self.data.shape[dim]

    def numel(self):
        return self.data.size

    def is_floating_point(self):
        return self.dtype.is_floating_point

    def __len__(self):
        return self.data.shape[0]

    def __repr__(self):
        text = str(self.data).replace("\n", "\n" + " " * 7)
        if self.data.dtype == np.float32 or self.data.dtype == np.int64:
            return "tensor(" + text + ")"
        return "tensor(" + text + ", dtype=" + repr(self.dtype) + ")"

    # -- conversion ---------------------------------------------------------

    def item(self):
        if self.data.dtype == np.int64:
            return int(self.data.reshape(-1)[0])
        if self.data.dtype == np.bool_:
            return bool(self.data.reshape(-1)[0])
        return float(self.data.reshape(-1)[0])

    def tolist(self):
        return self.data.tolist()

    def numpy(self):
        return self.data

    def to(self, target):
        return Tensor(self.data.astype(target.numpy_name))

    def float(self):
        return self.to(float32)

    def double(self):
        return self.to(float64)

    def long(self):
        return self.to(int64)

    def clone(self):
        return Tensor(self.data.copy())

    def detach(self):
        return Tensor(self.data)

    def contiguous(self):
        return self

    def copy_(self, source):
        self.data = unwrap(source).astype(self.data.dtype).reshape(self.data.shape)
        return self

    def fill_(self, value):
        self.data = np.full(self.data.shape, value, dtype=self.data.dtype)
        return self

    def zero_(self):
        return self.fill_(0)

    # -- shape --------------------------------------------------------------

    def view(self, *shape):
        return Tensor(self.data.reshape(normalize_shape(shape)))

    def reshape(self, *shape):
        return Tensor(self.data.reshape(normalize_shape(shape)))

    def flatten(self, start_dim=0, end_dim=-1):
        shape = self.data.shape
        rank = len(shape)
        start = start_dim % rank
        end = end_dim % rank
        merged = 1
        for axis in range(start, end + 1):
            merged = merged * shape[axis]
        new_shape = []
        for axis in range(start):
            new_shape.append(shape[axis])
        new_shape.append(merged)
        for axis in range(end + 1, rank):
            new_shape.append(shape[axis])
        return Tensor(self.data.reshape(tuple(new_shape)))

    def unsqueeze(self, dim):
        return Tensor(expand_dims(self.data, dim))

    def squeeze(self, dim=None):
        shape = []
        rank = self.data.ndim
        for axis in range(rank):
            extent = self.data.shape[axis]
            if extent != 1 or (dim is not None and axis != dim % rank):
                shape.append(extent)
        return Tensor(self.data.reshape(tuple(shape)))

    def transpose(self, dim0, dim1):
        return Tensor(np.swapaxes(self.data, dim0, dim1))

    def permute(self, *dims):
        return Tensor(np.transpose(self.data, normalize_shape(dims)))

    def expand(self, *shape):
        target = []
        sizes = normalize_shape(shape)
        offset = len(sizes) - self.data.ndim
        for axis in range(len(sizes)):
            if sizes[axis] == -1:
                target.append(self.data.shape[axis - offset])
            else:
                target.append(sizes[axis])
        return Tensor(self.data + np.zeros(tuple(target), dtype=self.data.dtype))

    def split(self, size, dim=0):
        pieces = []
        length = self.data.shape[dim]
        start = 0
        while start < length:
            stop = min(start + size, length)
            pieces.append(narrow(self, dim, start, stop - start))
            start = stop
        return pieces

    def chunk(self, chunks, dim=0):
        length = self.data.shape[dim]
        return self.split((length + chunks - 1) // chunks, dim)

    def __getitem__(self, key):
        if isinstance(key, Tensor):
            key = key.data
        return Tensor(self.data[key])

    def __setitem__(self, key, value):
        self.data[key] = unwrap(value)

    # -- arithmetic ---------------------------------------------------------

    def __add__(self, other):
        return Tensor(self.data + unwrap(other))

    def __radd__(self, other):
        return Tensor(other + self.data)

    def __sub__(self, other):
        return Tensor(self.data - unwrap(other))

    def __rsub__(self, other):
        return Tensor(other - self.data)

    def __mul__(self, other):
        return Tensor(self.data * unwrap(other))

    def __rmul__(self, other):
        return Tensor(other * self.data)

    def __truediv__(self, other):
        return Tensor(self.data / unwrap(other))

    def __rtruediv__(self, other):
        return Tensor(other / self.data)

    def __matmul__(self, other):
        return Tensor(np.matmul(self.data, unwrap(other)))

    def __pow__(self, exponent):
        return Tensor(self.data ** unwrap(exponent))

    def __neg__(self):
        return Tensor(-self.data)

    def __abs__(self):
        return Tensor(np.abs(self.data))

    def __lt__(self, other):
        return Tensor(self.data < unwrap(other))

    def __le__(self, other):
        return Tensor(self.data <= unwrap(other))

    def __gt__(self, other):
        return Tensor(self.data > unwrap(other))

    def __ge__(self, other):
        return Tensor(self.data >= unwrap(other))

    def __eq__(self, other):
        return Tensor(self.data == unwrap(other))

    def __ne__(self, other):
        return Tensor(self.data != unwrap(other))

    # `==` builds a tensor, so a tensor hashes by identity, as torch's does.
    def __hash__(self):
        return id(self)

    def __invert__(self):
        return Tensor(np.logical_not(self.data))

    def __and__(self, other):
        return Tensor(np.logical_and(self.data, unwrap(other)))

    def __or__(self, other):
        return Tensor(np.logical_or(self.data, unwrap(other)))

    def add(self, other):
        return self + other

    def sub(self, other):
        return self - other

    def mul(self, other):
        return self * other

    def div(self, other):
        return self / other

    def matmul(self, other):
        return Tensor(np.matmul(self.data, unwrap(other)))

    def pow(self, exponent):
        return self ** exponent

    def eq(self, other):
        return Tensor(self.data == unwrap(other))

    def ne(self, other):
        return Tensor(self.data != unwrap(other))

    # -- elementwise --------------------------------------------------------

    def exp(self):
        return Tensor(np.exp(self.data))

    def log(self):
        return Tensor(np.log(self.data))

    def sqrt(self):
        return Tensor(np.sqrt(self.data))

    def rsqrt(self):
        return Tensor(1.0 / np.sqrt(self.data))

    def tanh(self):
        return Tensor(np.tanh(self.data))

    def sigmoid(self):
        return Tensor(1.0 / (1.0 + np.exp(-self.data)))

    def relu(self):
        return Tensor(np.maximum(self.data, 0))

    def abs(self):
        return Tensor(np.abs(self.data))

    def clamp(self, min=None, max=None):
        out = self.data
        if min is not None:
            out = np.maximum(out, min)
        if max is not None:
            out = np.minimum(out, max)
        return Tensor(out)

    def masked_fill(self, mask, value):
        return Tensor(np.where(unwrap(mask), value, self.data).astype(self.data.dtype))

    # -- reductions ---------------------------------------------------------

    def sum(self, dim=None, keepdim=False):
        if dim is None:
            return Tensor(np.array(self.data.sum(), dtype=self.data.dtype))
        return Tensor(self.data.sum(axis=dim, keepdims=keepdim))

    def mean(self, dim=None, keepdim=False):
        if dim is None:
            return Tensor(np.array(self.data.mean(), dtype=self.data.dtype))
        return Tensor(self.data.mean(axis=dim, keepdims=keepdim))

    def var(self, dim=None, keepdim=False, unbiased=True):
        correction = 1 if unbiased else 0
        if dim is None:
            return Tensor(np.array(self.data.var(ddof=correction), dtype=self.data.dtype))
        return Tensor(self.data.var(axis=dim, keepdims=keepdim, ddof=correction))

    def std(self, dim=None, keepdim=False, unbiased=True):
        return self.var(dim, keepdim, unbiased).sqrt()

    def max(self, dim=None, keepdim=False):
        if dim is None:
            return Tensor(np.array(self.data.max(), dtype=self.data.dtype))
        values = Tensor(self.data.max(axis=dim, keepdims=keepdim))
        indices = self.argmax(dim, keepdim)
        return (values, indices)

    def min(self, dim=None, keepdim=False):
        if dim is None:
            return Tensor(np.array(self.data.min(), dtype=self.data.dtype))
        values = Tensor(self.data.min(axis=dim, keepdims=keepdim))
        indices = self.argmin(dim, keepdim)
        return (values, indices)

    def argmax(self, dim=None, keepdim=False):
        if dim is None:
            return Tensor(np.array(np.argmax(self.data), dtype=np.int64))
        out = np.argmax(self.data, axis=dim)
        if keepdim:
            out = expand_dims(out, dim)
        return Tensor(out.astype(np.int64))

    def argmin(self, dim=None, keepdim=False):
        if dim is None:
            return Tensor(np.array(np.argmin(self.data), dtype=np.int64))
        out = np.argmin(self.data, axis=dim)
        if keepdim:
            out = expand_dims(out, dim)
        return Tensor(out.astype(np.int64))

    def softmax(self, dim):
        shifted = self.data - self.data.max(axis=dim, keepdims=True)
        exps = np.exp(shifted)
        return Tensor(exps / exps.sum(axis=dim, keepdims=True))

    def log_softmax(self, dim):
        shifted = self.data - self.data.max(axis=dim, keepdims=True)
        return Tensor(shifted - np.log(np.exp(shifted).sum(axis=dim, keepdims=True)))


# -- creation ----------------------------------------------------------------

DEFAULT_DTYPE = float32


def numpy_dtype(requested, fallback):
    if requested is None:
        return fallback
    return requested.numpy_name


def tensor(data, dtype=None, requires_grad=False):
    if isinstance(data, Tensor):
        data = data.data
    array = np.array(data)
    if dtype is not None:
        array = array.astype(dtype.numpy_name)
    elif array.dtype == np.float64:
        array = array.astype(DEFAULT_DTYPE.numpy_name)
    elif array.dtype != np.bool_:
        array = array.astype(np.int64)
    return Tensor(array, requires_grad)


def as_tensor(data, dtype=None):
    return tensor(data, dtype)


def from_numpy(array):
    return Tensor(array)


def zeros(*size, dtype=None):
    return Tensor(np.zeros(normalize_shape(size), dtype=numpy_dtype(dtype, DEFAULT_DTYPE.numpy_name)))


def ones(*size, dtype=None):
    return Tensor(np.ones(normalize_shape(size), dtype=numpy_dtype(dtype, DEFAULT_DTYPE.numpy_name)))


def full(size, fill_value, dtype=None):
    return Tensor(np.full(size, fill_value, dtype=numpy_dtype(dtype, DEFAULT_DTYPE.numpy_name)))


def zeros_like(other, dtype=None):
    return Tensor(np.zeros(other.data.shape, dtype=numpy_dtype(dtype, other.data.dtype)))


def ones_like(other, dtype=None):
    return Tensor(np.ones(other.data.shape, dtype=numpy_dtype(dtype, other.data.dtype)))


def arange(start, end=None, step=1, dtype=None):
    if end is None:
        end = start
        start = 0
    values = np.arange(start, end, step)
    if dtype is not None:
        return Tensor(values.astype(dtype.numpy_name))
    if values.dtype == np.float64:
        return Tensor(values.astype(DEFAULT_DTYPE.numpy_name))
    return Tensor(values.astype(np.int64))


def linspace(start, end, steps, dtype=None):
    return Tensor(np.linspace(start, end, steps).astype(numpy_dtype(dtype, DEFAULT_DTYPE.numpy_name)))


def eye(n, dtype=None):
    out = np.zeros((n, n), dtype=numpy_dtype(dtype, DEFAULT_DTYPE.numpy_name))
    for i in range(n):
        out[i, i] = 1
    return Tensor(out)


def tril(input, diagonal=0):
    rows = input.data.shape[-2]
    cols = input.data.shape[-1]
    keep = np.arange(cols).reshape(1, cols) <= np.arange(rows).reshape(rows, 1) + diagonal
    return Tensor(np.where(keep, input.data, 0).astype(input.data.dtype))


def triu(input, diagonal=0):
    rows = input.data.shape[-2]
    cols = input.data.shape[-1]
    keep = np.arange(cols).reshape(1, cols) >= np.arange(rows).reshape(rows, 1) + diagonal
    return Tensor(np.where(keep, input.data, 0).astype(input.data.dtype))


# -- joining and module-level operations -------------------------------------

def cat(tensors, dim=0):
    arrays = []
    for item in tensors:
        arrays.append(item.data)
    return Tensor(np.concatenate(arrays, axis=dim))


def stack(tensors, dim=0):
    arrays = []
    for item in tensors:
        arrays.append(expand_dims(item.data, dim))
    return Tensor(np.concatenate(arrays, axis=dim))


def narrow(input, dim, start, length):
    index = [slice(None)] * input.data.ndim
    index[dim] = slice(start, start + length)
    return Tensor(input.data[tuple(index)])


def where(condition, input, other):
    return Tensor(np.where(unwrap(condition), unwrap(input), unwrap(other)))


def matmul(input, other):
    return input.matmul(other)


def exp(input):
    return input.exp()


def log(input):
    return input.log()


def sqrt(input):
    return input.sqrt()


def tanh(input):
    return input.tanh()


def sigmoid(input):
    return input.sigmoid()


def relu(input):
    return input.relu()


def softmax(input, dim):
    return input.softmax(dim)


def sum(input, dim=None, keepdim=False):
    return input.sum(dim, keepdim)


def mean(input, dim=None, keepdim=False):
    return input.mean(dim, keepdim)


def argmax(input, dim=None, keepdim=False):
    return input.argmax(dim, keepdim)


def allclose(input, other, rtol=1e-05, atol=1e-08):
    difference = np.abs(input.data - other.data)
    return bool((difference <= atol + rtol * np.abs(other.data)).all())


# -- random numbers ----------------------------------------------------------
# A 31-bit linear congruential generator, so CPython and a compiled program
# draw the same numbers. It does not reproduce torch's own generator.

class Generator:
    def __init__(self, seed):
        self.state = seed % 2147483648

    def next_uniform(self):
        self.state = (1103515245 * self.state + 12345) % 2147483648
        return (self.state + 0.5) / 2147483648.0


DEFAULT_GENERATOR = Generator(0)


def manual_seed(seed):
    DEFAULT_GENERATOR.state = seed % 2147483648
    return DEFAULT_GENERATOR


def rand_values(count):
    values = np.zeros(count)
    for i in range(count):
        values[i] = DEFAULT_GENERATOR.next_uniform()
    return values


def shape_count(shape):
    count = 1
    for extent in shape:
        count = count * extent
    return count


def rand(*size, dtype=None):
    shape = normalize_shape(size)
    values = rand_values(shape_count(shape)).reshape(shape)
    return Tensor(values.astype(numpy_dtype(dtype, DEFAULT_DTYPE.numpy_name)))


def randn(*size, dtype=None):
    shape = normalize_shape(size)
    count = shape_count(shape)
    values = np.zeros(count)
    for i in range(count):
        u1 = DEFAULT_GENERATOR.next_uniform()
        u2 = DEFAULT_GENERATOR.next_uniform()
        values[i] = math.sqrt(-2.0 * math.log(u1)) * math.cos(2.0 * math.pi * u2)
    return Tensor(values.reshape(shape).astype(numpy_dtype(dtype, DEFAULT_DTYPE.numpy_name)))


def randint(low, high, size):
    count = shape_count(size)
    values = np.zeros(count, dtype=np.int64)
    for i in range(count):
        values[i] = low + int(DEFAULT_GENERATOR.next_uniform() * (high - low))
    return Tensor(values.reshape(size))
