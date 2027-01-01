//! Built-in pure-Python implementations of atomic stdlib modules (`itertools`,
//! `_collections`) compiled directly by both frontends (`bytecode` and
//! `source-only`). Because `itertools` functions lower to ordinary
//! `TAG_GENERATOR`s, they compose lazily with `for`, `list`, `tuple`, `zip`,
//! `enumerate`, `next`, `sum`, `any`, `all`, `min`, `max`, and `islice` with
//! zero new runtime tags or compiler tag switches.

pub(crate) const ITERTOOLS_SRC: &str = r#"
def count(start=0, step=1):
    n = start
    while True:
        yield n
        n = n + step

def cycle(iterable):
    saved = []
    for elem in iterable:
        yield elem
        saved.append(elem)
    while saved:
        for elem in saved:
            yield elem

def repeat(obj, times=None):
    if times is None:
        while True:
            yield obj
    else:
        for _ in range(times):
            yield obj

def _chain_from_iterable(iterables):
    for it in iterables:
        for elem in it:
            yield elem

class chain:
    def __init__(self, *iterables):
        self._gen = _chain_from_iterable(iterables)

    def __iter__(self):
        return self._gen

    def __next__(self):
        return next(self._gen)

    @staticmethod
    def from_iterable(iterables):
        return _chain_from_iterable(iterables)

def compress(data, selectors):
    for d, s in zip(data, selectors):
        if s:
            yield d

def dropwhile(predicate, iterable):
    dropping = True
    for x in iterable:
        if dropping:
            if predicate(x):
                continue
            dropping = False
        yield x

def takewhile(predicate, iterable):
    for x in iterable:
        if predicate(x):
            yield x
        else:
            break

def filterfalse(predicate, iterable):
    if predicate is None:
        for x in iterable:
            if not x:
                yield x
    else:
        for x in iterable:
            if not predicate(x):
                yield x

def starmap(function, iterable):
    for args in iterable:
        yield function(*args)

def islice(iterable, *args):
    nargs = len(args)
    if nargs == 0:
        raise TypeError("islice expected at least 2 arguments, got 1")
    if nargs > 3:
        raise TypeError("islice expected at most 4 arguments")
    start = 0
    stop = None
    step = 1
    if nargs == 1:
        stop = args[0]
    elif nargs == 2:
        start = args[0]
        stop = args[1]
    else:
        start = args[0]
        stop = args[1]
        step = args[2]
    if start is None:
        start = 0
    if step is None:
        step = 1
    if start < 0:
        raise ValueError("Indices for islice() must be None or an integer: 0 <= x <= sys.maxsize.")
    if stop is not None and stop < 0:
        raise ValueError("Indices for islice() must be None or an integer: 0 <= x <= sys.maxsize.")
    if step <= 0:
        raise ValueError("Step for islice() must be a positive integer or None.")
    if stop is not None and stop == 0:
        return
    it = iter(iterable)
    idx = 0
    while idx < start:
        try:
            next(it)
        except StopIteration:
            return
        idx = idx + 1
    next_emit = start
    while stop is None or idx < stop:
        try:
            val = next(it)
        except StopIteration:
            return
        if idx == next_emit:
            yield val
            next_emit = next_emit + step
            if stop is not None and next_emit >= stop:
                return
        idx = idx + 1

def accumulate(iterable, func=None, *, initial=None):
    it = iter(iterable)
    has_total = False
    total = None
    if initial is not None:
        total = initial
        has_total = True
        yield total
    else:
        try:
            total = next(it)
        except StopIteration:
            return
        has_total = True
        yield total
    if func is None:
        for elem in it:
            total = total + elem
            yield total
    else:
        for elem in it:
            total = func(total, elem)
            yield total

def pairwise(iterable):
    it = iter(iterable)
    try:
        prev = next(it)
    except StopIteration:
        return
    for cur in it:
        yield (prev, cur)
        prev = cur

def batched(iterable, n):
    if n < 1:
        raise ValueError("n must be at least one")
    batch = []
    for item in iterable:
        batch.append(item)
        if len(batch) == n:
            yield tuple(batch)
            batch = []
    if batch:
        yield tuple(batch)

def zip_longest(*iterables, fillvalue=None):
    if not iterables:
        return
    iters = []
    for it in iterables:
        iters.append(list(it))
    max_len = 0
    for xs in iters:
        if len(xs) > max_len:
            max_len = len(xs)
    for i in range(max_len):
        row = []
        for xs in iters:
            if i < len(xs):
                row.append(xs[i])
            else:
                row.append(fillvalue)
        yield tuple(row)

def product(*iterables, repeat=1):
    if repeat < 0:
        raise ValueError("repeat argument cannot be negative")
    pools = []
    for _ in range(repeat):
        for pool in iterables:
            pools.append(tuple(pool))
    result = [[]]
    for pool in pools:
        next_result = []
        for x in result:
            for y in pool:
                next_result.append(x + [y])
        result = next_result
    for prod in result:
        yield tuple(prod)

def permutations(iterable, r=None):
    pool = tuple(iterable)
    n = len(pool)
    if r is None:
        r = n
    if r < 0:
        raise ValueError("r must be non-negative")
    if r > n:
        return
    indices = list(range(n))
    cycles = list(range(n, n - r, -1))
    out = []
    for i in range(r):
        out.append(pool[indices[i]])
    yield tuple(out)
    while n:
        found = False
        for i in range(r - 1, -1, -1):
            cycles[i] = cycles[i] - 1
            if cycles[i] == 0:
                moved = indices[i]
                del indices[i]
                indices.append(moved)
                cycles[i] = n - i
            else:
                j = cycles[i]
                tmp = indices[i]
                indices[i] = indices[-j]
                indices[-j] = tmp
                out = []
                for k in range(r):
                    out.append(pool[indices[k]])
                yield tuple(out)
                found = True
                break
        if not found:
            return

def combinations(iterable, r):
    pool = tuple(iterable)
    n = len(pool)
    if r < 0:
        raise ValueError("r must be non-negative")
    if r > n:
        return
    indices = list(range(r))
    out = []
    for i in indices:
        out.append(pool[i])
    yield tuple(out)
    while True:
        pos = -1
        for i in range(r - 1, -1, -1):
            if indices[i] != i + n - r:
                pos = i
                break
        if pos < 0:
            return
        indices[pos] = indices[pos] + 1
        for j in range(pos + 1, r):
            indices[j] = indices[j - 1] + 1
        out = []
        for i in indices:
            out.append(pool[i])
        yield tuple(out)

def combinations_with_replacement(iterable, r):
    pool = tuple(iterable)
    n = len(pool)
    if r < 0:
        raise ValueError("r must be non-negative")
    if n == 0 and r > 0:
        return
    indices = [0] * r
    out = []
    for i in indices:
        out.append(pool[i])
    yield tuple(out)
    while True:
        pos = -1
        for i in range(r - 1, -1, -1):
            if indices[i] != n - 1:
                pos = i
                break
        if pos < 0:
            return
        nxt = indices[pos] + 1
        for j in range(pos, r):
            indices[j] = nxt
        out = []
        for i in indices:
            out.append(pool[i])
        yield tuple(out)

def groupby(iterable, key=None):
    it = iter(iterable)
    has_cur = False
    cur_val = None
    cur_key = None
    while True:
        if not has_cur:
            try:
                cur_val = next(it)
            except StopIteration:
                return
            cur_key = cur_val if key is None else key(cur_val)
            has_cur = True
        group_key = cur_key
        group_items = [cur_val]
        has_cur = False
        for nxt in it:
            nxt_key = nxt if key is None else key(nxt)
            if nxt_key == group_key:
                group_items.append(nxt)
            else:
                cur_val = nxt
                cur_key = nxt_key
                has_cur = True
                break
        yield (group_key, iter(group_items))

def tee(iterable, n=2):
    if n < 0:
        raise ValueError("n must be >= 0")
    data = list(iterable)
    out = []
    for _ in range(n):
        out.append(iter(data))
    return tuple(out)
"#;

pub(crate) const _COLLECTIONS_SRC: &str = r#"
class deque:
    def __init__(self, iterable=(), maxlen=None):
        if maxlen is not None and maxlen < 0:
            raise ValueError("maxlen must be non-negative")
        self._maxlen = maxlen
        self._items = []
        if iterable is not None:
            for item in iterable:
                self.append(item)

    @property
    def maxlen(self):
        return self._maxlen

    def append(self, x):
        if self._maxlen == 0:
            return
        if self._maxlen is not None and len(self._items) >= self._maxlen:
            del self._items[0]
        self._items.append(x)

    def appendleft(self, x):
        if self._maxlen == 0:
            return
        if self._maxlen is not None and len(self._items) >= self._maxlen:
            self._items.pop()
        self._items.insert(0, x)

    def pop(self):
        if not self._items:
            raise IndexError("pop from an empty deque")
        return self._items.pop()

    def popleft(self):
        if not self._items:
            raise IndexError("pop from an empty deque")
        return self._items.pop(0)

    def extend(self, iterable):
        for item in iterable:
            self.append(item)

    def extendleft(self, iterable):
        for item in iterable:
            self.appendleft(item)

    def rotate(self, n=1):
        length = len(self._items)
        if length <= 1:
            return
        shift = n % length
        if shift == 0:
            return
        split = length - shift
        self._items = self._items[split:] + self._items[:split]

    def clear(self):
        self._items = []

    def copy(self):
        return deque(self._items, self._maxlen)

    def count(self, value):
        total = 0
        for item in self._items:
            if item == value:
                total = total + 1
        return total

    def index(self, value, start=0, stop=None):
        length = len(self._items)
        if start < 0:
            start = start + length
            if start < 0:
                start = 0
        if stop is None:
            stop = length
        elif stop < 0:
            stop = stop + length
            if stop < 0:
                stop = 0
        if stop > length:
            stop = length
        for i in range(start, stop):
            if self._items[i] == value:
                return i
        raise ValueError(repr(value) + " is not in deque")

    def insert(self, i, x):
        if self._maxlen is not None and len(self._items) >= self._maxlen:
            raise IndexError("deque already at its maximum size")
        self._items.insert(i, x)

    def remove(self, value):
        for i in range(len(self._items)):
            if self._items[i] == value:
                del self._items[i]
                return
        raise ValueError("deque.remove(x): x not in deque")

    def reverse(self):
        self._items.reverse()

    def __len__(self):
        return len(self._items)

    def __bool__(self):
        return len(self._items) != 0

    def __iter__(self):
        for item in self._items:
            yield item

    def __getitem__(self, index):
        return self._items[index]

    def __setitem__(self, index, value):
        self._items[index] = value

    def __contains__(self, value):
        return value in self._items

    def __eq__(self, other):
        if isinstance(other, deque):
            return self._items == other._items
        return False

    def __repr__(self):
        body = repr(self._items)
        if self._maxlen is not None:
            return "deque(" + body + ", maxlen=" + repr(self._maxlen) + ")"
        return "deque(" + body + ")"
"#;

pub(crate) const _CODECS_SRC: &str = r#"
_search_functions = []
_error_handlers = {}

def _normalize_encoding(encoding):
    out = ""
    prev_space = False
    for ch in encoding.lower():
        if ch == "-" or ch == " " or ch == "_":
            if not prev_space and out:
                out = out + "_"
            prev_space = True
        else:
            out = out + ch
            prev_space = False
    if out.endswith("_"):
        out = out[:-1]
    return out

def register(search_function):
    if search_function is None:
        raise TypeError("argument must be callable")
    _search_functions.append(search_function)

def unregister(search_function):
    if search_function in _search_functions:
        _search_functions.remove(search_function)

def lookup(encoding):
    norm = _normalize_encoding(encoding)
    for fn in _search_functions:
        result = fn(norm)
        if result is not None:
            return result
    raise LookupError("unknown encoding: " + encoding)

def register_error(errors, handler):
    _error_handlers[errors] = handler

def lookup_error(errors):
    if errors in _error_handlers:
        return _error_handlers[errors]
    raise LookupError("unknown error handler name '" + errors + "'")

def utf_8_encode(string, errors="strict"):
    if errors != "strict":
        raise NotImplementedError("utf_8_encode only supports errors='strict'")
    return (string.encode("utf-8"), len(string))

def utf_8_decode(data, errors="strict", final=False):
    if errors != "strict":
        raise NotImplementedError("utf_8_decode only supports errors='strict'")
    return (data.decode("utf-8"), len(data))

def ascii_encode(string, errors="strict"):
    if errors != "strict":
        raise NotImplementedError("ascii_encode only supports errors='strict'")
    for ch in string:
        if ord(ch) >= 128:
            raise ValueError("'ascii' codec can't encode character")
    return (string.encode("utf-8"), len(string))

def ascii_decode(data, errors="strict"):
    if errors != "strict":
        raise NotImplementedError("ascii_decode only supports errors='strict'")
    text = data.decode("utf-8")
    for ch in text:
        if ord(ch) >= 128:
            raise ValueError("'ascii' codec can't decode byte")
    return (text, len(data))

def latin_1_encode(string, errors="strict"):
    if errors != "strict":
        raise NotImplementedError("latin_1_encode only supports errors='strict'")
    out = []
    for ch in string:
        code = ord(ch)
        if code >= 256:
            raise ValueError("'latin-1' codec can't encode character")
        out.append(code)
    return (bytes(out), len(string))

def latin_1_decode(data, errors="strict"):
    if errors != "strict":
        raise NotImplementedError("latin_1_decode only supports errors='strict'")
    chars = []
    for b in data:
        chars.append(chr(b))
    return ("".join(chars), len(data))

def encode(obj, encoding="utf-8", errors="strict"):
    norm = _normalize_encoding(encoding)
    if norm == "utf_8" or norm == "utf8":
        return utf_8_encode(obj, errors)[0]
    if norm == "ascii":
        return ascii_encode(obj, errors)[0]
    if norm == "latin_1" or norm == "latin1" or norm == "iso8859_1":
        return latin_1_encode(obj, errors)[0]
    raise NotImplementedError("encoding not implemented in pyib: " + encoding)

def decode(obj, encoding="utf-8", errors="strict"):
    norm = _normalize_encoding(encoding)
    if norm == "utf_8" or norm == "utf8":
        return utf_8_decode(obj, errors)[0]
    if norm == "ascii":
        return ascii_decode(obj, errors)[0]
    if norm == "latin_1" or norm == "latin1" or norm == "iso8859_1":
        return latin_1_decode(obj, errors)[0]
    raise NotImplementedError("encoding not implemented in pyib: " + encoding)

def _unsupported(name):
    raise NotImplementedError("codec not implemented in pyib: " + name)

def charmap_build(decoding_table):
    _unsupported("charmap_build")

def charmap_decode(data, errors="strict", mapping=None):
    _unsupported("charmap_decode")

def charmap_encode(string, errors="strict", mapping=None):
    _unsupported("charmap_encode")

def escape_decode(data, errors="strict"):
    _unsupported("escape_decode")

def escape_encode(data, errors="strict"):
    _unsupported("escape_encode")

def raw_unicode_escape_decode(data, errors="strict", final=True):
    _unsupported("raw_unicode_escape_decode")

def raw_unicode_escape_encode(string, errors="strict"):
    _unsupported("raw_unicode_escape_encode")

def readbuffer_encode(data, errors="strict"):
    _unsupported("readbuffer_encode")

def unicode_escape_decode(data, errors="strict", final=True):
    _unsupported("unicode_escape_decode")

def unicode_escape_encode(string, errors="strict"):
    _unsupported("unicode_escape_encode")

def utf_7_decode(data, errors="strict", final=False):
    _unsupported("utf_7_decode")

def utf_7_encode(string, errors="strict"):
    _unsupported("utf_7_encode")

def utf_16_decode(data, errors="strict", final=False):
    _unsupported("utf_16_decode")

def utf_16_encode(string, errors="strict"):
    _unsupported("utf_16_encode")

def utf_16_be_decode(data, errors="strict", final=False):
    _unsupported("utf_16_be_decode")

def utf_16_be_encode(string, errors="strict"):
    _unsupported("utf_16_be_encode")

def utf_16_le_decode(data, errors="strict", final=False):
    _unsupported("utf_16_le_decode")

def utf_16_le_encode(string, errors="strict"):
    _unsupported("utf_16_le_encode")

def utf_16_ex_decode(data, errors="strict", byteorder=0, final=False):
    _unsupported("utf_16_ex_decode")

def utf_32_decode(data, errors="strict", final=False):
    _unsupported("utf_32_decode")

def utf_32_encode(string, errors="strict"):
    _unsupported("utf_32_encode")

def utf_32_be_decode(data, errors="strict", final=False):
    _unsupported("utf_32_be_decode")

def utf_32_be_encode(string, errors="strict"):
    _unsupported("utf_32_be_encode")

def utf_32_le_decode(data, errors="strict", final=False):
    _unsupported("utf_32_le_decode")

def utf_32_le_encode(string, errors="strict"):
    _unsupported("utf_32_le_encode")

def utf_32_ex_decode(data, errors="strict", byteorder=0, final=False):
    _unsupported("utf_32_ex_decode")
"#;

pub(crate) const _WEAKREF_SRC: &str = r#"
import _pyib_weakref

_REFS_BY_ID = {}
_PENDING_CALLBACKS = []

def _drain_callbacks():
    i = 0
    while i < len(_PENDING_CALLBACKS):
        entry = _PENDING_CALLBACKS[i]
        r = entry[0]
        if not _pyib_weakref._alive(r._id):
            cb = entry[1]
            _PENDING_CALLBACKS.pop(i)
            r.__callback__ = None
            if r._id in _REFS_BY_ID:
                del _REFS_BY_ID[r._id]
            cb(r)
        else:
            i += 1

class ref:
    def __new__(cls, ob, callback=None):
        _drain_callbacks()
        if callback is None:
            for existing_id in _pyib_weakref._ids(ob):
                if existing_id in _REFS_BY_ID:
                    existing = _REFS_BY_ID[existing_id]
                    if existing.__callback__ is None:
                        return existing
        return super().__new__(cls)

    def __init__(self, ob, callback=None):
        _drain_callbacks()
        if callback is None:
            for existing_id in _pyib_weakref._ids(ob):
                if existing_id in _REFS_BY_ID:
                    existing = _REFS_BY_ID[existing_id]
                    if existing is self:
                        return
        self._id = _pyib_weakref._new(ob)
        self._hash = hash(ob)
        self.__callback__ = callback
        _REFS_BY_ID[self._id] = self
        if callback is not None:
            _PENDING_CALLBACKS.append((self, callback))

    def __call__(self):
        _drain_callbacks()
        return _pyib_weakref._get(self._id)

    def __hash__(self):
        return self._hash

    def __eq__(self, other):
        if not isinstance(other, ref):
            return False
        a = self()
        b = other()
        if a is None or b is None:
            return self is other
        return a == b

    def __repr__(self):
        obj = self()
        if obj is None:
            return "<weakref; dead>"
        return "<weakref; to " + repr(obj) + ">"

ReferenceType = ref

class ProxyType:
    def __init__(self, ob, callback=None):
        object.__setattr__(self, "_ref", ref(ob, callback))

    def __getattr__(self, name):
        r = self._ref
        obj = r()
        if obj is None:
            raise RuntimeError("weakly-referenced object no longer exists")
        return getattr(obj, name)

    def __setattr__(self, name, value):
        r = self._ref
        obj = r()
        if obj is None:
            raise RuntimeError("weakly-referenced object no longer exists")
        setattr(obj, name, value)

    def __call__(self, *args, **kwargs):
        r = self._ref
        obj = r()
        if obj is None:
            raise RuntimeError("weakly-referenced object no longer exists")
        return obj(*args, **kwargs)

    def __len__(self):
        r = self._ref
        obj = r()
        if obj is None:
            raise RuntimeError("weakly-referenced object no longer exists")
        return len(obj)

    def __bool__(self):
        r = self._ref
        obj = r()
        if obj is None:
            raise RuntimeError("weakly-referenced object no longer exists")
        return bool(obj)

    def __repr__(self):
        r = self._ref
        obj = r()
        if obj is None:
            return "<weakproxy; dead>"
        return repr(obj)

    def __str__(self):
        r = self._ref
        obj = r()
        if obj is None:
            raise RuntimeError("weakly-referenced object no longer exists")
        return str(obj)

    def __eq__(self, other):
        r = self._ref
        obj = r()
        if obj is None:
            raise RuntimeError("weakly-referenced object no longer exists")
        return obj == other

CallableProxyType = ProxyType

def proxy(ob, callback=None):
    _drain_callbacks()
    return ProxyType(ob, callback)

def getweakrefcount(ob):
    _drain_callbacks()
    return _pyib_weakref._count(ob)

def getweakrefs(ob):
    _drain_callbacks()
    ids = _pyib_weakref._ids(ob)
    out = []
    for i in ids:
        if i in _REFS_BY_ID:
            out.append(_REFS_BY_ID[i])
    return out

def _remove_dead_weakref(dct, key):
    if key in dct:
        del dct[key]
"#;

pub(crate) const TYPES_SRC: &str = r#"
class SimpleNamespace:
    def __init__(self, **kwargs):
        for k, v in kwargs.items():
            setattr(self, k, v)

    def __eq__(self, other):
        if not isinstance(other, SimpleNamespace):
            return False
        return self.__dict__ == other.__dict__

    def __repr__(self):
        return "namespace()"

class GenericAlias:
    def __init__(self, origin, args):
        self.__origin__ = origin
        if isinstance(args, tuple):
            self.__args__ = args
        else:
            self.__args__ = (args,)

    def __repr__(self):
        return repr(self.__origin__) + "[" + repr(self.__args__) + "]"

class MappingProxyType:
    def __init__(self, mapping):
        self._mapping = mapping

    def __getitem__(self, key):
        return self._mapping[key]

    def __contains__(self, key):
        return key in self._mapping

    def __len__(self):
        return len(self._mapping)

    def __iter__(self):
        return iter(self._mapping)

    def get(self, key, default=None):
        return self._mapping.get(key, default)

    def keys(self):
        return self._mapping.keys()

    def values(self):
        return self._mapping.values()

    def items(self):
        return self._mapping.items()

    def copy(self):
        return dict(self._mapping)

class NoneType:
    pass

class EllipsisType:
    pass

class NotImplementedType:
    pass

class FunctionType:
    pass

class LambdaType:
    pass

class CodeType:
    pass

class CellType:
    pass

class GeneratorType:
    pass

class CoroutineType:
    pass

class AsyncGeneratorType:
    pass

class MethodType:
    pass

class BuiltinFunctionType:
    pass

class BuiltinMethodType:
    pass

class WrapperDescriptorType:
    pass

class MethodWrapperType:
    pass

class MethodDescriptorType:
    pass

class ClassMethodDescriptorType:
    pass

class ModuleType:
    pass

class TracebackType:
    pass

class FrameType:
    pass

class GetSetDescriptorType:
    pass

class MemberDescriptorType:
    pass

class UnionType:
    pass

class DynamicClassAttribute:
    def __init__(self, fget=None, fset=None, fdel=None, doc=None):
        self.fget = fget
        self.fset = fset
        self.fdel = fdel
        self.__doc__ = doc

def coroutine(func):
    return func

def new_class(name, bases=(), kwds=None, exec_body=None):
    raise NotImplementedError("types.new_class is not implemented in pyib")

def resolve_bases(bases):
    return tuple(bases)

def prepare_class(name, bases=(), kwds=None):
    return (None, (), {})

def get_original_bases(cls):
    return ()
"#;

pub(crate) const _COLLECTIONS_ABC_SRC: &str = r#"
from abc import ABCMeta, abstractmethod
from types import GenericAlias

__all__ = [
    "Awaitable", "Coroutine", "AsyncIterable", "AsyncIterator", "AsyncGenerator",
    "Hashable", "Iterable", "Iterator", "Generator", "Reversible", "Sized",
    "Container", "Callable", "Collection", "Set", "MutableSet", "Mapping",
    "MutableMapping", "MappingView", "KeysView", "ItemsView", "ValuesView",
    "Sequence", "MutableSequence", "ByteString", "Buffer",
]

class _CallableGenericAlias(GenericAlias):
    pass

class _DeprecateByteStringMeta(ABCMeta):
    pass

def _check_methods(C, *methods):
    for method in methods:
        if not hasattr(C, method):
            return NotImplemented
    return True

def _is_param_expr(obj):
    return isinstance(obj, list)

def _type_repr(obj):
    return repr(obj)

class Hashable(metaclass=ABCMeta):
    @abstractmethod
    def __hash__(self):
        return 0

class Awaitable(metaclass=ABCMeta):
    @abstractmethod
    def __await__(self):
        yield

class Coroutine(Awaitable):
    @abstractmethod
    def send(self, value):
        raise StopIteration

    @abstractmethod
    def throw(self, typ, val=None, tb=None):
        raise typ

    def close(self):
        return None

class AsyncIterable(metaclass=ABCMeta):
    @abstractmethod
    def __aiter__(self):
        return self

class AsyncIterator(AsyncIterable):
    @abstractmethod
    def __anext__(self):
        return None

class AsyncGenerator(AsyncIterator):
    @abstractmethod
    def asend(self, value):
        return None

    @abstractmethod
    def athrow(self, typ, val=None, tb=None):
        raise typ

    def aclose(self):
        return None

class Iterable(metaclass=ABCMeta):
    @abstractmethod
    def __iter__(self):
        while False:
            yield None

class Iterator(Iterable):
    @abstractmethod
    def __next__(self):
        raise StopIteration

    def __iter__(self):
        return self

class Reversible(Iterable):
    @abstractmethod
    def __reversed__(self):
        while False:
            yield None

class Generator(Iterator):
    def __next__(self):
        return self.send(None)

    @abstractmethod
    def send(self, value):
        raise StopIteration

    @abstractmethod
    def throw(self, typ, val=None, tb=None):
        raise typ

    def close(self):
        return None

class Sized(metaclass=ABCMeta):
    @abstractmethod
    def __len__(self):
        return 0

class Container(metaclass=ABCMeta):
    @abstractmethod
    def __contains__(self, x):
        return False

class Collection(Sized, Iterable, Container):
    pass

class Callable(metaclass=ABCMeta):
    @abstractmethod
    def __call__(self, *args, **kwds):
        return False

class Set(Collection):
    def __le__(self, other):
        if len(self) > len(other):
            return False
        for elem in self:
            if elem not in other:
                return False
        return True

    def __lt__(self, other):
        return len(self) < len(other) and self.__le__(other)

    def __gt__(self, other):
        return len(self) > len(other) and self.__ge__(other)

    def __ge__(self, other):
        if len(self) < len(other):
            return False
        for elem in other:
            if elem not in self:
                return False
        return True

    def __eq__(self, other):
        return len(self) == len(other) and self.__le__(other)

    def isdisjoint(self, other):
        for value in other:
            if value in self:
                return False
        return True

class MutableSet(Set):
    @abstractmethod
    def add(self, value):
        raise NotImplementedError

    @abstractmethod
    def discard(self, value):
        raise NotImplementedError

    def remove(self, value):
        if value not in self:
            raise KeyError(value)
        self.discard(value)

    def pop(self):
        it = iter(self)
        value = next(it)
        self.discard(value)
        return value

    def clear(self):
        while len(self) > 0:
            self.pop()

class Mapping(Collection):
    @abstractmethod
    def __getitem__(self, key):
        raise KeyError

    def get(self, key, default=None):
        try:
            return self[key]
        except KeyError:
            return default

    def __contains__(self, key):
        try:
            self[key]
        except KeyError:
            return False
        return True

    def keys(self):
        return KeysView(self)

    def items(self):
        return ItemsView(self)

    def values(self):
        return ValuesView(self)

    def __eq__(self, other):
        return dict(self.items()) == dict(other.items())

class MappingView(Sized):
    def __init__(self, mapping):
        self._mapping = mapping

    def __len__(self):
        return len(self._mapping)

class KeysView(MappingView, Set):
    def __contains__(self, key):
        return key in self._mapping

    def __iter__(self):
        yield from self._mapping

class ItemsView(MappingView, Set):
    def __contains__(self, item):
        key, value = item
        try:
            v = self._mapping[key]
        except KeyError:
            return False
        return v is value or v == value

    def __iter__(self):
        for key in self._mapping:
            yield (key, self._mapping[key])

class ValuesView(MappingView, Collection):
    def __contains__(self, value):
        for key in self._mapping:
            v = self._mapping[key]
            if v is value or v == value:
                return True
        return False

    def __iter__(self):
        for key in self._mapping:
            yield self._mapping[key]

class MutableMapping(Mapping):
    @abstractmethod
    def __setitem__(self, key, value):
        raise KeyError

    @abstractmethod
    def __delitem__(self, key):
        raise KeyError

    def pop(self, key, default=None):
        try:
            value = self[key]
        except KeyError:
            return default
        del self[key]
        return value

    def clear(self):
        keys = list(self)
        for key in keys:
            del self[key]

    def setdefault(self, key, default=None):
        try:
            return self[key]
        except KeyError:
            self[key] = default
            return default

class Sequence(Reversible, Collection):
    @abstractmethod
    def __getitem__(self, index):
        raise IndexError

    def __iter__(self):
        i = 0
        try:
            while True:
                v = self[i]
                yield v
                i += 1
        except IndexError:
            return

    def __contains__(self, value):
        for v in self:
            if v is value or v == value:
                return True
        return False

    def __reversed__(self):
        for i in reversed(range(len(self))):
            yield self[i]

    def index(self, value, start=0, stop=None):
        if start is not None and start < 0:
            start = max(len(self) + start, 0)
        if stop is not None and stop < 0:
            stop += len(self)
        i = start
        while stop is None or i < stop:
            try:
                v = self[i]
            except IndexError:
                break
            if v is value or v == value:
                return i
            i += 1
        raise ValueError

    def count(self, value):
        return sum(1 for v in self if v is value or v == value)

class MutableSequence(Sequence):
    @abstractmethod
    def __setitem__(self, index, value):
        raise IndexError

    @abstractmethod
    def __delitem__(self, index):
        raise IndexError

    @abstractmethod
    def insert(self, index, value):
        raise IndexError

    def append(self, value):
        self.insert(len(self), value)

    def clear(self):
        while len(self) > 0:
            self.pop()

    def reverse(self):
        n = len(self)
        for i in range(n // 2):
            self[i], self[n - i - 1] = self[n - i - 1], self[i]

    def extend(self, values):
        for v in values:
            self.append(v)

    def pop(self, index=-1):
        v = self[index]
        del self[index]
        return v

    def remove(self, value):
        del self[self.index(value)]

class ByteString(Sequence):
    pass

class Buffer(metaclass=ABCMeta):
    @abstractmethod
    def __buffer__(self, flags):
        raise NotImplementedError

Set.register(frozenset)
MutableSet.register(set)
MutableMapping.register(dict)
Sequence.register(tuple)
Sequence.register(str)
Sequence.register(range)
Sequence.register(memoryview)
ByteString.register(bytes)
ByteString.register(bytearray)
MutableSequence.register(list)
MutableSequence.register(bytearray)
"#;

pub(crate) const _IO_SRC: &str = r#"
import _codecs
import os
import posix

DEFAULT_BUFFER_SIZE = 8192
SEEK_SET = 0
SEEK_CUR = 1
SEEK_END = 2


class UnsupportedOperation(OSError):
    pass


class BlockingIOError(OSError):
    pass


def _str_replace(text, old, new):
    parts = []
    start = 0
    step = len(old)
    while True:
        idx = text.find(old, start)
        if idx < 0:
            parts.append(text[start:])
            break
        parts.append(text[start:idx])
        parts.append(new)
        start = idx + step
    return "".join(parts)


def _translate_newlines(text):
    return _str_replace(_str_replace(text, "\r\n", "\n"), "\r", "\n")


def _normalize_encoding(encoding):
    if encoding is None:
        return "utf-8"
    return _str_replace(encoding.lower(), "_", "-")


def _parse_mode(mode):
    reading = False
    writing = False
    creating = False
    appending = False
    updating = False
    binary = False
    text = False
    for ch in mode:
        if ch == "r":
            reading = True
        elif ch == "w":
            writing = True
        elif ch == "x":
            creating = True
        elif ch == "a":
            appending = True
        elif ch == "+":
            updating = True
        elif ch == "b":
            binary = True
        elif ch == "t":
            text = True
        else:
            raise ValueError("invalid mode: " + mode)
    modes = int(reading) + int(writing) + int(creating) + int(appending)
    if modes != 1:
        raise ValueError("must have exactly one of create/read/write/append mode")
    if binary and text:
        raise ValueError("can't have text and binary mode at once")
    return (reading, writing, creating, appending, updating, binary)


class _IOBase:
    def __init__(self):
        self._closed = False

    @property
    def closed(self):
        return self._closed

    def _check_closed(self):
        if self._closed:
            raise ValueError("I/O operation on closed file.")

    def close(self):
        if not self._closed:
            self.flush()
            self._closed = True

    def flush(self):
        self._check_closed()

    def fileno(self):
        raise UnsupportedOperation("fileno")

    def isatty(self):
        self._check_closed()
        return False

    def readable(self):
        return False

    def writable(self):
        return False

    def seekable(self):
        return False

    def seek(self, offset, whence=0):
        raise UnsupportedOperation("seek")

    def tell(self):
        return self.seek(0, SEEK_CUR)

    def truncate(self, size=None):
        raise UnsupportedOperation("truncate")

    def readline(self, size=-1):
        self._check_closed()
        raise UnsupportedOperation("readline")

    def readlines(self, hint=-1):
        self._check_closed()
        lines = []
        total = 0
        while True:
            line = self.readline(-1)
            if not line:
                break
            lines.append(line)
            total += len(line)
            if hint is not None and hint > 0 and total >= hint:
                break
        return lines

    def writelines(self, lines):
        self._check_closed()
        for line in lines:
            self.write(line)

    def __enter__(self):
        self._check_closed()
        return self

    def __exit__(self, exc_type, exc_val, exc_tb):
        self.close()
        return False

    def __iter__(self):
        self._check_closed()
        while True:
            line = self.readline(-1)
            if not line:
                return
            yield line

    def __next__(self):
        line = self.readline(-1)
        if not line:
            raise StopIteration
        return line


class _RawIOBase(_IOBase):
    def read(self, size=-1):
        if size is None or size < 0:
            return self.readall()
        raise UnsupportedOperation("read")

    def readall(self):
        chunks = bytearray()
        while True:
            data = self.read(DEFAULT_BUFFER_SIZE)
            if not data:
                break
            chunks = chunks + data
        return bytes(chunks)

    def readinto(self, b):
        data = self.read(len(b))
        n = len(data)
        for i in range(n):
            b[i] = data[i]
        return n

    def write(self, b):
        raise UnsupportedOperation("write")


class _BufferedIOBase(_IOBase):
    def read(self, size=-1):
        raise UnsupportedOperation("read")

    def read1(self, size=-1):
        return self.read(size)

    def readinto(self, b):
        data = self.read(len(b))
        n = len(data)
        for i in range(n):
            b[i] = data[i]
        return n

    def write(self, b):
        raise UnsupportedOperation("write")

    def detach(self):
        raise UnsupportedOperation("detach")


class _TextIOBase(_IOBase):
    @property
    def encoding(self):
        return None

    @property
    def errors(self):
        return None

    @property
    def newlines(self):
        return None

    def read(self, size=-1):
        raise UnsupportedOperation("read")

    def write(self, s):
        raise UnsupportedOperation("write")


class BytesIO(_BufferedIOBase):
    def __init__(self, initial_bytes=b""):
        self._closed = False
        self._buf = bytearray(initial_bytes)
        self._pos = 0

    def readable(self):
        self._check_closed()
        return True

    def writable(self):
        self._check_closed()
        return True

    def seekable(self):
        self._check_closed()
        return True

    def getvalue(self):
        self._check_closed()
        return bytes(self._buf)

    def getbuffer(self):
        self._check_closed()
        return memoryview(self._buf)

    def read(self, size=-1):
        self._check_closed()
        if size is None or size < 0:
            out = bytes(self._buf[self._pos:])
            self._pos = len(self._buf)
            return out
        if self._pos >= len(self._buf):
            return b""
        end = self._pos + size
        if end > len(self._buf):
            end = len(self._buf)
        out = bytes(self._buf[self._pos:end])
        self._pos = end
        return out

    def read1(self, size=-1):
        return self.read(size)

    def readline(self, size=-1):
        self._check_closed()
        n = len(self._buf)
        if self._pos >= n:
            return b""
        end = n
        if size is not None and size >= 0 and self._pos + size < end:
            end = self._pos + size
        i = self._pos
        while i < end:
            if self._buf[i] == 10:
                i += 1
                break
            i += 1
        out = bytes(self._buf[self._pos:i])
        self._pos = i
        return out

    def write(self, b):
        self._check_closed()
        if isinstance(b, memoryview):
            chunk = bytearray(bytes(b))
        elif isinstance(b, bytearray):
            chunk = bytearray(b)
        elif isinstance(b, bytes):
            chunk = bytearray(b)
        else:
            raise TypeError("a bytes-like object is required")
        n = len(chunk)
        if n == 0:
            return 0
        cur_len = len(self._buf)
        if self._pos > cur_len:
            self._buf = self._buf + (b"\x00" * (self._pos - cur_len)) + chunk
        elif self._pos == cur_len:
            self._buf = self._buf + chunk
        else:
            self._buf = self._buf[:self._pos] + chunk + self._buf[self._pos + n:]
        self._pos += n
        return n

    def seek(self, offset, whence=0):
        self._check_closed()
        if whence == SEEK_SET:
            if offset < 0:
                raise ValueError("negative seek value")
            self._pos = offset
        elif whence == SEEK_CUR:
            nxt = self._pos + offset
            if nxt < 0:
                nxt = 0
            self._pos = nxt
        elif whence == SEEK_END:
            nxt = len(self._buf) + offset
            if nxt < 0:
                nxt = 0
            self._pos = nxt
        else:
            raise ValueError("invalid whence")
        return self._pos

    def tell(self):
        self._check_closed()
        return self._pos

    def truncate(self, size=None):
        self._check_closed()
        if size is None:
            size = self._pos
        if size < 0:
            raise ValueError("negative size value")
        if size < len(self._buf):
            self._buf = self._buf[:size]
        return size

    def close(self):
        self._closed = True
        self._buf = bytearray()


class StringIO(_TextIOBase):
    def __init__(self, initial_value="", newline="\n"):
        self._closed = False
        if initial_value is None:
            initial_value = ""
        if not isinstance(initial_value, str):
            raise TypeError("initial_value must be str or None")
        self._buf = initial_value
        self._pos = 0
        self._newline = newline

    @property
    def newlines(self):
        return None

    def readable(self):
        self._check_closed()
        return True

    def writable(self):
        self._check_closed()
        return True

    def seekable(self):
        self._check_closed()
        return True

    def getvalue(self):
        self._check_closed()
        return self._buf

    def read(self, size=-1):
        self._check_closed()
        if size is None or size < 0:
            out = self._buf[self._pos:]
            self._pos = len(self._buf)
            return out
        if self._pos >= len(self._buf):
            return ""
        end = self._pos + size
        if end > len(self._buf):
            end = len(self._buf)
        out = self._buf[self._pos:end]
        self._pos = end
        return out

    def readline(self, size=-1):
        self._check_closed()
        n = len(self._buf)
        if self._pos >= n:
            return ""
        end = n
        if size is not None and size >= 0 and self._pos + size < end:
            end = self._pos + size
        i = self._pos
        while i < end:
            ch = self._buf[i]
            if ch == "\n":
                i += 1
                break
            if ch == "\r":
                if i + 1 < end and self._buf[i + 1] == "\n":
                    i += 2
                else:
                    i += 1
                break
            i += 1
        out = self._buf[self._pos:i]
        self._pos = i
        return out

    def write(self, s):
        self._check_closed()
        if not isinstance(s, str):
            raise TypeError("string argument expected")
        n = len(s)
        if n == 0:
            return 0
        cur_len = len(self._buf)
        if self._pos > cur_len:
            self._buf = self._buf + ("\x00" * (self._pos - cur_len)) + s
        elif self._pos == cur_len:
            self._buf = self._buf + s
        else:
            self._buf = self._buf[:self._pos] + s + self._buf[self._pos + n:]
        self._pos += n
        return n

    def seek(self, offset, whence=0):
        self._check_closed()
        if whence == SEEK_SET:
            if offset < 0:
                raise ValueError("negative seek value")
            self._pos = offset
        elif whence == SEEK_CUR:
            if offset != 0:
                raise OSError("Can't do nonzero cur-relative seeks")
        elif whence == SEEK_END:
            if offset != 0:
                raise OSError("Can't do nonzero end-relative seeks")
            self._pos = len(self._buf)
        else:
            raise ValueError("invalid whence")
        return self._pos

    def tell(self):
        self._check_closed()
        return self._pos

    def truncate(self, size=None):
        self._check_closed()
        if size is None:
            size = self._pos
        if size < 0:
            raise ValueError("negative size value")
        if size < len(self._buf):
            self._buf = self._buf[:size]
        return size

    def close(self):
        self._closed = True
        self._buf = ""


class FileIO(_RawIOBase):
    def __init__(self, file, mode="r", closefd=True, opener=None):
        self._closed = False
        self._closefd = closefd
        self._mode = mode
        self._name = file
        parsed = _parse_mode(mode)
        reading = parsed[0]
        writing = parsed[1]
        creating = parsed[2]
        appending = parsed[3]
        updating = parsed[4]
        self._readable = reading or updating
        self._writable = writing or creating or appending or updating
        if isinstance(file, int):
            self._fd = file
        else:
            path = os.fspath(file)
            if updating:
                flags = posix.O_RDWR
            elif writing or creating or appending:
                flags = posix.O_WRONLY
            else:
                flags = posix.O_RDONLY
            if writing:
                flags = flags | posix.O_CREAT | posix.O_TRUNC
            elif creating:
                flags = flags | posix.O_CREAT | posix.O_EXCL
            elif appending:
                flags = flags | posix.O_CREAT | posix.O_APPEND
            self._fd = posix.open(path, flags, 0o666)
            self._name = path

    @property
    def name(self):
        return self._name

    @property
    def mode(self):
        return self._mode

    @property
    def closefd(self):
        return self._closefd

    def fileno(self):
        self._check_closed()
        return self._fd

    def isatty(self):
        self._check_closed()
        return posix.isatty(self._fd)

    def readable(self):
        self._check_closed()
        return self._readable

    def writable(self):
        self._check_closed()
        return self._writable

    def seekable(self):
        self._check_closed()
        return True

    def read(self, size=-1):
        self._check_closed()
        if not self._readable:
            raise UnsupportedOperation("File not open for reading")
        if size is None or size < 0:
            return self.readall()
        return posix.read(self._fd, size)

    def readall(self):
        self._check_closed()
        if not self._readable:
            raise UnsupportedOperation("File not open for reading")
        chunks = bytearray()
        while True:
            data = posix.read(self._fd, DEFAULT_BUFFER_SIZE)
            if not data:
                break
            chunks = chunks + data
        return bytes(chunks)

    def write(self, b):
        self._check_closed()
        if not self._writable:
            raise UnsupportedOperation("File not open for writing")
        return posix.write(self._fd, b)

    def seek(self, offset, whence=0):
        self._check_closed()
        return posix.lseek(self._fd, offset, whence)

    def tell(self):
        self._check_closed()
        return posix.lseek(self._fd, 0, SEEK_CUR)

    def truncate(self, size=None):
        self._check_closed()
        if not self._writable:
            raise UnsupportedOperation("File not open for writing")
        if size is None:
            size = self.tell()
        posix.ftruncate(self._fd, size)
        return size

    def flush(self):
        self._check_closed()

    def close(self):
        if not self._closed:
            self._closed = True
            if self._closefd:
                posix.close(self._fd)


class BufferedReader(_BufferedIOBase):
    def __init__(self, raw, buffer_size=DEFAULT_BUFFER_SIZE):
        self._raw = raw
        self._buffer_size = buffer_size
        self._buf = b""
        self._pos = 0
        self._closed = False
        self._detached = False

    @property
    def raw(self):
        return self._raw

    @property
    def name(self):
        return self._raw.name

    @property
    def mode(self):
        return self._raw.mode

    def fileno(self):
        self._check_closed()
        return self._raw.fileno()

    def isatty(self):
        self._check_closed()
        return self._raw.isatty()

    def readable(self):
        self._check_closed()
        return True

    def seekable(self):
        self._check_closed()
        return self._raw.seekable()

    def _fill(self):
        raw = self._raw
        data = raw.read(self._buffer_size)
        self._buf = data
        self._pos = 0
        return len(data)

    def peek(self, size=0):
        self._check_closed()
        if self._pos >= len(self._buf):
            self._fill()
        return self._buf[self._pos:]

    def read(self, size=-1):
        self._check_closed()
        if size is None or size < 0:
            out = bytearray(self._buf[self._pos:])
            self._buf = b""
            self._pos = 0
            raw = self._raw
            rest = raw.read(-1)
            if rest:
                out = out + rest
            return bytes(out)
        if size == 0:
            return b""
        out = bytearray()
        remaining = size
        while remaining > 0:
            avail = len(self._buf) - self._pos
            if avail == 0:
                if self._fill() == 0:
                    break
                avail = len(self._buf)
            take = avail if avail < remaining else remaining
            out = out + self._buf[self._pos:self._pos + take]
            self._pos += take
            remaining -= take
        return bytes(out)

    def read1(self, size=-1):
        self._check_closed()
        if self._pos < len(self._buf):
            avail = len(self._buf) - self._pos
            if size is None or size < 0 or size >= avail:
                out = self._buf[self._pos:]
                self._pos = len(self._buf)
                return out
            out = self._buf[self._pos:self._pos + size]
            self._pos += size
            return out
        raw = self._raw
        if size is None or size < 0:
            return raw.read(self._buffer_size)
        return raw.read(size)

    def readline(self, size=-1):
        self._check_closed()
        out = bytearray()
        limit = -1 if size is None else size
        while True:
            if limit >= 0 and len(out) >= limit:
                break
            if self._pos >= len(self._buf):
                if self._fill() == 0:
                    break
            b = self._buf[self._pos]
            self._pos += 1
            out = out + bytes([b])
            if b == 10:
                break
        return bytes(out)

    def seek(self, offset, whence=0):
        self._check_closed()
        if whence == SEEK_CUR:
            offset = offset - (len(self._buf) - self._pos)
        self._buf = b""
        self._pos = 0
        raw = self._raw
        return raw.seek(offset, whence)

    def tell(self):
        self._check_closed()
        raw = self._raw
        return raw.tell() - (len(self._buf) - self._pos)

    def flush(self):
        self._check_closed()

    def detach(self):
        self._check_closed()
        raw = self._raw
        self._detached = True
        self._closed = True
        self._buf = b""
        self._pos = 0
        return raw

    def close(self):
        if not self._closed:
            self._closed = True
            self._buf = b""
            self._pos = 0
            if not self._detached:
                raw = self._raw
                raw.close()


class BufferedWriter(_BufferedIOBase):
    def __init__(self, raw, buffer_size=DEFAULT_BUFFER_SIZE):
        self._raw = raw
        self._buffer_size = buffer_size
        self._buf = bytearray()
        self._closed = False
        self._detached = False

    @property
    def raw(self):
        return self._raw

    @property
    def name(self):
        return self._raw.name

    @property
    def mode(self):
        return self._raw.mode

    def fileno(self):
        self._check_closed()
        return self._raw.fileno()

    def isatty(self):
        self._check_closed()
        return self._raw.isatty()

    def writable(self):
        self._check_closed()
        return True

    def seekable(self):
        self._check_closed()
        return self._raw.seekable()

    def write(self, b):
        self._check_closed()
        if isinstance(b, memoryview):
            chunk = bytearray(bytes(b))
        elif isinstance(b, bytearray):
            chunk = bytearray(b)
        elif isinstance(b, bytes):
            chunk = bytearray(b)
        else:
            raise TypeError("a bytes-like object is required")
        n = len(chunk)
        self._buf = self._buf + chunk
        if len(self._buf) >= self._buffer_size:
            self.flush()
        return n

    def flush(self):
        self._check_closed()
        if len(self._buf) > 0:
            raw = self._raw
            raw.write(bytes(self._buf))
            self._buf = bytearray()
            raw.flush()

    def seek(self, offset, whence=0):
        self._check_closed()
        self.flush()
        raw = self._raw
        return raw.seek(offset, whence)

    def tell(self):
        self._check_closed()
        raw = self._raw
        return raw.tell() + len(self._buf)

    def truncate(self, size=None):
        self._check_closed()
        self.flush()
        raw = self._raw
        return raw.truncate(size)

    def detach(self):
        self._check_closed()
        self.flush()
        raw = self._raw
        self._detached = True
        self._closed = True
        return raw

    def close(self):
        if not self._closed:
            self.flush()
            self._closed = True
            if not self._detached:
                raw = self._raw
                raw.close()


class BufferedRandom(_BufferedIOBase):
    def __init__(self, raw, buffer_size=DEFAULT_BUFFER_SIZE):
        self._raw = raw
        self._buffer_size = buffer_size
        self._rbuf = b""
        self._rpos = 0
        self._wbuf = bytearray()
        self._closed = False
        self._detached = False

    @property
    def raw(self):
        return self._raw

    @property
    def name(self):
        return self._raw.name

    @property
    def mode(self):
        return self._raw.mode

    def fileno(self):
        self._check_closed()
        return self._raw.fileno()

    def isatty(self):
        self._check_closed()
        return self._raw.isatty()

    def readable(self):
        self._check_closed()
        return True

    def writable(self):
        self._check_closed()
        return True

    def seekable(self):
        self._check_closed()
        return self._raw.seekable()

    def _flush_write(self):
        if len(self._wbuf) > 0:
            raw = self._raw
            raw.write(bytes(self._wbuf))
            self._wbuf = bytearray()
            raw.flush()

    def _drop_read(self):
        if self._rpos < len(self._rbuf):
            raw = self._raw
            raw.seek(-(len(self._rbuf) - self._rpos), SEEK_CUR)
        self._rbuf = b""
        self._rpos = 0

    def read(self, size=-1):
        self._check_closed()
        self._flush_write()
        if size is None or size < 0:
            out = bytearray(self._rbuf[self._rpos:])
            self._rbuf = b""
            self._rpos = 0
            raw = self._raw
            rest = raw.read(-1)
            if rest:
                out = out + rest
            return bytes(out)
        out = bytearray()
        remaining = size
        raw = self._raw
        while remaining > 0:
            avail = len(self._rbuf) - self._rpos
            if avail == 0:
                self._rbuf = raw.read(self._buffer_size)
                self._rpos = 0
                avail = len(self._rbuf)
                if avail == 0:
                    break
            take = avail if avail < remaining else remaining
            out = out + self._rbuf[self._rpos:self._rpos + take]
            self._rpos += take
            remaining -= take
        return bytes(out)

    def readline(self, size=-1):
        self._check_closed()
        self._flush_write()
        out = bytearray()
        limit = -1 if size is None else size
        raw = self._raw
        while True:
            if limit >= 0 and len(out) >= limit:
                break
            if self._rpos >= len(self._rbuf):
                self._rbuf = raw.read(self._buffer_size)
                self._rpos = 0
                if len(self._rbuf) == 0:
                    break
            b = self._rbuf[self._rpos]
            self._rpos += 1
            out = out + bytes([b])
            if b == 10:
                break
        return bytes(out)

    def write(self, b):
        self._check_closed()
        self._drop_read()
        if isinstance(b, memoryview):
            chunk = bytearray(bytes(b))
        elif isinstance(b, bytearray):
            chunk = bytearray(b)
        elif isinstance(b, bytes):
            chunk = bytearray(b)
        else:
            raise TypeError("a bytes-like object is required")
        n = len(chunk)
        self._wbuf = self._wbuf + chunk
        if len(self._wbuf) >= self._buffer_size:
            self._flush_write()
        return n

    def flush(self):
        self._check_closed()
        self._flush_write()

    def seek(self, offset, whence=0):
        self._check_closed()
        self._flush_write()
        if whence == SEEK_CUR:
            offset = offset - (len(self._rbuf) - self._rpos)
        self._rbuf = b""
        self._rpos = 0
        raw = self._raw
        return raw.seek(offset, whence)

    def tell(self):
        self._check_closed()
        raw = self._raw
        return raw.tell() + len(self._wbuf) - (len(self._rbuf) - self._rpos)

    def truncate(self, size=None):
        self._check_closed()
        self._flush_write()
        self._drop_read()
        raw = self._raw
        return raw.truncate(size)

    def detach(self):
        self._check_closed()
        self._flush_write()
        raw = self._raw
        self._detached = True
        self._closed = True
        return raw

    def close(self):
        if not self._closed:
            self._flush_write()
            self._closed = True
            self._rbuf = b""
            self._rpos = 0
            if not self._detached:
                raw = self._raw
                raw.close()


class TextIOWrapper(_TextIOBase):
    def __init__(self, buffer, encoding=None, errors=None, newline=None, line_buffering=False, write_through=False):
        self._buffer = buffer
        self._encoding = _normalize_encoding(encoding)
        self._errors = "strict" if errors is None else errors
        self._newline = newline
        self._line_buffering = line_buffering
        self._write_through = write_through
        self._closed = False
        self._detached = False
        self._pending = ""

    @property
    def buffer(self):
        return self._buffer

    @property
    def encoding(self):
        return self._encoding

    @property
    def errors(self):
        return self._errors

    @property
    def newlines(self):
        return None

    @property
    def name(self):
        return self._buffer.name

    @property
    def mode(self):
        return self._buffer.mode

    def fileno(self):
        self._check_closed()
        return self._buffer.fileno()

    def isatty(self):
        self._check_closed()
        return self._buffer.isatty()

    def readable(self):
        self._check_closed()
        return self._buffer.readable()

    def writable(self):
        self._check_closed()
        return self._buffer.writable()

    def seekable(self):
        self._check_closed()
        return self._buffer.seekable()

    def _decode(self, data):
        text = _codecs.decode(data, self._encoding, self._errors)
        if self._newline is None:
            text = _translate_newlines(text)
        return text

    def _encode(self, s):
        if self._newline is not None and self._newline != "" and self._newline != "\n":
            s = _str_replace(s, "\n", self._newline)
        return _codecs.encode(s, self._encoding, self._errors)

    def read(self, size=-1):
        self._check_closed()
        buf = self._buffer
        if size is None or size < 0:
            raw = buf.read(-1)
            out = self._pending + self._decode(raw)
            self._pending = ""
            return out
        while len(self._pending) < size:
            raw = buf.read(DEFAULT_BUFFER_SIZE)
            if not raw:
                break
            self._pending = self._pending + self._decode(raw)
        out = self._pending[:size]
        self._pending = self._pending[size:]
        return out

    def readline(self, size=-1):
        self._check_closed()
        buf = self._buffer
        limit = -1 if size is None else size
        while True:
            n = len(self._pending)
            end = n if (limit < 0 or limit > n) else limit
            i = 0
            while i < end:
                ch = self._pending[i]
                if ch == "\n":
                    out = self._pending[:i + 1]
                    self._pending = self._pending[i + 1:]
                    return out
                if ch == "\r" and self._newline != "":
                    if i + 1 < end and self._pending[i + 1] == "\n":
                        out = self._pending[:i + 2]
                        self._pending = self._pending[i + 2:]
                    else:
                        out = self._pending[:i + 1]
                        self._pending = self._pending[i + 1:]
                    return out
                i += 1
            if limit >= 0 and len(self._pending) >= limit:
                out = self._pending[:limit]
                self._pending = self._pending[limit:]
                return out
            raw = buf.read(DEFAULT_BUFFER_SIZE)
            if not raw:
                out = self._pending
                self._pending = ""
                return out
            self._pending = self._pending + self._decode(raw)

    def write(self, s):
        self._check_closed()
        if not isinstance(s, str):
            raise TypeError("write() argument must be str")
        data = self._encode(s)
        buf = self._buffer
        buf.write(data)
        if self._write_through or (self._line_buffering and "\n" in s):
            buf.flush()
        return len(s)

    def flush(self):
        self._check_closed()
        buf = self._buffer
        buf.flush()

    def seek(self, offset, whence=0):
        self._check_closed()
        self._pending = ""
        buf = self._buffer
        return buf.seek(offset, whence)

    def tell(self):
        self._check_closed()
        buf = self._buffer
        if not self._pending:
            return buf.tell()
        return buf.tell() - len(self._encode(self._pending))

    def truncate(self, size=None):
        self._check_closed()
        self.flush()
        buf = self._buffer
        return buf.truncate(size)

    def detach(self):
        self._check_closed()
        self.flush()
        buf = self._buffer
        self._detached = True
        self._closed = True
        self._pending = ""
        return buf

    def close(self):
        if not self._closed:
            self.flush()
            self._closed = True
            self._pending = ""
            if not self._detached:
                buf = self._buffer
                buf.close()


def open(file, mode="r", buffering=-1, encoding=None, errors=None, newline=None, closefd=True, opener=None):
    parsed = _parse_mode(mode)
    reading = parsed[0]
    writing = parsed[1]
    creating = parsed[2]
    appending = parsed[3]
    updating = parsed[4]
    binary = parsed[5]
    raw_mode = ""
    if reading:
        raw_mode = "r"
    elif writing:
        raw_mode = "w"
    elif creating:
        raw_mode = "x"
    else:
        raw_mode = "a"
    if updating:
        raw_mode = raw_mode + "+"
    raw = FileIO(file, raw_mode + "b", closefd=closefd, opener=opener)
    if binary and buffering == 0:
        return raw
    buf_size = DEFAULT_BUFFER_SIZE if buffering <= 1 else buffering
    if updating:
        buf = BufferedRandom(raw, buf_size)
    elif reading:
        buf = BufferedReader(raw, buf_size)
    else:
        buf = BufferedWriter(raw, buf_size)
    if binary:
        return buf
    line_buf = buffering == 1
    return TextIOWrapper(buf, encoding=encoding, errors=errors, newline=newline, line_buffering=line_buf)
"#;

pub(crate) const IO_SRC: &str = r#"
from _io import (
    DEFAULT_BUFFER_SIZE,
    SEEK_SET,
    SEEK_CUR,
    SEEK_END,
    UnsupportedOperation,
    BlockingIOError,
    _IOBase,
    _RawIOBase,
    _BufferedIOBase,
    _TextIOBase,
    FileIO,
    BufferedReader,
    BufferedWriter,
    BufferedRandom,
    TextIOWrapper,
    BytesIO,
    StringIO,
    open,
)

IOBase = _IOBase
RawIOBase = _RawIOBase
BufferedIOBase = _BufferedIOBase
TextIOBase = _TextIOBase
"#;

const MMAP_SRC: &str = r#"import _mmap

PROT_READ = _mmap.PROT_READ
PROT_WRITE = _mmap.PROT_WRITE
PROT_EXEC = _mmap.PROT_EXEC
PROT_NONE = _mmap.PROT_NONE
MAP_SHARED = _mmap.MAP_SHARED
MAP_PRIVATE = _mmap.MAP_PRIVATE
MAP_ANONYMOUS = _mmap.MAP_ANONYMOUS
MAP_ANON = _mmap.MAP_ANON
MAP_POPULATE = _mmap.MAP_POPULATE
PAGESIZE = _mmap.PAGESIZE
ALLOCATIONGRANULARITY = _mmap.ALLOCATIONGRANULARITY
ACCESS_DEFAULT = _mmap.ACCESS_DEFAULT
ACCESS_READ = _mmap.ACCESS_READ
ACCESS_WRITE = _mmap.ACCESS_WRITE
ACCESS_COPY = _mmap.ACCESS_COPY

error = OSError


def _slice_bounds(key, n):
    step = key.step
    if step is None:
        step = 1
    if step == 0:
        raise ValueError("slice step cannot be zero")
    start = key.start
    stop = key.stop
    if step > 0:
        if start is None:
            start = 0
        elif start < 0:
            start += n
            if start < 0:
                start = 0
        elif start > n:
            start = n
        if stop is None:
            stop = n
        elif stop < 0:
            stop += n
            if stop < 0:
                stop = 0
        elif stop > n:
            stop = n
    else:
        if start is None:
            start = n - 1
        elif start < 0:
            start += n
            if start < -1:
                start = -1
        elif start >= n:
            start = n - 1
        if stop is None:
            stop = -1
        elif stop < 0:
            stop += n
            if stop < -1:
                stop = -1
        elif stop >= n:
            stop = n - 1
    return start, stop, step


class mmap:
    def __init__(self, fileno, length, flags=None, prot=None, access=None, offset=0):
        if flags is None:
            flags = MAP_SHARED
        if prot is None:
            prot = PROT_READ | PROT_WRITE
        if access is None:
            access = ACCESS_DEFAULT
        if length < 0:
            raise ValueError("memory mapped length must be positive")
        if offset < 0:
            raise ValueError("memory mapped offset must be positive")
        try:
            self._handle = _mmap.open(fileno, length, flags, prot, access, offset)
        except OSError:
            if length == 0 and fileno >= 0:
                raise ValueError("cannot mmap an empty file")
            raise
        self._pos = 0

    def _check_open(self):
        if _mmap.is_closed(self._handle):
            raise ValueError("mmap closed or invalid")

    @property
    def closed(self):
        return _mmap.is_closed(self._handle)

    def close(self):
        _mmap.close(self._handle)

    def __enter__(self):
        self._check_open()
        return self

    def __exit__(self, exc_type, exc, tb):
        self.close()
        return False

    def __len__(self):
        self._check_open()
        return _mmap.length(self._handle)

    def size(self):
        self._check_open()
        return _mmap.size(self._handle)

    def tell(self):
        self._check_open()
        return self._pos

    def seek(self, pos, whence=0):
        self._check_open()
        n = _mmap.length(self._handle)
        if whence == 0:
            target = pos
        elif whence == 1:
            target = self._pos + pos
        elif whence == 2:
            target = n + pos
        else:
            raise ValueError("unknown seek type")
        if target < 0 or target > n:
            raise ValueError("seek out of range")
        self._pos = target

    def read(self, n=-1):
        self._check_open()
        if n is None:
            n = -1
        data = _mmap.read(self._handle, self._pos, n)
        self._pos += len(data)
        return data

    def read_byte(self):
        self._check_open()
        n = _mmap.length(self._handle)
        if self._pos >= n:
            raise ValueError("read byte out of range")
        val = _mmap.get_byte(self._handle, self._pos)
        self._pos += 1
        return val

    def readline(self):
        self._check_open()
        n = _mmap.length(self._handle)
        if self._pos >= n:
            return b""
        nl = _mmap.find(self._handle, b"\n", self._pos, n, 0)
        if nl < 0:
            end = n
        else:
            end = nl + 1
        data = _mmap.read(self._handle, self._pos, end - self._pos)
        self._pos = end
        return data

    def write(self, data):
        self._check_open()
        n = _mmap.length(self._handle)
        if self._pos + len(data) > n:
            raise ValueError("data out of range")
        written = _mmap.write(self._handle, self._pos, data)
        self._pos += written
        return written

    def write_byte(self, byte):
        self._check_open()
        n = _mmap.length(self._handle)
        if self._pos >= n:
            raise ValueError("write byte out of range")
        _mmap.set_byte(self._handle, self._pos, byte)
        self._pos += 1

    def flush(self, offset=0, size=None):
        self._check_open()
        if size is None:
            size = -1
        _mmap.flush(self._handle, offset, size)

    def resize(self, newsize):
        self._check_open()
        if newsize <= 0:
            raise ValueError("new size out of range")
        _mmap.resize(self._handle, newsize)
        if self._pos > newsize:
            self._pos = newsize

    def find(self, sub, start=None, end=None):
        self._check_open()
        if start is None:
            start = self._pos
        if end is None:
            end = -1
        return _mmap.find(self._handle, sub, start, end, 0)

    def rfind(self, sub, start=None, end=None):
        self._check_open()
        if start is None:
            start = self._pos
        if end is None:
            end = -1
        return _mmap.find(self._handle, sub, start, end, 1)

    def move(self, dest, src, count):
        self._check_open()
        _mmap.move(self._handle, dest, src, count)

    def __getitem__(self, key):
        self._check_open()
        n = _mmap.length(self._handle)
        if isinstance(key, slice):
            start, stop, step = _slice_bounds(key, n)
            if step == 1:
                if stop <= start:
                    return b""
                return _mmap.read(self._handle, start, stop - start)
            out = bytearray()
            i = start
            if step > 0:
                while i < stop:
                    out.append(_mmap.get_byte(self._handle, i))
                    i += step
            else:
                while i > stop:
                    out.append(_mmap.get_byte(self._handle, i))
                    i += step
            return bytes(out)
        if key < -n or key >= n:
            raise IndexError("mmap index out of range")
        return _mmap.get_byte(self._handle, key)

    def __setitem__(self, key, value):
        self._check_open()
        n = _mmap.length(self._handle)
        if isinstance(key, slice):
            start, stop, step = _slice_bounds(key, n)
            if step == 1:
                span = stop - start
                if span < 0:
                    span = 0
                if len(value) != span:
                    raise ValueError("mmap slice assignment is wrong size")
                if span > 0:
                    _mmap.write(self._handle, start, value)
                return
            idxs = []
            i = start
            if step > 0:
                while i < stop:
                    idxs.append(i)
                    i += step
            else:
                while i > stop:
                    idxs.append(i)
                    i += step
            if len(value) != len(idxs):
                raise ValueError("mmap slice assignment is wrong size")
            for k in range(len(idxs)):
                _mmap.set_byte(self._handle, idxs[k], value[k])
            return
        if key < -n or key >= n:
            raise IndexError("mmap index out of range")
        _mmap.set_byte(self._handle, key, value)

    def __iter__(self):
        self._check_open()
        n = _mmap.length(self._handle)
        i = 0
        while i < n:
            yield _mmap.read(self._handle, i, 1)
            i += 1
"#;

pub(crate) const STRUCT_SRC: &str = r#"import _struct

class error(Exception):
    pass


def _unwrap(pair):
    val = pair[0]
    err = pair[1]
    if err is not None:
        raise error(err)
    return val


def calcsize(fmt):
    return _unwrap(_struct.calcsize(fmt))


def pack(fmt, *values):
    return _unwrap(_struct.pack(fmt, values))


def pack_into(fmt, buffer, offset, *values):
    return _unwrap(_struct.pack_into(fmt, buffer, offset, values))


def unpack(fmt, buffer):
    return _unwrap(_struct.unpack_from(fmt, buffer, 0, 1))


def unpack_from(fmt, buffer, offset=0):
    return _unwrap(_struct.unpack_from(fmt, buffer, offset, 0))


def iter_unpack(fmt, buffer):
    rows = _unwrap(_struct.iter_unpack(fmt, buffer))
    for row in rows:
        yield row


def _clearcache():
    return None


class Struct:
    def __init__(self, fmt):
        self.format = fmt
        self.size = calcsize(fmt)

    def pack(self, *values):
        return pack(self.format, *values)

    def pack_into(self, buffer, offset, *values):
        return pack_into(self.format, buffer, offset, *values)

    def unpack(self, buffer):
        return unpack(self.format, buffer)

    def unpack_from(self, buffer, offset=0):
        return unpack_from(self.format, buffer, offset)

    def iter_unpack(self, buffer):
        return iter_unpack(self.format, buffer)
"#;

pub(crate) const BINASCII_SRC: &str = r#"class Error(ValueError):
    pass


class Incomplete(Exception):
    pass


_HEX = b"0123456789abcdef"
_B64 = b"ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"


def _as_bytes(data):
    if isinstance(data, bytes):
        return data
    if isinstance(data, bytearray):
        return bytes(data)
    if isinstance(data, memoryview):
        return data.tobytes()
    raise TypeError("a bytes-like object is required")


def _hex_val(code):
    if 48 <= code <= 57:
        return code - 48
    if 65 <= code <= 70:
        return code - 55
    if 97 <= code <= 102:
        return code - 87
    return -1


def hexlify(data, sep=None, bytes_per_sep=1):
    raw = _as_bytes(data)
    if sep is None or len(raw) == 0:
        out = bytearray()
        for b in raw:
            out.append(_HEX[(b >> 4) & 0xF])
            out.append(_HEX[b & 0xF])
        return bytes(out)
    if isinstance(sep, str):
        if len(sep) != 1:
            raise ValueError("sep must be length 1.")
        sep_b = ord(sep)
        if sep_b >= 128:
            raise ValueError("sep must be ASCII.")
    else:
        sb = _as_bytes(sep)
        if len(sb) != 1:
            raise ValueError("sep must be length 1.")
        sep_b = sb[0]
    if bytes_per_sep == 0:
        return hexlify(raw)
    n = len(raw)
    out = bytearray()
    if bytes_per_sep > 0:
        step = bytes_per_sep
        for i in range(n):
            if i > 0 and ((n - i) % step) == 0:
                out.append(sep_b)
            b = raw[i]
            out.append(_HEX[(b >> 4) & 0xF])
            out.append(_HEX[b & 0xF])
    else:
        step = -bytes_per_sep
        for i in range(n):
            if i > 0 and (i % step) == 0:
                out.append(sep_b)
            b = raw[i]
            out.append(_HEX[(b >> 4) & 0xF])
            out.append(_HEX[b & 0xF])
    return bytes(out)


b2a_hex = hexlify


def _ascii_bytes(text):
    out = bytearray()
    for ch in text:
        code = ord(ch)
        if code >= 128:
            raise Error("string argument should contain only ASCII characters")
        out.append(code)
    return bytes(out)


def unhexlify(hexstr):
    if isinstance(hexstr, str):
        raw = _ascii_bytes(hexstr)
    else:
        raw = _as_bytes(hexstr)
    n = len(raw)
    if n % 2 != 0:
        raise Error("Odd-length string")
    out = bytearray()
    i = 0
    while i < n:
        hi = _hex_val(raw[i])
        lo = _hex_val(raw[i + 1])
        if hi < 0 or lo < 0:
            raise Error("Non-hexadecimal digit found")
        out.append((hi << 4) | lo)
        i += 2
    return bytes(out)


a2b_hex = unhexlify


def b2a_base64(data, newline=True):
    raw = _as_bytes(data)
    n = len(raw)
    out = bytearray()
    i = 0
    while i < n:
        b0 = raw[i]
        has1 = i + 1 < n
        has2 = i + 2 < n
        b1 = raw[i + 1] if has1 else 0
        b2 = raw[i + 2] if has2 else 0
        out.append(_B64[(b0 >> 2) & 0x3F])
        out.append(_B64[((b0 & 0x03) << 4) | ((b1 >> 4) & 0x0F)])
        if has1:
            out.append(_B64[((b1 & 0x0F) << 2) | ((b2 >> 6) & 0x03)])
        else:
            out.append(61)
        if has2:
            out.append(_B64[b2 & 0x3F])
        else:
            out.append(61)
        i += 3
    if newline:
        out.append(10)
    return bytes(out)


def _b64_val(code):
    if 65 <= code <= 90:
        return code - 65
    if 97 <= code <= 122:
        return code - 71
    if 48 <= code <= 57:
        return code + 4
    if code == 43:
        return 62
    if code == 47:
        return 63
    return -1


def a2b_base64(data, strict_mode=False):
    if isinstance(data, str):
        raw = _ascii_bytes(data)
    else:
        raw = _as_bytes(data)
    vals = []
    pads = 0
    seen_pad = False
    for b in raw:
        if b == 61:
            if strict_mode and len(vals) == 0:
                raise Error("Leading padding not allowed")
            seen_pad = True
            pads += 1
            vals.append(-2)
            continue
        v = _b64_val(b)
        if v >= 0:
            if seen_pad:
                if strict_mode:
                    raise Error("Discontinuous padding not allowed")
                break
            vals.append(v)
        elif strict_mode:
            raise Error("Only base64 data is allowed")
    n = len(vals)
    if n == 0:
        return b""
    # Trim trailing incomplete groups if non-strict
    if n % 4 != 0:
        if strict_mode:
            raise Error("Incorrect padding")
        n = (n // 4) * 4
        if n == 0:
            raise Error("Incorrect padding")
    out = bytearray()
    i = 0
    while i < n:
        c0 = vals[i]
        c1 = vals[i + 1]
        c2 = vals[i + 2]
        c3 = vals[i + 3]
        if c0 < 0 or c1 < 0:
            raise Error("Invalid base64-encoded string")
        out.append(((c0 << 2) | (c1 >> 4)) & 0xFF)
        if c2 >= 0:
            out.append((((c1 & 0x0F) << 4) | (c2 >> 2)) & 0xFF)
            if c3 >= 0:
                out.append((((c2 & 0x03) << 6) | c3) & 0xFF)
        elif c3 >= 0:
            raise Error("Invalid base64-encoded string")
        i += 4
    return bytes(out)


def crc32(data, value=0):
    raw = _as_bytes(data)
    crc = (value ^ 0xFFFFFFFF) & 0xFFFFFFFF
    for b in raw:
        crc = crc ^ b
        for _ in range(8):
            if crc & 1:
                crc = (crc >> 1) ^ 0xEDB88320
            else:
                crc = crc >> 1
    return (crc ^ 0xFFFFFFFF) & 0xFFFFFFFF


def b2a_uu(data, backtick=False):
    raw = _as_bytes(data)
    n = len(raw)
    if n > 45:
        raise ValueError("At most 45 bytes at once")
    out = bytearray()
    zero = 96 if backtick else 32
    out.append(zero if n == 0 else (n + 32))
    i = 0
    while i < n:
        b0 = raw[i]
        b1 = raw[i + 1] if i + 1 < n else 0
        b2 = raw[i + 2] if i + 2 < n else 0
        c0 = (b0 >> 2) & 0x3F
        c1 = ((b0 << 4) | (b1 >> 4)) & 0x3F
        c2 = ((b1 << 2) | (b2 >> 6)) & 0x3F
        c3 = b2 & 0x3F
        out.append(zero if c0 == 0 else (c0 + 32))
        out.append(zero if c1 == 0 else (c1 + 32))
        out.append(zero if c2 == 0 else (c2 + 32))
        out.append(zero if c3 == 0 else (c3 + 32))
        i += 3
    out.append(10)
    return bytes(out)


def a2b_uu(data):
    if isinstance(data, str):
        raw = _ascii_bytes(data)
    else:
        raw = _as_bytes(data)
    if len(raw) == 0:
        return b""
    length = (raw[0] - 32) & 0x3F
    out = bytearray()
    i = 1
    n = len(raw)
    while len(out) < length and i < n:
        c0 = (raw[i] - 32) & 0x3F if i < n else 0
        c1 = (raw[i + 1] - 32) & 0x3F if i + 1 < n else 0
        c2 = (raw[i + 2] - 32) & 0x3F if i + 2 < n else 0
        c3 = (raw[i + 3] - 32) & 0x3F if i + 3 < n else 0
        out.append(((c0 << 2) | (c1 >> 4)) & 0xFF)
        if len(out) < length:
            out.append(((c1 << 4) | (c2 >> 2)) & 0xFF)
        if len(out) < length:
            out.append(((c2 << 6) | c3) & 0xFF)
        i += 4
    return bytes(out)
"#;

pub(crate) const CODECS_SRC: &str = r#"import _codecs
from _codecs import (
    register,
    unregister,
    register_error,
    lookup_error,
    utf_8_encode,
    utf_8_decode,
    ascii_encode,
    ascii_decode,
    latin_1_encode,
    latin_1_decode,
    encode,
    decode,
)
import io

BOM_UTF8 = bytes([0xEF, 0xBB, 0xBF])
BOM_UTF16_LE = bytes([0xFF, 0xFE])
BOM_UTF16_BE = bytes([0xFE, 0xFF])
BOM_UTF32_LE = bytes([0xFF, 0xFE, 0x00, 0x00])
BOM_UTF32_BE = bytes([0x00, 0x00, 0xFE, 0xFF])
BOM_LE = BOM_UTF16_LE
BOM_BE = BOM_UTF16_BE
BOM = BOM_UTF16_LE
BOM_UTF16 = BOM_UTF16_LE
BOM_UTF32 = BOM_UTF32_LE


class CodecInfo:
    def __init__(self, encode_fn, decode_fn, streamreader=None, streamwriter=None,
                 incrementalencoder=None, incrementaldecoder=None, name=None):
        self.encode = encode_fn
        self.decode = decode_fn
        self.streamreader = streamreader
        self.streamwriter = streamwriter
        self.incrementalencoder = incrementalencoder
        self.incrementaldecoder = incrementaldecoder
        self.name = name


class Codec:
    def encode(self, input_val, errors="strict"):
        raise NotImplementedError

    def decode(self, input_val, errors="strict"):
        raise NotImplementedError


class IncrementalEncoder:
    def __init__(self, errors="strict"):
        self.errors = errors

    def encode(self, input_val, final=False):
        raise NotImplementedError

    def reset(self):
        return None


class IncrementalDecoder:
    def __init__(self, errors="strict"):
        self.errors = errors

    def decode(self, input_val, final=False):
        raise NotImplementedError

    def reset(self):
        return None


def _norm(encoding):
    return _codecs._normalize_encoding(encoding)


def lookup(encoding):
    norm = _norm(encoding)
    if norm == "utf_8" or norm == "utf8" or norm == "u8":
        return CodecInfo(utf_8_encode, utf_8_decode, name="utf-8")
    if norm == "ascii" or norm == "us_ascii":
        return CodecInfo(ascii_encode, ascii_decode, name="ascii")
    if norm == "latin_1" or norm == "latin1" or norm == "iso8859_1" or norm == "iso_8859_1":
        return CodecInfo(latin_1_encode, latin_1_decode, name="iso8859-1")
    return _codecs.lookup(encoding)


def getencoder(encoding):
    return lookup(encoding).encode


def getdecoder(encoding):
    return lookup(encoding).decode


def open(filename, mode="r", encoding=None, errors="strict", buffering=-1):
    if encoding is None:
        return io.open(filename, mode=mode, buffering=buffering)
    if "b" not in mode:
        return io.open(filename, mode=mode, buffering=buffering, encoding=encoding, errors=errors)
    return io.open(filename, mode=mode, buffering=buffering)
"#;

pub(crate) const ARRAY_SRC: &str = r#"import _struct

typecodes = "bBuhHiIlLqQfd"


def _fmt_for(code):
    if code == "u":
        return "=I"
    if code == "w":
        return "=I"
    return "=" + code


def _calc_itemsize(code):
    pair = _struct.calcsize(_fmt_for(code))
    if pair[1] is not None:
        raise ValueError("bad typecode (must be b, B, u, h, H, i, I, l, L, q, Q, f or d)")
    return pair[0]


def _check_typecode(code):
    if not isinstance(code, str) or len(code) != 1 or code not in typecodes:
        raise ValueError("bad typecode (must be b, B, u, h, H, i, I, l, L, q, Q, f or d)")


def _coerce_elem(code, val):
    if code == "u" or code == "w":
        if not isinstance(val, str) or len(val) != 1:
            raise TypeError("array item must be a unicode character")
        return val
    if code == "f" or code == "d":
        return float(val)
    return int(val)


def _pack_one(code, val):
    if code == "u" or code == "w":
        pair = _struct.pack("=I", (ord(val),))
    else:
        pair = _struct.pack(_fmt_for(code), (val,))
    if pair[1] is not None:
        raise OverflowError(pair[1])
    return pair[0]


def _unpack_all(code, raw):
    pair = _struct.iter_unpack(_fmt_for(code), raw)
    if pair[1] is not None:
        raise ValueError(pair[1])
    rows = pair[0]
    out = []
    if code == "u" or code == "w":
        for row in rows:
            out.append(chr(row[0]))
    else:
        for row in rows:
            out.append(row[0])
    return out


class array:
    def __init__(self, typecode, initializer=None):
        _check_typecode(typecode)
        self.typecode = typecode
        self.itemsize = _calc_itemsize(typecode)
        self._data = []
        if initializer is not None:
            if isinstance(initializer, bytes) or isinstance(initializer, bytearray):
                self.frombytes(initializer)
            elif isinstance(initializer, str) and (typecode == "u" or typecode == "w"):
                for ch in initializer:
                    self._data.append(ch)
            else:
                self.extend(initializer)

    def append(self, x):
        v = _coerce_elem(self.typecode, x)
        _pack_one(self.typecode, v)
        self._data.append(v)

    def extend(self, iterable):
        for x in iterable:
            self.append(x)

    def fromlist(self, lst):
        for x in lst:
            self.append(x)

    def tolist(self):
        return list(self._data)

    def frombytes(self, raw):
        if not isinstance(raw, bytes) and not isinstance(raw, bytearray):
            raise TypeError("a bytes-like object is required")
        if len(raw) % self.itemsize != 0:
            raise ValueError("bytes length not a multiple of item size")
        self._data.extend(_unpack_all(self.typecode, raw))

    def tobytes(self):
        out = bytearray()
        for v in self._data:
            out.extend(_pack_one(self.typecode, v))
        return bytes(out)

    def byteswap(self):
        sz = self.itemsize
        if sz <= 1:
            return None
        raw = bytearray(self.tobytes())
        n = len(raw)
        i = 0
        while i < n:
            lo = i
            hi = i + sz - 1
            while lo < hi:
                tmp = raw[lo]
                raw[lo] = raw[hi]
                raw[hi] = tmp
                lo += 1
                hi -= 1
            i += sz
        self._data = _unpack_all(self.typecode, bytes(raw))

    def insert(self, i, x):
        v = _coerce_elem(self.typecode, x)
        _pack_one(self.typecode, v)
        self._data.insert(i, v)

    def pop(self, i=-1):
        return self._data.pop(i)

    def remove(self, x):
        self._data.remove(x)

    def reverse(self):
        self._data.reverse()

    def index(self, x):
        return self._data.index(x)

    def count(self, x):
        return self._data.count(x)

    def buffer_info(self):
        return (id(self._data), len(self._data))

    def __len__(self):
        return len(self._data)

    def __getitem__(self, key):
        if isinstance(key, slice):
            return array(self.typecode, self._data[key])
        return self._data[key]

    def __setitem__(self, key, value):
        if isinstance(key, slice):
            if isinstance(value, array):
                if value.typecode != self.typecode:
                    raise TypeError("bad argument type for built-in operation")
                self._data[key] = list(value._data)
            else:
                items = []
                for x in value:
                    v = _coerce_elem(self.typecode, x)
                    _pack_one(self.typecode, v)
                    items.append(v)
                self._data[key] = items
            return
        v = _coerce_elem(self.typecode, value)
        _pack_one(self.typecode, v)
        self._data[key] = v

    def __iter__(self):
        for v in self._data:
            yield v

    def __contains__(self, item):
        return item in self._data

    def __eq__(self, other):
        if isinstance(other, array):
            return self._data == other._data
        return False

    def __add__(self, other):
        if not isinstance(other, array) or other.typecode != self.typecode:
            raise TypeError("can only append array of same typecode")
        return array(self.typecode, self._data + other._data)

    def __mul__(self, n):
        return array(self.typecode, self._data * n)

    def __repr__(self):
        if len(self._data) == 0:
            return "array('" + self.typecode + "')"
        if self.typecode == "u" or self.typecode == "w":
            return "array('" + self.typecode + "', " + repr("".join(self._data)) + ")"
        return "array('" + self.typecode + "', " + repr(self._data) + ")"


ArrayType = array
"#;

pub(crate) const _DATETIME_SRC: &str = r#"import time as _time

MINYEAR = 1
MAXYEAR = 9999

_DAYS_IN_MONTH = (0, 31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31)
_DAYS_BEFORE_MONTH = (0, 0, 31, 59, 90, 120, 151, 181, 212, 243, 273, 304, 334)
_EPOCH_ORD = 719163


def _is_leap(year):
    return (year % 4 == 0 and year % 100 != 0) or (year % 400 == 0)


def _days_in_month(year, month):
    if month == 2 and _is_leap(year):
        return 29
    return _DAYS_IN_MONTH[month]


def _ymd2ord(year, month, day):
    if year < MINYEAR or year > MAXYEAR:
        raise ValueError("year is out of range")
    if month < 1 or month > 12:
        raise ValueError("month must be in 1..12")
    dim = _days_in_month(year, month)
    if day < 1 or day > dim:
        raise ValueError("day is out of range for month")
    y = year - 1
    dbm = _DAYS_BEFORE_MONTH[month]
    if month > 2 and _is_leap(year):
        dbm += 1
    return y * 365 + y // 4 - y // 100 + y // 400 + dbm + day


def _ord2ymd(n):
    # Howard Hinnant's civil_from_days shifted from Unix epoch (1970-01-01 = 719163).
    z = n - _EPOCH_ORD + 719468
    if z >= 0:
        era = z // 146097
    else:
        era = (z - 146096) // 146097
    doe = z - era * 146097
    yoe = (doe - doe // 1460 + doe // 36524 - doe // 146096) // 365
    y = yoe + era * 400
    doy = doe - (365 * yoe + yoe // 4 - yoe // 100)
    mp = (5 * doy + 2) // 153
    d = doy - (153 * mp + 2) // 5 + 1
    if mp < 10:
        m = mp + 3
    else:
        m = mp - 9
    if m <= 2:
        y += 1
    return (int(y), int(m), int(d))


def _pad2(n):
    s = str(int(n))
    if len(s) < 2:
        return "0" + s
    return s


def _pad4(n):
    s = str(int(n))
    while len(s) < 4:
        s = "0" + s
    return s


def _pad6(n):
    s = str(int(n))
    while len(s) < 6:
        s = "0" + s
    return s


def _parse_int(s):
    if len(s) == 0:
        raise ValueError("Invalid isoformat string")
    for ch in s:
        o = ord(ch)
        if o < 48 or o > 57:
            raise ValueError("Invalid isoformat string")
    return int(s)


def _format_dt(fmt, year, month, day, hour, minute, second, microsecond):
    out = []
    i = 0
    n = len(fmt)
    while i < n:
        ch = fmt[i]
        if ch == "%" and i + 1 < n:
            code = fmt[i + 1]
            i += 2
            if code == "Y":
                out.append(_pad4(year))
            elif code == "m":
                out.append(_pad2(month))
            elif code == "d":
                out.append(_pad2(day))
            elif code == "H":
                out.append(_pad2(hour))
            elif code == "M":
                out.append(_pad2(minute))
            elif code == "S":
                out.append(_pad2(second))
            elif code == "f":
                out.append(_pad6(microsecond))
            elif code == "%":
                out.append("%")
            else:
                out.append("%" + code)
        else:
            out.append(ch)
            i += 1
    return "".join(out)


class timedelta:
    def __init__(self, days=0, seconds=0, microseconds=0,
                 milliseconds=0, minutes=0, hours=0, weeks=0):
        total_us = int(microseconds) + int(milliseconds) * 1000
        total_s = int(seconds) + int(minutes) * 60 + int(hours) * 3600
        total_d = int(days) + int(weeks) * 7
        total_us += total_s * 1000000
        extra_s = total_us // 1000000
        us = total_us - extra_s * 1000000
        extra_d = extra_s // 86400
        sec = extra_s - extra_d * 86400
        d = total_d + extra_d
        self.days = d
        self.seconds = sec
        self.microseconds = us

    def _total_us(self):
        return (self.days * 86400 + self.seconds) * 1000000 + self.microseconds

    def total_seconds(self):
        return self.days * 86400.0 + self.seconds + self.microseconds / 1000000.0

    def __add__(self, other):
        if isinstance(other, timedelta):
            return timedelta(
                days=self.days + other.days,
                seconds=self.seconds + other.seconds,
                microseconds=self.microseconds + other.microseconds,
            )
        return NotImplemented

    def __sub__(self, other):
        if isinstance(other, timedelta):
            return timedelta(
                days=self.days - other.days,
                seconds=self.seconds - other.seconds,
                microseconds=self.microseconds - other.microseconds,
            )
        return NotImplemented

    def __neg__(self):
        return timedelta(days=-self.days, seconds=-self.seconds, microseconds=-self.microseconds)

    def __pos__(self):
        return self

    def __abs__(self):
        if self.days < 0:
            return -self
        return self

    def __mul__(self, other):
        if isinstance(other, int):
            return timedelta(
                days=self.days * other,
                seconds=self.seconds * other,
                microseconds=self.microseconds * other,
            )
        return NotImplemented

    def __eq__(self, other):
        if isinstance(other, timedelta):
            return (self.days == other.days and
                    self.seconds == other.seconds and
                    self.microseconds == other.microseconds)
        return False

    def __lt__(self, other):
        if isinstance(other, timedelta):
            return self._total_us() < other._total_us()
        return NotImplemented

    def __le__(self, other):
        if isinstance(other, timedelta):
            return self._total_us() <= other._total_us()
        return NotImplemented

    def __gt__(self, other):
        if isinstance(other, timedelta):
            return self._total_us() > other._total_us()
        return NotImplemented

    def __ge__(self, other):
        if isinstance(other, timedelta):
            return self._total_us() >= other._total_us()
        return NotImplemented

    def __hash__(self):
        return hash((self.days, self.seconds, self.microseconds))

    def __str__(self):
        hh = self.seconds // 3600
        mm = (self.seconds // 60) % 60
        ss = self.seconds % 60
        s = str(hh) + ":" + _pad2(mm) + ":" + _pad2(ss)
        if self.microseconds:
            s = s + "." + _pad6(self.microseconds)
        if self.days:
            plural = "day" if abs(self.days) == 1 else "days"
            return str(self.days) + " " + plural + ", " + s
        return s

    def __repr__(self):
        args = []
        if self.days:
            args.append("days=" + str(self.days))
        if self.seconds:
            args.append("seconds=" + str(self.seconds))
        if self.microseconds:
            args.append("microseconds=" + str(self.microseconds))
        if not args:
            args.append("0")
        return "datetime.timedelta(" + ", ".join(args) + ")"


class tzinfo:
    def utcoffset(self, dt):
        raise NotImplementedError

    def dst(self, dt):
        raise NotImplementedError

    def tzname(self, dt):
        raise NotImplementedError


class timezone(tzinfo):
    def __init__(self, offset, name=None):
        if not isinstance(offset, timedelta):
            raise TypeError("offset must be a timedelta")
        self._offset = offset
        self._name = name

    def utcoffset(self, dt):
        return self._offset

    def dst(self, dt):
        return None

    def tzname(self, dt):
        if self._name is not None:
            return self._name
        if self._offset.days == 0 and self._offset.seconds == 0 and self._offset.microseconds == 0:
            return "UTC"
        total = self._offset.days * 86400 + self._offset.seconds
        sign = "+" if total >= 0 else "-"
        if total < 0:
            total = -total
        hh = total // 3600
        mm = (total // 60) % 60
        return "UTC" + sign + _pad2(hh) + ":" + _pad2(mm)

    def __eq__(self, other):
        if isinstance(other, timezone):
            return self._offset == other._offset
        return False

    def __hash__(self):
        return hash(self._offset)

    def __repr__(self):
        if self._offset.days == 0 and self._offset.seconds == 0 and self._offset.microseconds == 0 and self._name is None:
            return "datetime.timezone.utc"
        return "datetime.timezone(" + repr(self._offset) + ")"


UTC = timezone(timedelta(0))


def _ts_to_ymdhmsu(ts):
    sec = int(ts)
    us = int(round((ts - sec) * 1000000.0))
    if ts < 0 and ts != sec:
        sec -= 1
        us = int(round((ts - sec) * 1000000.0))
    if us >= 1000000:
        sec += 1
        us -= 1000000
    days = sec // 86400
    rem = sec - days * 86400
    hh = rem // 3600
    mm = (rem // 60) % 60
    ss = rem % 60
    ymd = _ord2ymd(_EPOCH_ORD + days)
    return (ymd[0], ymd[1], ymd[2], int(hh), int(mm), int(ss), int(us))


class date:
    def __init__(self, year, month, day):
        _ymd2ord(year, month, day)
        self.year = int(year)
        self.month = int(month)
        self.day = int(day)

    @classmethod
    def today(cls):
        p = _ts_to_ymdhmsu(_time.time())
        return cls(p[0], p[1], p[2])

    @classmethod
    def fromtimestamp(cls, ts):
        p = _ts_to_ymdhmsu(ts)
        return cls(p[0], p[1], p[2])

    @classmethod
    def fromordinal(cls, n):
        if n < 1:
            raise ValueError("ordinal must be >= 1")
        ymd = _ord2ymd(n)
        return cls(ymd[0], ymd[1], ymd[2])

    @classmethod
    def fromisoformat(cls, s):
        if len(s) != 10 or s[4] != "-" or s[7] != "-":
            raise ValueError("Invalid isoformat string: " + s)
        return cls(_parse_int(s[0:4]), _parse_int(s[5:7]), _parse_int(s[8:10]))

    def toordinal(self):
        return _ymd2ord(self.year, self.month, self.day)

    def weekday(self):
        return (self.toordinal() + 6) % 7

    def isoweekday(self):
        return self.weekday() + 1

    def replace(self, year=None, month=None, day=None):
        y = self.year if year is None else year
        m = self.month if month is None else month
        d = self.day if day is None else day
        return date(y, m, d)

    def isoformat(self):
        return _pad4(self.year) + "-" + _pad2(self.month) + "-" + _pad2(self.day)

    def strftime(self, fmt):
        return _format_dt(fmt, self.year, self.month, self.day, 0, 0, 0, 0)

    def __add__(self, other):
        if isinstance(other, timedelta):
            return date.fromordinal(self.toordinal() + other.days)
        return NotImplemented

    def __sub__(self, other):
        if isinstance(other, timedelta):
            return date.fromordinal(self.toordinal() - other.days)
        if isinstance(other, date):
            return timedelta(days=self.toordinal() - other.toordinal())
        return NotImplemented

    def __eq__(self, other):
        if isinstance(other, date):
            return self.toordinal() == other.toordinal()
        return False

    def __lt__(self, other):
        if isinstance(other, date):
            return self.toordinal() < other.toordinal()
        return NotImplemented

    def __le__(self, other):
        if isinstance(other, date):
            return self.toordinal() <= other.toordinal()
        return NotImplemented

    def __gt__(self, other):
        if isinstance(other, date):
            return self.toordinal() > other.toordinal()
        return NotImplemented

    def __ge__(self, other):
        if isinstance(other, date):
            return self.toordinal() >= other.toordinal()
        return NotImplemented

    def __hash__(self):
        return hash((self.year, self.month, self.day))

    def __str__(self):
        return self.isoformat()

    def __repr__(self):
        return "datetime.date(" + str(self.year) + ", " + str(self.month) + ", " + str(self.day) + ")"


class time:
    def __init__(self, hour=0, minute=0, second=0, microsecond=0, tzinfo=None, fold=0):
        if hour < 0 or hour > 23:
            raise ValueError("hour must be in 0..23")
        if minute < 0 or minute > 59:
            raise ValueError("minute must be in 0..59")
        if second < 0 or second > 59:
            raise ValueError("second must be in 0..59")
        if microsecond < 0 or microsecond > 999999:
            raise ValueError("microsecond must be in 0..999999")
        self.hour = int(hour)
        self.minute = int(minute)
        self.second = int(second)
        self.microsecond = int(microsecond)
        self.tzinfo = tzinfo
        self.fold = int(fold)

    def _key(self):
        return (self.hour, self.minute, self.second, self.microsecond)

    def replace(self, hour=None, minute=None, second=None, microsecond=None, tzinfo=None, fold=None):
        return time(
            self.hour if hour is None else hour,
            self.minute if minute is None else minute,
            self.second if second is None else second,
            self.microsecond if microsecond is None else microsecond,
            self.tzinfo if tzinfo is None else tzinfo,
            self.fold if fold is None else fold,
        )

    def isoformat(self):
        s = _pad2(self.hour) + ":" + _pad2(self.minute) + ":" + _pad2(self.second)
        if self.microsecond:
            s = s + "." + _pad6(self.microsecond)
        return s

    def strftime(self, fmt):
        return _format_dt(fmt, 1900, 1, 1, self.hour, self.minute, self.second, self.microsecond)

    def __eq__(self, other):
        if isinstance(other, time):
            return self._key() == other._key()
        return False

    def __lt__(self, other):
        if isinstance(other, time):
            return self._key() < other._key()
        return NotImplemented

    def __le__(self, other):
        if isinstance(other, time):
            return self._key() <= other._key()
        return NotImplemented

    def __gt__(self, other):
        if isinstance(other, time):
            return self._key() > other._key()
        return NotImplemented

    def __ge__(self, other):
        if isinstance(other, time):
            return self._key() >= other._key()
        return NotImplemented

    def __hash__(self):
        return hash(self._key())

    def __str__(self):
        return self.isoformat()

    def __repr__(self):
        return "datetime.time(" + str(self.hour) + ", " + str(self.minute) + ", " + str(self.second) + ")"


class datetime(date):
    def __init__(self, year, month, day, hour=0, minute=0, second=0, microsecond=0, tzinfo=None, fold=0):
        _ymd2ord(year, month, day)
        if hour < 0 or hour > 23:
            raise ValueError("hour must be in 0..23")
        if minute < 0 or minute > 59:
            raise ValueError("minute must be in 0..59")
        if second < 0 or second > 59:
            raise ValueError("second must be in 0..59")
        if microsecond < 0 or microsecond > 999999:
            raise ValueError("microsecond must be in 0..999999")
        self.year = int(year)
        self.month = int(month)
        self.day = int(day)
        self.hour = int(hour)
        self.minute = int(minute)
        self.second = int(second)
        self.microsecond = int(microsecond)
        self.tzinfo = tzinfo
        self.fold = int(fold)

    @classmethod
    def now(cls, tz=None):
        p = _ts_to_ymdhmsu(_time.time())
        dt = cls(p[0], p[1], p[2], p[3], p[4], p[5], p[6], tzinfo=tz)
        if tz is not None:
            off = tz.utcoffset(dt)
            if off is not None:
                dt = dt + off
        return dt

    @classmethod
    def today(cls):
        return cls.now()

    @classmethod
    def fromtimestamp(cls, ts, tz=None):
        p = _ts_to_ymdhmsu(ts)
        dt = cls(p[0], p[1], p[2], p[3], p[4], p[5], p[6], tzinfo=tz)
        if tz is not None:
            off = tz.utcoffset(dt)
            if off is not None:
                dt = dt + off
        return dt

    @classmethod
    def fromordinal(cls, n):
        if n < 1:
            raise ValueError("ordinal must be >= 1")
        ymd = _ord2ymd(n)
        return cls(ymd[0], ymd[1], ymd[2])

    @classmethod
    def combine(cls, d, t, tzinfo=None):
        tz = t.tzinfo if tzinfo is None else tzinfo
        return cls(d.year, d.month, d.day, t.hour, t.minute, t.second, t.microsecond, tzinfo=tz)

    @classmethod
    def fromisoformat(cls, s):
        if len(s) == 10:
            d = date.fromisoformat(s)
            return cls(d.year, d.month, d.day)
        if len(s) < 19 or (s[10] != "T" and s[10] != " "):
            raise ValueError("Invalid isoformat string: " + s)
        d = date.fromisoformat(s[0:10])
        hh = _parse_int(s[11:13])
        mm = _parse_int(s[14:16])
        ss = _parse_int(s[17:19])
        us = 0
        tz = None
        rest = s[19:]
        if rest.endswith("Z"):
            tz = UTC
            rest = rest[:-1]
        if rest.startswith("."):
            frac = rest[1:]
            while len(frac) < 6:
                frac = frac + "0"
            us = _parse_int(frac[:6])
        return cls(d.year, d.month, d.day, hh, mm, ss, us, tzinfo=tz)

    def date(self):
        return date(self.year, self.month, self.day)

    def time(self):
        return time(self.hour, self.minute, self.second, self.microsecond)

    def _epoch_us(self):
        days = self.toordinal() - _EPOCH_ORD
        return ((days * 86400 + self.hour * 3600 + self.minute * 60 + self.second) * 1000000) + self.microsecond

    def timestamp(self):
        total = self._epoch_us()
        if self.tzinfo is not None:
            off = self.tzinfo.utcoffset(self)
            if off is not None:
                total -= off._total_us()
        return total / 1000000.0

    def replace(self, year=None, month=None, day=None, hour=None, minute=None,
                second=None, microsecond=None, tzinfo=None, fold=None):
        return datetime(
            self.year if year is None else year,
            self.month if month is None else month,
            self.day if day is None else day,
            self.hour if hour is None else hour,
            self.minute if minute is None else minute,
            self.second if second is None else second,
            self.microsecond if microsecond is None else microsecond,
            self.tzinfo if tzinfo is None else tzinfo,
            self.fold if fold is None else fold,
        )

    def isoformat(self, sep="T"):
        d = _pad4(self.year) + "-" + _pad2(self.month) + "-" + _pad2(self.day)
        t = _pad2(self.hour) + ":" + _pad2(self.minute) + ":" + _pad2(self.second)
        if self.microsecond:
            t = t + "." + _pad6(self.microsecond)
        s = d + sep + t
        if self.tzinfo is not None:
            off = self.tzinfo.utcoffset(self)
            if off is not None:
                secs = off.days * 86400 + off.seconds
                sign = "+" if secs >= 0 else "-"
                if secs < 0:
                    secs = -secs
                s = s + sign + _pad2(secs // 3600) + ":" + _pad2((secs // 60) % 60)
        return s

    def strftime(self, fmt):
        return _format_dt(fmt, self.year, self.month, self.day,
                          self.hour, self.minute, self.second, self.microsecond)

    def __add__(self, other):
        if isinstance(other, timedelta):
            total_us = self._epoch_us() + other._total_us()
            p = _ts_to_ymdhmsu(total_us / 1000000.0)
            return datetime(p[0], p[1], p[2], p[3], p[4], p[5], p[6], tzinfo=self.tzinfo)
        return NotImplemented

    def __sub__(self, other):
        if isinstance(other, timedelta):
            total_us = self._epoch_us() - other._total_us()
            p = _ts_to_ymdhmsu(total_us / 1000000.0)
            return datetime(p[0], p[1], p[2], p[3], p[4], p[5], p[6], tzinfo=self.tzinfo)
        if isinstance(other, datetime):
            diff_us = self._epoch_us() - other._epoch_us()
            return timedelta(microseconds=diff_us)
        return NotImplemented

    def __eq__(self, other):
        if isinstance(other, datetime):
            return self._epoch_us() == other._epoch_us()
        return False

    def __lt__(self, other):
        if isinstance(other, datetime):
            return self._epoch_us() < other._epoch_us()
        return NotImplemented

    def __le__(self, other):
        if isinstance(other, datetime):
            return self._epoch_us() <= other._epoch_us()
        return NotImplemented

    def __gt__(self, other):
        if isinstance(other, datetime):
            return self._epoch_us() > other._epoch_us()
        return NotImplemented

    def __ge__(self, other):
        if isinstance(other, datetime):
            return self._epoch_us() >= other._epoch_us()
        return NotImplemented

    def __hash__(self):
        return hash(self._epoch_us())

    def __str__(self):
        return self.isoformat(" ")

    def __repr__(self):
        return ("datetime.datetime(" + str(self.year) + ", " + str(self.month) + ", " +
                str(self.day) + ", " + str(self.hour) + ", " + str(self.minute) + ", " +
                str(self.second) + ")")
"#;

pub(crate) const DATETIME_SRC: &str = r#"from _datetime import (
    MINYEAR,
    MAXYEAR,
    UTC,
    timedelta,
    tzinfo,
    timezone,
    date,
    time,
    datetime,
)
"#;

pub(crate) const UNICODEDATA_SRC: &str = r##"unidata_version = "17.0.0"

_DECOMP = {
    "\xc0": "A\u0300", "\xc1": "A\u0301", "\xc2": "A\u0302", "\xc3": "A\u0303",
    "\xc4": "A\u0308", "\xc5": "A\u030a", "\xc7": "C\u0327", "\xc8": "E\u0300",
    "\xc9": "E\u0301", "\xca": "E\u0302", "\xcb": "E\u0308", "\xcc": "I\u0300",
    "\xcd": "I\u0301", "\xce": "I\u0302", "\xcf": "I\u0308", "\xd1": "N\u0303",
    "\xd2": "O\u0300", "\xd3": "O\u0301", "\xd4": "O\u0302", "\xd5": "O\u0303",
    "\xd6": "O\u0308", "\xd9": "U\u0300", "\xda": "U\u0301", "\xdb": "U\u0302",
    "\xdc": "U\u0308", "\xdd": "Y\u0301", "\xe0": "a\u0300", "\xe1": "a\u0301",
    "\xe2": "a\u0302", "\xe3": "a\u0303", "\xe4": "a\u0308", "\xe5": "a\u030a",
    "\xe7": "c\u0327", "\xe8": "e\u0300", "\xe9": "e\u0301", "\xea": "e\u0302",
    "\xeb": "e\u0308", "\xec": "i\u0300", "\xed": "i\u0301", "\xee": "i\u0302",
    "\xef": "i\u0308", "\xf1": "n\u0303", "\xf2": "o\u0300", "\xf3": "o\u0301",
    "\xf4": "o\u0302", "\xf5": "o\u0303", "\xf6": "o\u0308", "\xf9": "u\u0300",
    "\xfa": "u\u0301", "\xfb": "u\u0302", "\xfc": "u\u0308", "\xfd": "y\u0301",
    "\xff": "y\u0308",
}

_COMP = {v: k for k, v in _DECOMP.items()}

_ASCII_NAMES = {
    "SPACE": " ", "EXCLAMATION MARK": "!", "QUOTATION MARK": '"',
    "NUMBER SIGN": "#", "DOLLAR SIGN": "$", "PERCENT SIGN": "%",
    "AMPERSAND": "&", "APOSTROPHE": "'", "LEFT PARENTHESIS": "(",
    "RIGHT PARENTHESIS": ")", "ASTERISK": "*", "PLUS SIGN": "+",
    "COMMA": ",", "HYPHEN-MINUS": "-", "FULL STOP": ".", "SOLIDUS": "/",
    "COLON": ":", "SEMICOLON": ";", "LESS-THAN SIGN": "<",
    "EQUALS SIGN": "=", "GREATER-THAN SIGN": ">", "QUESTION MARK": "?",
    "COMMERCIAL AT": "@", "LEFT SQUARE BRACKET": "[", "REVERSE SOLIDUS": "\\",
    "RIGHT SQUARE BRACKET": "]", "CIRCUMFLEX ACCENT": "^", "LOW LINE": "_",
    "GRAVE ACCENT": "`", "LEFT CURLY BRACKET": "{", "VERTICAL LINE": "|",
    "RIGHT CURLY BRACKET": "}", "TILDE": "~",
}

_CHAR_TO_NAME = {v: k for k, v in _ASCII_NAMES.items()}
_MIRRORED = "()[]{}<>"


def category(ch):
    if len(ch) != 1:
        raise TypeError("category() argument must be a unicode character")
    cp = ord(ch)
    if cp < 32 or cp == 127 or (128 <= cp <= 159):
        return "Cc"
    if cp == 32 or cp == 160:
        return "Zs"
    if 48 <= cp <= 57:
        return "Nd"
    if 65 <= cp <= 90 or (192 <= cp <= 214) or (216 <= cp <= 222):
        return "Lu"
    if 97 <= cp <= 122 or (223 <= cp <= 246) or (248 <= cp <= 255):
        return "Ll"
    if 0x0300 <= cp <= 0x036F:
        return "Mn"
    if ch in "([{":
        return "Ps"
    if ch in ")]}":
        return "Pe"
    if ch == "-":
        return "Pd"
    if ch == "_":
        return "Pc"
    if ch in "+<=>|~":
        return "Sm"
    if ch == "$":
        return "Sc"
    if ch in "^`":
        return "Sk"
    if ch in "!\"#%&'*,./:;?@\\":
        return "Po"
    if ch.isupper():
        return "Lu"
    if ch.islower():
        return "Ll"
    if ch.isdigit():
        return "Nd"
    if ch.isalpha():
        return "Lo"
    return "So"


def decimal(ch, default=None):
    if len(ch) != 1:
        raise TypeError("decimal() argument must be a unicode character")
    cp = ord(ch)
    if 48 <= cp <= 57:
        return cp - 48
    if default is not None:
        return default
    raise ValueError("not a decimal")


def digit(ch, default=None):
    if len(ch) != 1:
        raise TypeError("digit() argument must be a unicode character")
    cp = ord(ch)
    if 48 <= cp <= 57:
        return cp - 48
    if default is not None:
        return default
    raise ValueError("not a digit")


def numeric(ch, default=None):
    if len(ch) != 1:
        raise TypeError("numeric() argument must be a unicode character")
    cp = ord(ch)
    if 48 <= cp <= 57:
        return float(cp - 48)
    if default is not None:
        return default
    raise ValueError("not a numeric character")


def east_asian_width(ch):
    if len(ch) != 1:
        raise TypeError("east_asian_width() argument must be a unicode character")
    cp = ord(ch)
    if 32 <= cp <= 126:
        return "Na"
    if (0x1100 <= cp <= 0x115F) or (0x2E80 <= cp <= 0xA4CF) or (0xAC00 <= cp <= 0xD7A3) or (0xF900 <= cp <= 0xFAFF):
        return "W"
    if 0xFF01 <= cp <= 0xFF60 or 0xFFE0 <= cp <= 0xFFE6:
        return "F"
    if 0xFF61 <= cp <= 0xFFDC:
        return "H"
    return "N"


def combining(ch):
    if len(ch) != 1:
        raise TypeError("combining() argument must be a unicode character")
    cp = ord(ch)
    if cp == 0x0327:
        return 202
    if 0x0300 <= cp <= 0x036F:
        return 230
    return 0


def mirrored(ch):
    if len(ch) != 1:
        raise TypeError("mirrored() argument must be a unicode character")
    return 1 if ch in _MIRRORED else 0


def normalize(form, unistr):
    if form != "NFC" and form != "NFD" and form != "NFKC" and form != "NFKD":
        raise ValueError("invalid normalization form")
    if form == "NFD" or form == "NFKD":
        out = []
        for ch in unistr:
            if ch in _DECOMP:
                out.append(_DECOMP[ch])
            else:
                out.append(ch)
        return "".join(out)
    # NFC / NFKC: decompose first, then compose adjacent pairs.
    decomposed = normalize("NFD", unistr)
    out = []
    i = 0
    n = len(decomposed)
    while i < n:
        if i + 1 < n:
            pair = decomposed[i:i + 2]
            if pair in _COMP:
                out.append(_COMP[pair])
                i += 2
                continue
        out.append(decomposed[i])
        i += 1
    return "".join(out)


def lookup(name_str):
    upper = name_str.upper()
    if upper in _ASCII_NAMES:
        return _ASCII_NAMES[upper]
    raise KeyError("undefined character name '" + name_str + "'")


def name(ch, default=None):
    if len(ch) != 1:
        raise TypeError("name() argument must be a unicode character")
    if ch in _CHAR_TO_NAME:
        return _CHAR_TO_NAME[ch]
    if default is not None:
        return default
    raise ValueError("no such name")
"##;

const ZLIB_SRC: &str = r#"
import _zlib


class error(Exception):
    pass


ZLIB_VERSION = _zlib.version()
ZLIB_RUNTIME_VERSION = ZLIB_VERSION
MAX_WBITS = 15
DEFLATED = 8
DEF_BUF_SIZE = 16384
DEF_MEM_LEVEL = 8
Z_DEFAULT_COMPRESSION = -1
Z_NO_COMPRESSION = 0
Z_BEST_SPEED = 1
Z_BEST_COMPRESSION = 9
Z_NO_FLUSH = 0
Z_PARTIAL_FLUSH = 1
Z_SYNC_FLUSH = 2
Z_FULL_FLUSH = 3
Z_FINISH = 4
Z_DEFAULT_STRATEGY = 0
Z_FILTERED = 1
Z_HUFFMAN_ONLY = 2
Z_RLE = 3
Z_FIXED = 4


def _unwrap(pair):
    val = pair[0]
    err = pair[1]
    if err is not None:
        raise error(err)
    return val


def adler32(data, value=1):
    return _unwrap(_zlib.adler32(data, value))


def crc32(data, value=0):
    return _unwrap(_zlib.crc32(data, value))


def compress(data, level=-1, wbits=15):
    return _unwrap(_zlib.compress(data, level, wbits))


def decompress(data, wbits=15, bufsize=16384):
    return _unwrap(_zlib.decompress(data, wbits))


class Compress:
    def __init__(self, handle):
        self._handle = handle

    def compress(self, data):
        return _unwrap(_zlib.compressobj_compress(self._handle, data))

    def flush(self, mode=4):
        return _unwrap(_zlib.compressobj_flush(self._handle, mode))


class Decompress:
    def __init__(self, handle):
        self._handle = handle
        self.unused_data = bytes([])
        self.unconsumed_tail = bytes([])
        self.eof = False

    def decompress(self, data, max_length=0):
        res = _unwrap(_zlib.decompressobj_decompress(self._handle, data, max_length))
        out = res[0]
        self.unused_data = res[1]
        self.unconsumed_tail = res[2]
        self.eof = res[3]
        return out

    def flush(self, length=16384):
        return _unwrap(_zlib.decompressobj_flush(self._handle))


def compressobj(level=-1, method=8, wbits=15, memLevel=8, strategy=0, zdict=None):
    handle = _unwrap(_zlib.compressobj_new(level, method, wbits, memLevel, strategy, zdict))
    return Compress(handle)


def decompressobj(wbits=15, zdict=None):
    handle = _unwrap(_zlib.decompressobj_new(wbits, zdict))
    return Decompress(handle)
"#;

const HASHLIB_SRC: &str = r#"
import _hashlib


algorithms_guaranteed = frozenset(["md5", "sha1", "sha224", "sha256", "sha384", "sha512", "blake2b", "blake2s"])
algorithms_available = algorithms_guaranteed

_HEX = "0123456789abcdef"


def _bytes_to_hex(data):
    parts = []
    for b in data:
        parts.append(_HEX[(b >> 4) & 0xF])
        parts.append(_HEX[b & 0xF])
    return "".join(parts)


def _unwrap(pair):
    val = pair[0]
    err = pair[1]
    if err is not None:
        raise ValueError(err)
    return val


class _Hash:
    def __init__(self, handle):
        self._handle = handle
        info = _unwrap(_hashlib.info(handle))
        self.name = info[0]
        self.digest_size = info[1]
        self.block_size = info[2]

    def update(self, data):
        _unwrap(_hashlib.update(self._handle, data))

    def digest(self):
        return _unwrap(_hashlib.digest(self._handle))

    def hexdigest(self):
        return _bytes_to_hex(self.digest())

    def copy(self):
        new_handle = _unwrap(_hashlib.copy(self._handle))
        return _Hash(new_handle)


def _make_hash(name, data, digest_size=0, key=None, salt=None, person=None):
    handle = _unwrap(_hashlib.new(name, data, digest_size, key, salt, person))
    return _Hash(handle)


def new(name, data=None, usedforsecurity=True):
    return _make_hash(name, data)


def md5(data=None, usedforsecurity=True):
    return _make_hash("md5", data)


def sha1(data=None, usedforsecurity=True):
    return _make_hash("sha1", data)


def sha224(data=None, usedforsecurity=True):
    return _make_hash("sha224", data)


def sha256(data=None, usedforsecurity=True):
    return _make_hash("sha256", data)


def sha384(data=None, usedforsecurity=True):
    return _make_hash("sha384", data)


def sha512(data=None, usedforsecurity=True):
    return _make_hash("sha512", data)


def blake2b(data=None, digest_size=64, key=None, salt=None, person=None, usedforsecurity=True):
    return _make_hash("blake2b", data, digest_size, key, salt, person)


def blake2s(data=None, digest_size=32, key=None, salt=None, person=None, usedforsecurity=True):
    return _make_hash("blake2s", data, digest_size, key, salt, person)


def pbkdf2_hmac(hash_name, password, salt, iterations, dklen=None):
    if dklen is None:
        dklen_val = 0
    else:
        dklen_val = dklen
    return _unwrap(_hashlib.pbkdf2_hmac(hash_name, password, salt, iterations, dklen_val))
"#;

const SQLITE3_SRC: &str = r#"
import _sqlite3


class Warning(Exception):
    pass


class Error(Exception):
    pass


class InterfaceError(Error):
    pass


class DatabaseError(Error):
    pass


class DataError(DatabaseError):
    pass


class OperationalError(DatabaseError):
    pass


class IntegrityError(DatabaseError):
    pass


class InternalError(DatabaseError):
    pass


class ProgrammingError(DatabaseError):
    pass


class NotSupportedError(DatabaseError):
    pass


sqlite_version = _sqlite3.version()
_vparts = sqlite_version.split(".")
sqlite_version_info = (int(_vparts[0]), int(_vparts[1]), int(_vparts[2]))
version = "2.6.0"
paramstyle = "qmark"
PARSE_DECLTYPES = 1
PARSE_COLNAMES = 2


def _raise_err(err):
    code = err[0] & 0xFF
    msg = err[1]
    if code == 19:
        raise IntegrityError(msg)
    if code == 21 or code == 25:
        raise ProgrammingError(msg)
    if code == 1 or code == 5 or code == 6 or code == 8 or code == 14:
        raise OperationalError(msg)
    if code == 20:
        raise InterfaceError(msg)
    raise DatabaseError(msg)


def _unwrap(pair):
    val = pair[0]
    err = pair[1]
    if err is not None:
        _raise_err(err)
    return val


def _is_dml(sql):
    s = sql.lstrip()
    if len(s) == 0:
        return False
    first = s.split()[0].upper()
    return first in ("INSERT", "UPDATE", "DELETE", "REPLACE")


class Row:
    def __init__(self, cursor, values):
        cols = []
        if cursor.description is not None:
            for d in cursor.description:
                cols.append(d[0])
        self._cols = cols
        self._values = tuple(values)

    def keys(self):
        return list(self._cols)

    def __len__(self):
        return len(self._values)

    def __iter__(self):
        return iter(self._values)

    def __getitem__(self, key):
        if isinstance(key, str):
            for i in range(len(self._cols)):
                if self._cols[i] == key:
                    return self._values[i]
            raise IndexError("No item with that key")
        return self._values[key]

    def __eq__(self, other):
        if isinstance(other, Row):
            return self._cols == other._cols and self._values == other._values
        return False

    def __repr__(self):
        return repr(self._values)


class Cursor:
    def __init__(self, connection):
        self.connection = connection
        self.description = None
        self.rowcount = -1
        self.lastrowid = None
        self._rows = []
        self._pos = 0
        self._closed = False

    def execute(self, sql, parameters=None):
        if self._closed:
            raise ProgrammingError("Cannot operate on a closed cursor.")
        if self.connection._closed:
            raise ProgrammingError("Cannot operate on a closed database.")
        if self.connection.isolation_level is not None:
            if _is_dml(sql) and not self.connection.in_transaction:
                _unwrap(_sqlite3.exec_script(self.connection._handle, "BEGIN"))
        pack = _unwrap(_sqlite3.query(self.connection._handle, sql, parameters))
        raw_rows = pack[0]
        col_names = pack[1]
        self.rowcount = pack[2]
        self.lastrowid = pack[3]
        if col_names is not None:
            desc = []
            for nm in col_names:
                desc.append((nm, None, None, None, None, None, None))
            self.description = tuple(desc)
        else:
            self.description = None
        factory = self.connection.row_factory
        if self.description is not None and factory is Row:
            converted = []
            for r in raw_rows:
                converted.append(Row(self, r))
            self._rows = converted
        else:
            self._rows = raw_rows
        self._pos = 0
        return self

    def executemany(self, sql, seq_of_parameters):
        total = 0
        for params in seq_of_parameters:
            self.execute(sql, params)
            if self.rowcount >= 0:
                total += self.rowcount
        self.rowcount = total
        return self

    def executescript(self, sql_script):
        if self.connection._closed:
            raise ProgrammingError("Cannot operate on a closed database.")
        _unwrap(_sqlite3.exec_script(self.connection._handle, sql_script))
        self.description = None
        self._rows = []
        self._pos = 0
        return self

    def fetchone(self):
        if self._pos >= len(self._rows):
            return None
        row = self._rows[self._pos]
        self._pos += 1
        return row

    def fetchmany(self, size=1):
        end = self._pos + size
        if end > len(self._rows):
            end = len(self._rows)
        out = self._rows[self._pos:end]
        self._pos = end
        return out

    def fetchall(self):
        out = self._rows[self._pos:]
        self._pos = len(self._rows)
        return out

    def close(self):
        self._closed = True
        self._rows = []

    def __iter__(self):
        return self

    def __next__(self):
        row = self.fetchone()
        if row is None:
            raise StopIteration
        return row


class Connection:
    def __init__(self, database, isolation_level=""):
        self._handle = _unwrap(_sqlite3.open(database))
        self._closed = False
        self.isolation_level = isolation_level
        self.row_factory = None

    @property
    def in_transaction(self):
        if self._closed:
            return False
        return _sqlite3.in_transaction(self._handle)

    @property
    def total_changes(self):
        if self._closed:
            return 0
        return _sqlite3.total_changes(self._handle)

    def cursor(self):
        if self._closed:
            raise ProgrammingError("Cannot operate on a closed database.")
        return Cursor(self)

    def execute(self, sql, parameters=None):
        return self.cursor().execute(sql, parameters)

    def executemany(self, sql, seq_of_parameters):
        return self.cursor().executemany(sql, seq_of_parameters)

    def executescript(self, sql_script):
        return self.cursor().executescript(sql_script)

    def commit(self):
        if self._closed:
            raise ProgrammingError("Cannot operate on a closed database.")
        if self.in_transaction:
            _unwrap(_sqlite3.exec_script(self._handle, "COMMIT"))

    def rollback(self):
        if self._closed:
            raise ProgrammingError("Cannot operate on a closed database.")
        if self.in_transaction:
            _unwrap(_sqlite3.exec_script(self._handle, "ROLLBACK"))

    def close(self):
        if not self._closed:
            self._closed = True
            _unwrap(_sqlite3.close(self._handle))

    def __enter__(self):
        return self

    def __exit__(self, exc_type, exc_val, exc_tb):
        if exc_type is None:
            self.commit()
        else:
            self.rollback()
        return False


def connect(database, timeout=5.0, detect_types=0, isolation_level="", check_same_thread=True):
    return Connection(database, isolation_level=isolation_level)
"#;

const BASE64_SRC: &str = r#"
import binascii

_B32_ALPHABET = "ABCDEFGHIJKLMNOPQRSTUVWXYZ234567"


def _to_ascii_bytes(s):
    out = []
    for ch in s:
        out.append(ord(ch))
    return bytes(out)


def _ensure_bytes(x):
    if isinstance(x, str):
        return _to_ascii_bytes(x)
    return bytes(x)


def _translate_bytes(data, src_a, src_b, dst_a, dst_b):
    out = []
    for b in data:
        if b == src_a:
            out.append(dst_a)
        elif b == src_b:
            out.append(dst_b)
        else:
            out.append(b)
    return bytes(out)


def b64encode(s, altchars=None):
    encoded = binascii.b2a_base64(s, newline=False)
    if altchars is not None:
        return _translate_bytes(encoded, 43, 47, altchars[0], altchars[1])
    return encoded


def b64decode(s, altchars=None, validate=False):
    b = _ensure_bytes(s)
    if altchars is not None:
        b = _translate_bytes(b, altchars[0], altchars[1], 43, 47)
    return binascii.a2b_base64(b, strict_mode=validate)


def standard_b64encode(s):
    return b64encode(s)


def standard_b64decode(s):
    return b64decode(s)


def urlsafe_b64encode(s):
    return _translate_bytes(b64encode(s), 43, 47, 45, 95)


def urlsafe_b64decode(s):
    b = _ensure_bytes(s)
    b = _translate_bytes(b, 45, 95, 43, 47)
    return binascii.a2b_base64(b, strict_mode=False)


def b16encode(s):
    hex_b = binascii.hexlify(s)
    out = []
    for b in hex_b:
        if 97 <= b <= 102:
            out.append(b - 32)
        else:
            out.append(b)
    return bytes(out)


def b16decode(s, casefold=False):
    b = _ensure_bytes(s)
    if not casefold:
        for c in b:
            if 97 <= c <= 102:
                raise binascii.Error("Non-base16 digit found")
    return binascii.unhexlify(b)


def b32encode(s):
    b = _ensure_bytes(s)
    n = len(b)
    out = []
    i = 0
    while i < n:
        rem = n - i
        c0 = b[i]
        c1 = b[i + 1] if rem > 1 else 0
        c2 = b[i + 2] if rem > 2 else 0
        c3 = b[i + 3] if rem > 3 else 0
        c4 = b[i + 4] if rem > 4 else 0
        val = (c0 << 32) | (c1 << 24) | (c2 << 16) | (c3 << 8) | c4
        out.append(ord(_B32_ALPHABET[(val >> 35) & 31]))
        out.append(ord(_B32_ALPHABET[(val >> 30) & 31]))
        if rem == 1:
            out.extend([61, 61, 61, 61, 61, 61])
        else:
            out.append(ord(_B32_ALPHABET[(val >> 25) & 31]))
            out.append(ord(_B32_ALPHABET[(val >> 20) & 31]))
            if rem == 2:
                out.extend([61, 61, 61, 61])
            else:
                out.append(ord(_B32_ALPHABET[(val >> 15) & 31]))
                if rem == 3:
                    out.extend([61, 61, 61])
                else:
                    out.append(ord(_B32_ALPHABET[(val >> 10) & 31]))
                    out.append(ord(_B32_ALPHABET[(val >> 5) & 31]))
                    if rem == 4:
                        out.append(61)
                    else:
                        out.append(ord(_B32_ALPHABET[val & 31]))
        i += 5
    return bytes(out)


def b32decode(s, casefold=False):
    b = _ensure_bytes(s)
    if len(b) % 8 != 0:
        raise binascii.Error("Incorrect padding")
    out = []
    i = 0
    while i < len(b):
        val = 0
        pad = 0
        for j in range(8):
            ch = b[i + j]
            if ch == 61:
                pad += 1
                val = val << 5
            else:
                if pad > 0:
                    raise binascii.Error("Non-base32 digit found")
                if casefold and 97 <= ch <= 122:
                    ch -= 32
                if 65 <= ch <= 90:
                    digit = ch - 65
                elif 50 <= ch <= 55:
                    digit = ch - 24
                else:
                    raise binascii.Error("Non-base32 digit found")
                val = (val << 5) | digit
        if pad == 0:
            emit = 5
        elif pad == 1:
            emit = 4
        elif pad == 3:
            emit = 3
        elif pad == 4:
            emit = 2
        elif pad == 6:
            emit = 1
        else:
            raise binascii.Error("Incorrect padding")
        for k in range(emit):
            shift = 32 - 8 * k
            out.append((val >> shift) & 0xFF)
        i += 8
    return bytes(out)
"#;

const HMAC_SRC: &str = r#"
import hashlib


def compare_digest(a, b):
    if isinstance(a, str) and isinstance(b, str):
        if len(a) != len(b):
            return False
        diff = 0
        for i in range(len(a)):
            diff |= ord(a[i]) ^ ord(b[i])
        return diff == 0
    ba = bytes(a)
    bb = bytes(b)
    if len(ba) != len(bb):
        return False
    diff = 0
    for i in range(len(ba)):
        diff |= ba[i] ^ bb[i]
    return diff == 0


def _xor_bytes(data, mask):
    out = []
    for b in data:
        out.append(b ^ mask)
    return bytes(out)


def _make_hash_obj(digestmod, data=None):
    if isinstance(digestmod, str):
        return hashlib.new(digestmod, data)
    return digestmod(data)


class HMAC:
    def __init__(self, key, msg=None, digestmod="md5"):
        if isinstance(digestmod, str):
            self.name = "hmac-" + digestmod.lower()
        else:
            probe = digestmod(bytes([]))
            self.name = "hmac-" + probe.name
        self._digestmod = digestmod
        self._outer = _make_hash_obj(digestmod)
        self._inner = _make_hash_obj(digestmod)
        self.block_size = self._inner.block_size
        self.digest_size = self._inner.digest_size
        k = bytes(key)
        if len(k) > self.block_size:
            k = _make_hash_obj(digestmod, k).digest()
        if len(k) < self.block_size:
            k = k + bytes([0] * (self.block_size - len(k)))
        self._outer.update(_xor_bytes(k, 0x5C))
        self._inner.update(_xor_bytes(k, 0x36))
        if msg is not None:
            self.update(msg)

    def update(self, msg):
        self._inner.update(msg)

    def _current(self):
        h = self._outer.copy()
        h.update(self._inner.digest())
        return h

    def digest(self):
        return self._current().digest()

    def hexdigest(self):
        return self._current().hexdigest()

    def copy(self):
        c = HMAC(bytes([]), None, self._digestmod)
        c._outer = self._outer.copy()
        c._inner = self._inner.copy()
        return c


def new(key, msg=None, digestmod="md5"):
    return HMAC(key, msg, digestmod)


def digest(key, msg, digestmod):
    return HMAC(key, msg, digestmod).digest()
"#;

const GZIP_SRC: &str = r#"
import io
import zlib


class BadGzipFile(OSError):
    pass


def compress(data, compresslevel=9, mtime=None):
    return zlib.compress(data, compresslevel, 16 + zlib.MAX_WBITS)


def decompress(data):
    return zlib.decompress(data, 16 + zlib.MAX_WBITS)


class GzipFile:
    def __init__(self, filename=None, mode="rb", compresslevel=9):
        self._filename = filename
        self._mode = mode
        self._level = compresslevel
        self._closed = False
        self._is_write = ("w" in mode) or ("a" in mode)
        self._is_text = "t" in mode
        self._chunks = []
        self._data = bytes([])
        self._pos = 0
        if not self._is_write and filename is not None:
            with io.open(filename, "rb") as f:
                raw = f.read()
            if len(raw) > 0:
                self._data = decompress(raw)

    def write(self, data):
        if self._closed:
            raise ValueError("I/O operation on closed file")
        if self._is_text:
            b = data.encode("utf-8")
            self._chunks.append(b)
            return len(data)
        self._chunks.append(bytes(data))
        return len(data)

    def read(self, size=-1):
        if self._closed:
            raise ValueError("I/O operation on closed file")
        if size is None or size < 0:
            out = self._data[self._pos:]
            self._pos = len(self._data)
        else:
            out = self._data[self._pos:self._pos + size]
            self._pos += len(out)
        if self._is_text:
            return out.decode("utf-8")
        return out

    def close(self):
        if self._closed:
            return
        self._closed = True
        if self._is_write and self._filename is not None:
            buf = []
            for chunk in self._chunks:
                for b in chunk:
                    buf.append(b)
            with io.open(self._filename, "wb") as f:
                f.write(compress(bytes(buf), self._level))

    def __enter__(self):
        return self

    def __exit__(self, exc_type, exc_val, exc_tb):
        self.close()
        return False


def open(filename, mode="rb", compresslevel=9):
    return GzipFile(filename, mode, compresslevel)
"#;

const CALENDAR_SRC: &str = r#"
import datetime

MONDAY = 0
TUESDAY = 1
WEDNESDAY = 2
THURSDAY = 3
FRIDAY = 4
SATURDAY = 5
SUNDAY = 6

_EPOCH_ORD = 719163
_MDAYS = [0, 31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]
month_name = [
    "", "January", "February", "March", "April", "May", "June",
    "July", "August", "September", "October", "November", "December",
]
month_abbr = [
    "", "Jan", "Feb", "Mar", "Apr", "May", "Jun",
    "Jul", "Aug", "Sep", "Oct", "Nov", "Dec",
]
day_name = ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"]
day_abbr = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]


def isleap(year):
    return year % 4 == 0 and (year % 100 != 0 or year % 400 == 0)


def leapdays(y1, y2):
    y1 -= 1
    y2 -= 1
    return (y2 // 4 - y1 // 4) - (y2 // 100 - y1 // 100) + (y2 // 400 - y1 // 400)


def weekday(year, month, day):
    return datetime.date(year, month, day).weekday()


def monthrange(year, month):
    if month < 1 or month > 12:
        raise ValueError("bad month number")
    days = _MDAYS[month]
    if month == 2 and isleap(year):
        days = 29
    return (weekday(year, month, 1), days)


def monthcalendar(year, month):
    first, ndays = monthrange(year, month)
    weeks = []
    week = [0] * first
    day = 1
    while day <= ndays:
        week.append(day)
        if len(week) == 7:
            weeks.append(week)
            week = []
        day += 1
    if len(week) > 0:
        while len(week) < 7:
            week.append(0)
        weeks.append(week)
    return weeks


def timegm(tuple_time):
    year = tuple_time[0]
    month = tuple_time[1]
    day = tuple_time[2]
    hour = tuple_time[3]
    minute = tuple_time[4]
    second = tuple_time[5]
    days = datetime.date(year, month, day).toordinal() - _EPOCH_ORD
    return ((days * 24 + hour) * 60 + minute) * 60 + second
"#;

const SECRETS_SRC: &str = r#"
import posix
import binascii
import base64
from hmac import compare_digest

DEFAULT_ENTROPY = 32


def token_bytes(nbytes=None):
    if nbytes is None:
        nbytes = DEFAULT_ENTROPY
    res = posix._urandom(nbytes)
    if res[1] is not None:
        raise OSError(res[1])
    return res[0]


def token_hex(nbytes=None):
    return binascii.hexlify(token_bytes(nbytes)).decode("utf-8")


def token_urlsafe(nbytes=None):
    tok = base64.urlsafe_b64encode(token_bytes(nbytes)).decode("utf-8")
    return tok.rstrip("=")


def randbits(k):
    if k < 0:
        raise ValueError("number of bits must be non-negative")
    if k == 0:
        return 0
    nbytes = (k + 7) // 8
    raw = token_bytes(nbytes)
    val = 0
    for b in raw:
        val = (val << 8) | b
    extra = nbytes * 8 - k
    return val >> extra


def randbelow(exclusive_upper_bound):
    if exclusive_upper_bound <= 0:
        raise ValueError("Upper bound must be positive.")
    k = 0
    v = exclusive_upper_bound - 1
    while v > 0:
        k += 1
        v = v >> 1
    if k == 0:
        return 0
    while True:
        r = randbits(k)
        if r < exclusive_upper_bound:
            return r


def choice(seq):
    if len(seq) == 0:
        raise IndexError("Cannot choose from an empty sequence")
    return seq[randbelow(len(seq))]
"#;

const QUOPRI_SRC: &str = r#"
_HEX = "0123456789ABCDEF"


def _hex_val(b):
    if 48 <= b <= 57:
        return b - 48
    if 65 <= b <= 70:
        return b - 55
    if 97 <= b <= 102:
        return b - 87
    return -1


def _needs_quoting(b, quotetabs):
    if b == 61:
        return True
    if b == 9 or b == 32:
        return quotetabs
    if 33 <= b <= 126:
        return False
    return True


def _quote_byte(b, out):
    out.append(61)
    out.append(ord(_HEX[(b >> 4) & 0xF]))
    out.append(ord(_HEX[b & 0xF]))


def encodestring(s, quotetabs=False, header=False):
    data = bytes(s)
    lines = []
    cur_line = []
    for b in data:
        if b == 10:
            lines.append(cur_line)
            cur_line = []
        else:
            cur_line.append(b)
    lines.append(cur_line)
    out = []
    for li in range(len(lines)):
        line = lines[li]
        n = len(line)
        cur = []
        i = 0
        while i < n:
            b = line[i]
            is_last = (i == n - 1)
            need = _needs_quoting(b, quotetabs)
            if is_last and (b == 32 or b == 9):
                need = True
            if header and b == 32:
                tok = [95]
            elif need:
                tok = [61, ord(_HEX[(b >> 4) & 0xF]), ord(_HEX[b & 0xF])]
            else:
                tok = [b]
            if len(cur) + len(tok) > 75:
                out.extend(cur)
                out.append(61)
                out.append(10)
                cur = []
            cur.extend(tok)
            i += 1
        out.extend(cur)
        if li < len(lines) - 1:
            out.append(10)
    return bytes(out)


def decodestring(s, header=False):
    data = bytes(s)
    n = len(data)
    out = []
    i = 0
    while i < n:
        b = data[i]
        if header and b == 95:
            out.append(32)
            i += 1
        elif b == 61:
            if i + 1 < n and data[i + 1] == 10:
                i += 2
            elif i + 2 < n and data[i + 1] == 13 and data[i + 2] == 10:
                i += 3
            elif i + 2 < n:
                hi = _hex_val(data[i + 1])
                lo = _hex_val(data[i + 2])
                if hi >= 0 and lo >= 0:
                    out.append((hi << 4) | lo)
                    i += 3
                else:
                    out.append(b)
                    i += 1
            else:
                i += 1
        else:
            out.append(b)
            i += 1
    return bytes(out)


def encode(input_file, output_file, quotetabs, header=False):
    raw = input_file.read()
    output_file.write(encodestring(raw, quotetabs=quotetabs, header=header))


def decode(input_file, output_file, header=False):
    raw = input_file.read()
    output_file.write(decodestring(raw, header=header))
"#;

const GLOB_SRC: &str = r#"
import os
import posix


def has_magic(s):
    for ch in s:
        if ch == "*" or ch == "?" or ch == "[":
            return True
    return False


def escape(pathname):
    out = []
    for ch in pathname:
        if ch == "*" or ch == "?" or ch == "[":
            out.append("[")
            out.append(ch)
            out.append("]")
        else:
            out.append(ch)
    return "".join(out)


def _match_char_class(pattern, idx, ch):
    n = len(pattern)
    j = idx + 1
    neg = False
    if j < n and (pattern[j] == "!" or pattern[j] == "^"):
        neg = True
        j += 1
    matched = False
    first = True
    while j < n:
        if pattern[j] == "]" and not first:
            if neg:
                return (not matched, j + 1)
            return (matched, j + 1)
        first = False
        c = pattern[j]
        if j + 2 < n and pattern[j + 1] == "-" and pattern[j + 2] != "]":
            if ord(c) <= ord(ch) <= ord(pattern[j + 2]):
                matched = True
            j += 3
        else:
            if c == ch:
                matched = True
            j += 1
    return (pattern[idx] == ch, idx + 1)


def _match(name, pattern):
    ni = 0
    pi = 0
    nlen = len(name)
    plen = len(pattern)
    star_p = -1
    star_n = 0
    while ni < nlen:
        if pi < plen and (pattern[pi] == "?" or pattern[pi] == name[ni]):
            pi += 1
            ni += 1
        elif pi < plen and pattern[pi] == "[":
            ok, next_p = _match_char_class(pattern, pi, name[ni])
            if ok:
                pi = next_p
                ni += 1
            elif star_p >= 0:
                pi = star_p + 1
                star_n += 1
                ni = star_n
            else:
                return False
        elif pi < plen and pattern[pi] == "*":
            star_p = pi
            star_n = ni
            pi += 1
        elif star_p >= 0:
            pi = star_p + 1
            star_n += 1
            ni = star_n
        else:
            return False
    while pi < plen and pattern[pi] == "*":
        pi += 1
    return pi == plen


def _is_dir(path):
    try:
        st = posix.stat(path)
        return (st[0] & 0o170000) == 0o040000
    except OSError:
        return False


def _exists(path):
    try:
        posix.lstat(path)
        return True
    except OSError:
        return False


def _listdir_safe(directory):
    try:
        return sorted(os.listdir(directory))
    except OSError:
        return []


def _walk_recursive(base, include_hidden):
    results = []
    if base == "":
        scan = "."
    else:
        scan = base
    entries = _listdir_safe(scan)
    for name in entries:
        if not include_hidden and name.startswith("."):
            continue
        if base == "":
            full = name
        elif base.endswith("/"):
            full = base + name
        else:
            full = base + "/" + name
        if _is_dir(full):
            results.append(full)
            for sub in _walk_recursive(full, include_hidden):
                results.append(sub)
    return results


def _glob_parts(base, parts, include_hidden):
    if len(parts) == 0:
        return [base]
    head = parts[0]
    tail = parts[1:]
    if head == "":
        if base == "":
            return _glob_parts("/", tail, include_hidden)
        return _glob_parts(base, tail, include_hidden)
    if head == "**":
        results = []
        candidates = [base]
        for d in _walk_recursive(base, include_hidden):
            candidates.append(d)
        for cand in candidates:
            for item in _glob_parts(cand, tail, include_hidden):
                if item not in results:
                    results.append(item)
        return results
    if not has_magic(head):
        if base == "":
            nxt = head
        elif base == "/":
            nxt = "/" + head
        else:
            nxt = base + "/" + head
        if len(tail) == 0:
            if _exists(nxt):
                return [nxt]
            return []
        if _is_dir(nxt):
            return _glob_parts(nxt, tail, include_hidden)
        return []
    scan = "." if base == "" else base
    match_hidden = include_hidden or head.startswith(".")
    out = []
    for name in _listdir_safe(scan):
        if not match_hidden and name.startswith("."):
            continue
        if _match(name, head):
            if base == "":
                nxt = name
            elif base == "/":
                nxt = "/" + name
            else:
                nxt = base + "/" + name
            if len(tail) == 0:
                out.append(nxt)
            elif _is_dir(nxt):
                for item in _glob_parts(nxt, tail, include_hidden):
                    out.append(item)
    return out


def glob(pathname, recursive=False, include_hidden=False):
    if not has_magic(pathname):
        if _exists(pathname):
            return [pathname]
        return []
    parts = pathname.split("/")
    if not recursive:
        new_parts = []
        for p in parts:
            if p == "**":
                new_parts.append("*")
            else:
                new_parts.append(p)
        parts = new_parts
    return _glob_parts("", parts, include_hidden)


def iglob(pathname, recursive=False, include_hidden=False):
    return iter(glob(pathname, recursive=recursive, include_hidden=include_hidden))
"#;

const TEMPFILE_SRC: &str = r#"
import os
import posix
import io
import secrets

_DEFAULT_TMP = "/tmp"


def gettempdir():
    for var in ("TMPDIR", "TEMP", "TMP"):
        val = os.getenv(var)
        if val is not None and len(val) > 0:
            return val
    return _DEFAULT_TMP


def _rand_name():
    return secrets.token_hex(4)


def mkstemp(suffix="", prefix="tmp", dir=None, text=False):
    if dir is None:
        base = gettempdir()
    else:
        base = dir
    flags = posix.O_RDWR | posix.O_CREAT | posix.O_EXCL
    for _ in range(100):
        name = prefix + _rand_name() + suffix
        path = os.path.join(base, name)
        try:
            fd = posix.open(path, flags, 0o600)
            return (fd, path)
        except OSError:
            continue
    raise OSError("No usable temporary file name found")


def mkdtemp(suffix="", prefix="tmp", dir=None):
    if dir is None:
        base = gettempdir()
    else:
        base = dir
    for _ in range(100):
        name = prefix + _rand_name() + suffix
        path = os.path.join(base, name)
        try:
            os.mkdir(path, 0o700)
            return path
        except OSError:
            continue
    raise OSError("No usable temporary directory name found")


def _remove_tree(path):
    try:
        st = posix.lstat(path)
    except OSError:
        return
    if (st[0] & 0o170000) == 0o040000:
        for entry in os.listdir(path):
            _remove_tree(os.path.join(path, entry))
        os.rmdir(path)
    else:
        os.remove(path)


class TemporaryDirectory:
    def __init__(self, suffix="", prefix="tmp", dir=None):
        self.name = mkdtemp(suffix=suffix, prefix=prefix, dir=dir)
        self._closed = False

    def cleanup(self):
        if not self._closed:
            self._closed = True
            _remove_tree(self.name)

    def __enter__(self):
        return self.name

    def __exit__(self, exc_type, exc_val, exc_tb):
        self.cleanup()
        return False


class _TempFileWrapper:
    def __init__(self, name, fileobj, delete=True):
        self.name = name
        self._file = fileobj
        self._delete = delete
        self._closed = False

    def read(self, size=-1):
        return self._file.read(size)

    def write(self, data):
        return self._file.write(data)

    def flush(self):
        self._file.flush()

    def seek(self, offset, whence=0):
        return self._file.seek(offset, whence)

    def tell(self):
        return self._file.tell()

    def close(self):
        if not self._closed:
            self._closed = True
            self._file.close()
            if self._delete:
                try:
                    os.remove(self.name)
                except OSError:
                    pass

    def __enter__(self):
        return self

    def __exit__(self, exc_type, exc_val, exc_tb):
        self.close()
        return False


def NamedTemporaryFile(mode="w+b", buffering=-1, encoding=None, suffix="", prefix="tmp", dir=None, delete=True):
    fd, path = mkstemp(suffix=suffix, prefix=prefix, dir=dir)
    posix.close(fd)
    f = io.open(path, mode=mode, buffering=buffering, encoding=encoding)
    return _TempFileWrapper(path, f, delete=delete)
"#;

const SHUTIL_SRC: &str = r#"
import io
import os
import posix

_BUF_SIZE = 65536


def _is_dir(path):
    try:
        st = posix.stat(path)
        return (st[0] & 0o170000) == 0o040000
    except OSError:
        return False


def _is_symlink(path):
    try:
        st = posix.lstat(path)
        return (st[0] & 0o170000) == 0o120000
    except OSError:
        return False


def copyfile(src, dst):
    with io.open(src, "rb") as fsrc:
        with io.open(dst, "wb") as fdst:
            while True:
                buf = fsrc.read(_BUF_SIZE)
                if len(buf) == 0:
                    break
                fdst.write(buf)
    return dst


def copy(src, dst):
    if _is_dir(dst):
        dst = os.path.join(dst, os.path.basename(src))
    copyfile(src, dst)
    try:
        mode = posix.stat(src)[0] & 0o7777
        os.chmod(dst, mode)
    except OSError:
        pass
    return dst


def copy2(src, dst):
    return copy(src, dst)


def copytree(src, dst, dirs_exist_ok=False):
    if not dirs_exist_ok or not _is_dir(dst):
        os.mkdir(dst)
    for name in os.listdir(src):
        srcname = os.path.join(src, name)
        dstname = os.path.join(dst, name)
        if _is_dir(srcname):
            copytree(srcname, dstname, dirs_exist_ok=dirs_exist_ok)
        else:
            copy2(srcname, dstname)
    return dst


def rmtree(path, ignore_errors=False):
    try:
        if _is_symlink(path) or not _is_dir(path):
            os.remove(path)
            return
        for name in os.listdir(path):
            rmtree(os.path.join(path, name), ignore_errors=ignore_errors)
        os.rmdir(path)
    except OSError:
        if not ignore_errors:
            raise


def move(src, dst):
    if _is_dir(dst):
        dst = os.path.join(dst, os.path.basename(src))
    try:
        os.rename(src, dst)
        return dst
    except OSError:
        if _is_dir(src):
            copytree(src, dst)
            rmtree(src)
        else:
            copy2(src, dst)
            os.remove(src)
        return dst


def which(cmd, mode=None, path=None):
    if mode is None:
        mode = os.F_OK | os.X_OK
    dirname = os.path.dirname(cmd)
    if len(dirname) > 0:
        if not _is_dir(cmd) and os.access(cmd, mode):
            return cmd
        return None
    if path is None:
        path = os.getenv("PATH")
        if path is None:
            path = os.defpath
    if len(path) == 0:
        return None
    for d in path.split(os.pathsep):
        if len(d) == 0:
            d = "."
        candidate = os.path.join(d, cmd)
        if not _is_dir(candidate) and os.access(candidate, mode):
            return candidate
    return None
"#;

const CONFIGPARSER_SRC: &str = r##"
import io

DEFAULTSECT = "DEFAULT"


class Error(Exception):
    pass


class NoSectionError(Error):
    pass


class DuplicateSectionError(Error):
    pass


class DuplicateOptionError(Error):
    pass


class NoOptionError(Error):
    pass


class ParsingError(Error):
    pass


_BOOL_STATES = {
    "1": True, "yes": True, "true": True, "on": True,
    "0": False, "no": False, "false": False, "off": False,
}


class SectionProxy:
    def __init__(self, parser, name):
        self._parser = parser
        self._name = name

    def __getitem__(self, key):
        return self._parser.get(self._name, key)

    def __setitem__(self, key, value):
        self._parser.set(self._name, key, value)

    def __contains__(self, key):
        return self._parser.has_option(self._name, key)

    def get(self, option, fallback=None):
        return self._parser.get(self._name, option, fallback=fallback)

    def getint(self, option, fallback=None):
        return self._parser.getint(self._name, option, fallback=fallback)

    def getfloat(self, option, fallback=None):
        return self._parser.getfloat(self._name, option, fallback=fallback)

    def getboolean(self, option, fallback=None):
        return self._parser.getboolean(self._name, option, fallback=fallback)

    def keys(self):
        return self._parser.options(self._name)


class ConfigParser:
    def __init__(self, defaults=None):
        self._defaults = {}
        self._sections = {}
        if defaults is not None:
            for k in defaults:
                self._defaults[k.lower()] = str(defaults[k])

    def sections(self):
        return list(self._sections)

    def has_section(self, section):
        return section in self._sections

    def add_section(self, section):
        if section == DEFAULTSECT:
            raise ValueError("Invalid section name: DEFAULT")
        if section in self._sections:
            raise DuplicateSectionError("Section already exists: " + section)
        self._sections[section] = {}

    def remove_section(self, section):
        if section in self._sections:
            del self._sections[section]
            return True
        return False

    def options(self, section):
        if section == DEFAULTSECT:
            return list(self._defaults)
        if section not in self._sections:
            raise NoSectionError("No section: " + section)
        opts = list(self._sections[section])
        for k in self._defaults:
            if k not in opts:
                opts.append(k)
        return opts

    def has_option(self, section, option):
        key = option.lower()
        if section == DEFAULTSECT:
            return key in self._defaults
        if section not in self._sections:
            return False
        return (key in self._sections[section]) or (key in self._defaults)

    def set(self, section, option, value=None):
        key = option.lower()
        val = "" if value is None else str(value)
        if section == DEFAULTSECT:
            self._defaults[key] = val
            return
        if section not in self._sections:
            raise NoSectionError("No section: " + section)
        self._sections[section][key] = val

    def remove_option(self, section, option):
        key = option.lower()
        if section == DEFAULTSECT:
            if key in self._defaults:
                del self._defaults[key]
                return True
            return False
        if section not in self._sections:
            raise NoSectionError("No section: " + section)
        sec = self._sections[section]
        if key in sec:
            del sec[key]
            return True
        return False

    def get(self, section, option, fallback=None):
        key = option.lower()
        if section == DEFAULTSECT:
            if key in self._defaults:
                return self._defaults[key]
            if fallback is not None:
                return fallback
            raise NoOptionError("No option: " + option)
        if section not in self._sections:
            if fallback is not None:
                return fallback
            raise NoSectionError("No section: " + section)
        sec = self._sections[section]
        if key in sec:
            return sec[key]
        if key in self._defaults:
            return self._defaults[key]
        if fallback is not None:
            return fallback
        raise NoOptionError("No option: " + option)

    def getint(self, section, option, fallback=None):
        raw = self.get(section, option, fallback=fallback)
        if isinstance(raw, str):
            return int(raw)
        return raw

    def getfloat(self, section, option, fallback=None):
        raw = self.get(section, option, fallback=fallback)
        if isinstance(raw, str):
            return float(raw)
        return raw

    def getboolean(self, section, option, fallback=None):
        raw = self.get(section, option, fallback=fallback)
        if isinstance(raw, str):
            low = raw.lower()
            if low in _BOOL_STATES:
                return _BOOL_STATES[low]
            raise ValueError("Not a boolean: " + raw)
        return raw

    def items(self, section):
        if section == DEFAULTSECT:
            out = []
            for k in self._defaults:
                out.append((k, self._defaults[k]))
            return out
        if section not in self._sections:
            raise NoSectionError("No section: " + section)
        out = []
        for k in self.options(section):
            out.append((k, self.get(section, k)))
        return out

    def __getitem__(self, key):
        if key != DEFAULTSECT and key not in self._sections:
            raise KeyError(key)
        return SectionProxy(self, key)

    def __contains__(self, key):
        return key == DEFAULTSECT or key in self._sections

    def read_string(self, string, source="<string>"):
        cur_section = None
        cur_key = None
        for raw_line in string.splitlines():
            stripped = raw_line.strip()
            if len(stripped) == 0 or stripped.startswith("#") or stripped.startswith(";"):
                continue
            if (raw_line.startswith(" ") or raw_line.startswith("\t")) and cur_section is not None and cur_key is not None:
                if cur_section == DEFAULTSECT:
                    self._defaults[cur_key] = self._defaults[cur_key] + "\n" + stripped
                else:
                    self._sections[cur_section][cur_key] = self._sections[cur_section][cur_key] + "\n" + stripped
                continue
            if stripped.startswith("[") and stripped.endswith("]"):
                sec_name = stripped[1:-1].strip()
                if len(sec_name) == 0:
                    raise ParsingError("Empty section header")
                cur_section = sec_name
                cur_key = None
                if sec_name != DEFAULTSECT and sec_name not in self._sections:
                    self._sections[sec_name] = {}
                continue
            if cur_section is None:
                raise ParsingError("Option before section header in " + source)
            eq_pos = stripped.find("=")
            col_pos = stripped.find(":")
            if eq_pos < 0:
                sep_pos = col_pos
            elif col_pos < 0:
                sep_pos = eq_pos
            elif eq_pos < col_pos:
                sep_pos = eq_pos
            else:
                sep_pos = col_pos
            if sep_pos < 0:
                raise ParsingError("Invalid line in " + source)
            key = stripped[:sep_pos].strip().lower()
            val = stripped[sep_pos + 1:].strip()
            cur_key = key
            if cur_section == DEFAULTSECT:
                self._defaults[key] = val
            else:
                self._sections[cur_section][key] = val

    def read(self, filenames, encoding="utf-8"):
        if isinstance(filenames, str):
            paths = [filenames]
        else:
            paths = list(filenames)
        read_ok = []
        for path in paths:
            try:
                with io.open(path, "r", encoding=encoding) as f:
                    self.read_string(f.read(), source=path)
                read_ok.append(path)
            except OSError:
                continue
        return read_ok

    def write(self, fp):
        if len(self._defaults) > 0:
            fp.write("[" + DEFAULTSECT + "]\n")
            for k in self._defaults:
                fp.write(k + " = " + self._defaults[k] + "\n")
            fp.write("\n")
        for sec in self._sections:
            fp.write("[" + sec + "]\n")
            d = self._sections[sec]
            for k in d:
                fp.write(k + " = " + d[k] + "\n")
            fp.write("\n")
"##;

const TOMLLIB_SRC: &str = r##"
import datetime


class TOMLDecodeError(ValueError):
    pass


def _is_ws(ch):
    return ch == " " or ch == "\t"


def _is_bare_key_char(ch):
    c = ord(ch)
    return (48 <= c <= 57) or (65 <= c <= 90) or (97 <= c <= 122) or ch == "_" or ch == "-"


def _is_digit(ch):
    return 48 <= ord(ch) <= 57


class _Parser:
    def __init__(self, text):
        self.s = text
        self.n = len(text)
        self.pos = 0

    def skip_ws(self):
        while self.pos < self.n and _is_ws(self.s[self.pos]):
            self.pos += 1

    def skip_ws_and_comments(self):
        while self.pos < self.n:
            ch = self.s[self.pos]
            if ch == " " or ch == "\t" or ch == "\n" or ch == "\r":
                self.pos += 1
            elif ch == "#":
                while self.pos < self.n and self.s[self.pos] != "\n":
                    self.pos += 1
            else:
                break

    def skip_to_eol(self):
        self.skip_ws()
        if self.pos < self.n and self.s[self.pos] == "#":
            while self.pos < self.n and self.s[self.pos] != "\n":
                self.pos += 1
        if self.pos < self.n:
            if self.s[self.pos] == "\r":
                self.pos += 1
            if self.pos < self.n and self.s[self.pos] == "\n":
                self.pos += 1
                return
            raise TOMLDecodeError("Expected newline")

    def parse_escape(self):
        if self.pos >= self.n:
            raise TOMLDecodeError("Unterminated escape")
        ch = self.s[self.pos]
        self.pos += 1
        if ch == "b":
            return "\b"
        if ch == "t":
            return "\t"
        if ch == "n":
            return "\n"
        if ch == "f":
            return "\f"
        if ch == "r":
            return "\r"
        if ch == '"':
            return '"'
        if ch == "\\":
            return "\\"
        if ch == "u":
            if self.pos + 4 > self.n:
                raise TOMLDecodeError("Invalid \\u escape")
            code = int(self.s[self.pos:self.pos + 4], 16)
            self.pos += 4
            return chr(code)
        if ch == "U":
            if self.pos + 8 > self.n:
                raise TOMLDecodeError("Invalid \\U escape")
            code = int(self.s[self.pos:self.pos + 8], 16)
            self.pos += 8
            return chr(code)
        raise TOMLDecodeError("Invalid escape character")

    def parse_basic_string(self):
        if self.s[self.pos:self.pos + 3] == '"""':
            self.pos += 3
            if self.pos < self.n and self.s[self.pos] == "\r":
                self.pos += 1
            if self.pos < self.n and self.s[self.pos] == "\n":
                self.pos += 1
            out = []
            while self.pos < self.n:
                if self.s[self.pos:self.pos + 3] == '"""':
                    self.pos += 3
                    return "".join(out)
                ch = self.s[self.pos]
                if ch == "\\":
                    self.pos += 1
                    if self.pos < self.n and (self.s[self.pos] == "\n" or self.s[self.pos] == "\r" or _is_ws(self.s[self.pos])):
                        while self.pos < self.n and (self.s[self.pos] == "\n" or self.s[self.pos] == "\r" or _is_ws(self.s[self.pos])):
                            self.pos += 1
                        continue
                    out.append(self.parse_escape())
                else:
                    out.append(ch)
                    self.pos += 1
            raise TOMLDecodeError("Unterminated multiline basic string")
        self.pos += 1
        out = []
        while self.pos < self.n:
            ch = self.s[self.pos]
            if ch == '"':
                self.pos += 1
                return "".join(out)
            if ch == "\n":
                raise TOMLDecodeError("Newline in basic string")
            if ch == "\\":
                self.pos += 1
                out.append(self.parse_escape())
            else:
                out.append(ch)
                self.pos += 1
        raise TOMLDecodeError("Unterminated basic string")

    def parse_literal_string(self):
        if self.s[self.pos:self.pos + 3] == "'''":
            self.pos += 3
            if self.pos < self.n and self.s[self.pos] == "\r":
                self.pos += 1
            if self.pos < self.n and self.s[self.pos] == "\n":
                self.pos += 1
            end = self.s.find("'''", self.pos)
            if end < 0:
                raise TOMLDecodeError("Unterminated multiline literal string")
            val = self.s[self.pos:end]
            self.pos = end + 3
            return val
        self.pos += 1
        end = self.s.find("'", self.pos)
        if end < 0:
            raise TOMLDecodeError("Unterminated literal string")
        val = self.s[self.pos:end]
        if "\n" in val:
            raise TOMLDecodeError("Newline in literal string")
        self.pos = end + 1
        return val

    def parse_single_key(self):
        self.skip_ws()
        if self.pos >= self.n:
            raise TOMLDecodeError("Expected key")
        ch = self.s[self.pos]
        if ch == '"':
            return self.parse_basic_string()
        if ch == "'":
            return self.parse_literal_string()
        start = self.pos
        while self.pos < self.n and _is_bare_key_char(self.s[self.pos]):
            self.pos += 1
        if self.pos == start:
            raise TOMLDecodeError("Invalid key character")
        return self.s[start:self.pos]

    def parse_key_path(self):
        keys = [self.parse_single_key()]
        while True:
            self.skip_ws()
            if self.pos < self.n and self.s[self.pos] == ".":
                self.pos += 1
                keys.append(self.parse_single_key())
            else:
                break
        return keys

    def parse_array(self):
        self.pos += 1
        arr = []
        while True:
            self.skip_ws_and_comments()
            if self.pos >= self.n:
                raise TOMLDecodeError("Unterminated array")
            if self.s[self.pos] == "]":
                self.pos += 1
                return arr
            arr.append(self.parse_value())
            self.skip_ws_and_comments()
            if self.pos < self.n and self.s[self.pos] == ",":
                self.pos += 1
            elif self.pos < self.n and self.s[self.pos] == "]":
                self.pos += 1
                return arr
            else:
                raise TOMLDecodeError("Expected ',' or ']' in array")

    def parse_inline_table(self):
        self.pos += 1
        tbl = {}
        self.skip_ws()
        if self.pos < self.n and self.s[self.pos] == "}":
            self.pos += 1
            return tbl
        while True:
            self.skip_ws()
            keys = self.parse_key_path()
            self.skip_ws()
            if self.pos >= self.n or self.s[self.pos] != "=":
                raise TOMLDecodeError("Expected '=' in inline table")
            self.pos += 1
            val = self.parse_value()
            _assign_path(tbl, keys, val)
            self.skip_ws()
            if self.pos < self.n and self.s[self.pos] == ",":
                self.pos += 1
            elif self.pos < self.n and self.s[self.pos] == "}":
                self.pos += 1
                return tbl
            else:
                raise TOMLDecodeError("Expected ',' or '}' in inline table")

    def parse_scalar(self):
        start = self.pos
        while self.pos < self.n:
            ch = self.s[self.pos]
            if ch == "," or ch == "]" or ch == "}" or ch == "#" or ch == "\n" or ch == "\r":
                break
            if ch == " " or ch == "\t":
                if self.pos - start == 10 and len(self.s[start:self.pos]) == 10 and self.s[start + 4] == "-" and self.s[start + 7] == "-":
                    if self.pos + 1 < self.n and _is_digit(self.s[self.pos + 1]):
                        self.pos += 1
                        continue
                break
            self.pos += 1
        tok = self.s[start:self.pos].strip()
        if len(tok) == 0:
            raise TOMLDecodeError("Expected value")
        if tok == "true":
            return True
        if tok == "false":
            return False
        if tok == "inf" or tok == "+inf":
            return float("inf")
        if tok == "-inf":
            return float("-inf")
        if tok == "nan" or tok == "+nan" or tok == "-nan":
            return float("nan")
        if len(tok) == 10 and tok[4] == "-" and tok[7] == "-":
            return datetime.date.fromisoformat(tok)
        if len(tok) >= 8 and tok[2] == ":" and tok[5] == ":":
            h = int(tok[0:2])
            m = int(tok[3:5])
            sec = int(tok[6:8])
            us = 0
            if len(tok) > 9 and tok[8] == ".":
                frac = tok[9:15]
                while len(frac) < 6:
                    frac = frac + "0"
                us = int(frac)
            return datetime.time(h, m, sec, us)
        if len(tok) >= 19 and tok[4] == "-" and tok[7] == "-" and (tok[10] == "T" or tok[10] == "t" or tok[10] == " "):
            norm = tok
            if norm.endswith("Z") or norm.endswith("z"):
                norm = norm[:-1] + "+00:00"
            return datetime.datetime.fromisoformat(norm)
        _chars = []
        for _ch in tok:
            if _ch != "_":
                _chars.append(_ch)
        cleaned = "".join(_chars)
        if len(cleaned) >= 2 and (cleaned[:2] == "0x" or cleaned[:2] == "0X"):
            return int(cleaned, 16)
        if len(cleaned) >= 2 and (cleaned[:2] == "0o" or cleaned[:2] == "0O"):
            return int(cleaned, 8)
        if len(cleaned) >= 2 and (cleaned[:2] == "0b" or cleaned[:2] == "0B"):
            return int(cleaned, 2)
        if ("." in cleaned) or ("e" in cleaned) or ("E" in cleaned):
            return float(cleaned)
        return int(cleaned)

    def parse_value(self):
        self.skip_ws()
        if self.pos >= self.n:
            raise TOMLDecodeError("Expected value")
        ch = self.s[self.pos]
        if ch == '"':
            return self.parse_basic_string()
        if ch == "'":
            return self.parse_literal_string()
        if ch == "[":
            return self.parse_array()
        if ch == "{":
            return self.parse_inline_table()
        return self.parse_scalar()


def _ensure_table(root, keys):
    cur = root
    for k in keys:
        if k not in cur:
            cur[k] = {}
        target = cur[k]
        if isinstance(target, list):
            cur = target[-1]
        elif isinstance(target, dict):
            cur = target
        else:
            raise TOMLDecodeError("Cannot reopen non-table key: " + k)
    return cur


def _ensure_array_table(root, keys):
    cur = _ensure_table(root, keys[:-1])
    last = keys[-1]
    if last not in cur:
        cur[last] = []
    if not isinstance(cur[last], list):
        raise TOMLDecodeError("Key is not an array of tables: " + last)
    entry = {}
    cur[last].append(entry)
    return entry


def _assign_path(table, keys, value):
    cur = table
    for k in keys[:-1]:
        if k not in cur:
            cur[k] = {}
        cur = cur[k]
        if not isinstance(cur, dict):
            raise TOMLDecodeError("Cannot index non-table key: " + k)
    last = keys[-1]
    if last in cur:
        raise TOMLDecodeError("Duplicate key: " + last)
    cur[last] = value


def loads(s):
    if not isinstance(s, str):
        raise TypeError("Expected str object")
    p = _Parser(s)
    root = {}
    cur = root
    while True:
        p.skip_ws_and_comments()
        if p.pos >= p.n:
            break
        if p.s[p.pos] == "[":
            if p.pos + 1 < p.n and p.s[p.pos + 1] == "[":
                p.pos += 2
                keys = p.parse_key_path()
                p.skip_ws()
                if p.s[p.pos:p.pos + 2] != "]]":
                    raise TOMLDecodeError("Expected ']]'")
                p.pos += 2
                p.skip_to_eol()
                cur = _ensure_array_table(root, keys)
            else:
                p.pos += 1
                keys = p.parse_key_path()
                p.skip_ws()
                if p.pos >= p.n or p.s[p.pos] != "]":
                    raise TOMLDecodeError("Expected ']'")
                p.pos += 1
                p.skip_to_eol()
                cur = _ensure_table(root, keys)
        else:
            keys = p.parse_key_path()
            p.skip_ws()
            if p.pos >= p.n or p.s[p.pos] != "=":
                raise TOMLDecodeError("Expected '='")
            p.pos += 1
            val = p.parse_value()
            p.skip_to_eol()
            _assign_path(cur, keys, val)
    return root


def load(fp):
    data = fp.read()
    if not isinstance(data, str):
        data = data.decode("utf-8")
    return loads(data)
"##;

const SUBPROCESS_SRC: &str = r##"
import os
import posix
import signal

PIPE = -1
STDOUT = -2
DEVNULL = -3


class SubprocessError(Exception):
    pass


class CalledProcessError(SubprocessError):
    pass


class TimeoutExpired(SubprocessError):
    pass


class CompletedProcess:
    def __init__(self, args, returncode, stdout=None, stderr=None):
        self.args = args
        self._args = args
        self.returncode = returncode
        self.stdout = stdout
        self.stderr = stderr

    def check_returncode(self):
        if self.returncode != 0:
            raise CalledProcessError("Command " + repr(self._args) + " returned non-zero exit status " + str(self.returncode) + ".")

    def __repr__(self):
        parts = [
            "args=" + repr(self._args),
            "returncode=" + repr(self.returncode),
        ]
        if self.stdout is not None:
            parts.append("stdout=" + repr(self.stdout))
        if self.stderr is not None:
            parts.append("stderr=" + repr(self.stderr))
        return "CompletedProcess(" + ", ".join(parts) + ")"


def _str_replace(text, old, new):
    parts = []
    start = 0
    step = len(old)
    if step == 0:
        return text
    while True:
        idx = text.find(old, start)
        if idx < 0:
            parts.append(text[start:])
            break
        parts.append(text[start:idx])
        parts.append(new)
        start = idx + step
    return "".join(parts)


def _join_bytes(chunks):
    buf = []
    for chunk in chunks:
        for b in chunk:
            buf.append(b)
    return bytes(buf)


def _read_all_fd(fd):
    chunks = []
    while True:
        data = posix.read(fd, 65536)
        if len(data) == 0:
            break
        chunks.append(data)
    return _join_bytes(chunks)


def _write_all_fd(fd, data):
    raw = data
    if isinstance(data, str):
        raw = data.encode("utf-8")
    elif not isinstance(data, bytes):
        raw = bytes(data)
    total = len(raw)
    pos = 0
    while pos < total:
        n = posix.write(fd, raw[pos:])
        if n <= 0:
            break
        pos += n


def _is_exec_file(path):
    try:
        st = posix.stat(path)
        mode = st[0]
        if (mode & 0o170000) != 0o100000:
            return False
        return (mode & 0o111) != 0
    except OSError:
        return False


def _which(name, env=None):
    if "/" in name:
        return name
    path_val = None
    if env is not None and "PATH" in env:
        path_val = env["PATH"]
    else:
        path_val = os.getenv("PATH")
    if path_val is None or len(path_val) == 0:
        path_val = "/usr/bin:/bin"
    for d in path_val.split(":"):
        base = d if len(d) > 0 else "."
        cand = os.path.join(base, name)
        if _is_exec_file(cand):
            return cand
    return name


def _returncode_from_status(status):
    if posix.WIFEXITED(status):
        return posix.WEXITSTATUS(status)
    if posix.WIFSIGNALED(status):
        return -posix.WTERMSIG(status)
    return status


def _decode_output(raw, text_mode, encoding):
    if raw is None:
        return None
    if text_mode:
        if encoding is not None and encoding != "utf-8" and encoding != "utf8" and encoding != "UTF-8":
            raise ValueError("Unsupported encoding: " + str(encoding))
        s = raw.decode("utf-8")
        return _str_replace(_str_replace(s, "\r\n", "\n"), "\r", "\n")
    return raw


def _fd_from_arg(arg):
    if isinstance(arg, int):
        return arg
    return arg.fileno()


def _close_safe(fd):
    if fd is not None and fd >= 0:
        try:
            posix.close(fd)
        except OSError:
            pass


class _PipeHandle:
    def __init__(self, fd, writable, text_mode, encoding):
        self._fd = fd
        self._writable = writable
        self._text = text_mode
        self._encoding = encoding if encoding is not None else "utf-8"
        self.closed = False

    def fileno(self):
        return self._fd

    def write(self, data):
        if self.closed or not self._writable:
            raise ValueError("I/O operation on closed or unreadable pipe")
        if self._text and isinstance(data, str):
            if self._encoding != "utf-8" and self._encoding != "utf8" and self._encoding != "UTF-8":
                raise ValueError("Unsupported encoding: " + str(self._encoding))
            raw = data.encode("utf-8")
        elif isinstance(data, bytes):
            raw = data
        else:
            raw = bytes(data)
        _write_all_fd(self._fd, raw)
        return len(data)

    def read(self, size=-1):
        if self.closed or self._writable:
            raise ValueError("I/O operation on closed or unwritable pipe")
        if size is None or size < 0:
            raw = _read_all_fd(self._fd)
        else:
            raw = posix.read(self._fd, size)
        return _decode_output(raw, self._text, self._encoding)

    def flush(self):
        return None

    def close(self):
        if not self.closed:
            self.closed = True
            _close_safe(self._fd)

    def __enter__(self):
        return self

    def __exit__(self, exc_type, exc_val, exc_tb):
        self.close()
        return False


class Popen:
    def __init__(
        self,
        args,
        bufsize=-1,
        executable=None,
        stdin=None,
        stdout=None,
        stderr=None,
        cwd=None,
        env=None,
        shell=False,
        text=None,
        universal_newlines=None,
        encoding=None,
        errors=None,
    ):
        self.args = args
        self.returncode = None
        self.pid = -1
        self.stdin = None
        self.stdout = None
        self.stderr = None
        self._encoding = encoding if encoding is not None else "utf-8"
        self._text = bool(text) or bool(universal_newlines) or (encoding is not None)

        if shell:
            if isinstance(args, str):
                argv = ["/bin/sh", "-c", args]
            else:
                parts = []
                for a in args:
                    parts.append(str(a))
                argv = ["/bin/sh", "-c"] + parts
        else:
            if isinstance(args, str):
                argv = [args]
            else:
                argv = []
                for a in args:
                    argv.append(str(a))

        prog = executable if executable is not None else argv[0]

        in_r = -1
        in_w = -1
        out_r = -1
        out_w = -1
        err_r = -1
        err_w = -1
        close_in_r = False
        close_out_w = False
        close_err_w = False

        if stdin == PIPE:
            p = posix.pipe()
            in_r = p[0]
            in_w = p[1]
            close_in_r = True
        elif stdin == DEVNULL:
            in_r = posix.open(os.devnull, posix.O_RDONLY)
            close_in_r = True
        elif stdin is not None:
            in_r = _fd_from_arg(stdin)

        if stdout == PIPE:
            p = posix.pipe()
            out_r = p[0]
            out_w = p[1]
            close_out_w = True
        elif stdout == DEVNULL:
            out_w = posix.open(os.devnull, posix.O_WRONLY)
            close_out_w = True
        elif stdout is not None:
            out_w = _fd_from_arg(stdout)

        err_to_out = False
        if stderr == PIPE:
            p = posix.pipe()
            err_r = p[0]
            err_w = p[1]
            close_err_w = True
        elif stderr == STDOUT:
            err_to_out = True
        elif stderr == DEVNULL:
            err_w = posix.open(os.devnull, posix.O_WRONLY)
            close_err_w = True
        elif stderr is not None:
            err_w = _fd_from_arg(stderr)

        pid = posix.fork()
        if pid == 0:
            try:
                if in_r >= 0:
                    if in_r != 0:
                        posix.dup2(in_r, 0)
                    if close_in_r:
                        _close_safe(in_r)
                if in_w >= 0:
                    _close_safe(in_w)

                if out_w >= 0:
                    if out_w != 1:
                        posix.dup2(out_w, 1)
                    if close_out_w:
                        _close_safe(out_w)
                if out_r >= 0:
                    _close_safe(out_r)

                if err_to_out:
                    posix.dup2(1, 2)
                elif err_w >= 0:
                    if err_w != 2:
                        posix.dup2(err_w, 2)
                    if close_err_w:
                        _close_safe(err_w)
                if err_r >= 0:
                    _close_safe(err_r)

                if cwd is not None:
                    os.chdir(cwd)

                if env is not None:
                    env_dict = {}
                    for k in env:
                        env_dict[str(k)] = str(env[k])
                    resolved = _which(prog, env_dict)
                    posix.execve(resolved, argv, env_dict)
                else:
                    if executable is not None and "/" in prog:
                        posix.execv(prog, argv)
                    else:
                        posix.execvp(prog, argv)
            except Exception:
                posix._exit(127)
            posix._exit(127)

        self.pid = pid
        if close_in_r:
            _close_safe(in_r)
        if close_out_w:
            _close_safe(out_w)
        if close_err_w:
            _close_safe(err_w)

        if in_w >= 0:
            self.stdin = _PipeHandle(in_w, True, self._text, self._encoding)
        if out_r >= 0:
            self.stdout = _PipeHandle(out_r, False, self._text, self._encoding)
        if err_r >= 0:
            self.stderr = _PipeHandle(err_r, False, self._text, self._encoding)

    def poll(self):
        if self.returncode is not None:
            return self.returncode
        res = posix.waitpid(self.pid, posix.WNOHANG)
        if res[0] == 0:
            return None
        self.returncode = _returncode_from_status(res[1])
        return self.returncode

    def wait(self, timeout=None):
        if self.returncode is not None:
            return self.returncode
        res = posix.waitpid(self.pid, 0)
        self.returncode = _returncode_from_status(res[1])
        return self.returncode

    def communicate(self, input=None, timeout=None):
        out_data = None
        err_data = None
        if self.stdin is not None:
            if input is not None:
                self.stdin.write(input)
            self.stdin.close()
        if self.stdout is not None:
            out_data = self.stdout.read()
            self.stdout.close()
        if self.stderr is not None:
            err_data = self.stderr.read()
            self.stderr.close()
        self.wait(timeout)
        return (out_data, err_data)

    def send_signal(self, sig):
        if self.returncode is None:
            posix.kill(self.pid, sig)

    def terminate(self):
        self.send_signal(signal.SIGTERM)

    def kill(self):
        self.send_signal(signal.SIGKILL)

    def __enter__(self):
        return self

    def __exit__(self, exc_type, exc_val, exc_tb):
        if self.stdout is not None:
            self.stdout.close()
        if self.stderr is not None:
            self.stderr.close()
        if self.stdin is not None:
            self.stdin.close()
        self.wait()
        return False


def run(
    args,
    stdin=None,
    input=None,
    stdout=None,
    stderr=None,
    capture_output=False,
    shell=False,
    cwd=None,
    timeout=None,
    check=False,
    encoding=None,
    errors=None,
    text=None,
    env=None,
    universal_newlines=None,
    executable=None,
):
    if input is not None:
        if stdin is not None:
            raise ValueError("stdin and input arguments may not both be used.")
        stdin = PIPE
    if capture_output:
        if stdout is not None or stderr is not None:
            raise ValueError("stdout and stderr arguments may not be used with capture_output.")
        stdout = PIPE
        stderr = PIPE

    proc = Popen(
        args,
        executable=executable,
        stdin=stdin,
        stdout=stdout,
        stderr=stderr,
        cwd=cwd,
        env=env,
        shell=shell,
        text=text,
        universal_newlines=universal_newlines,
        encoding=encoding,
        errors=errors,
    )
    pair = proc.communicate(input=input, timeout=timeout)
    out = pair[0]
    err = pair[1]
    rc = proc.returncode
    if check and rc != 0:
        raise CalledProcessError("Command " + repr(args) + " returned non-zero exit status " + str(rc) + ".")
    return CompletedProcess(args, rc, out, err)


def call(args, stdin=None, stdout=None, stderr=None, shell=False, cwd=None, env=None, timeout=None, executable=None):
    return run(
        args,
        stdin=stdin,
        stdout=stdout,
        stderr=stderr,
        shell=shell,
        cwd=cwd,
        env=env,
        timeout=timeout,
        executable=executable,
    ).returncode


def check_call(args, stdin=None, stdout=None, stderr=None, shell=False, cwd=None, env=None, timeout=None, executable=None):
    rc = call(args, stdin=stdin, stdout=stdout, stderr=stderr, shell=shell, cwd=cwd, env=env, timeout=timeout, executable=executable)
    if rc != 0:
        raise CalledProcessError("Command " + repr(args) + " returned non-zero exit status " + str(rc) + ".")
    return 0


def check_output(
    args,
    stdin=None,
    stderr=None,
    shell=False,
    cwd=None,
    env=None,
    timeout=None,
    encoding=None,
    errors=None,
    text=None,
    universal_newlines=None,
    executable=None,
):
    cp = run(
        args,
        stdin=stdin,
        stdout=PIPE,
        stderr=stderr,
        shell=shell,
        cwd=cwd,
        env=env,
        timeout=timeout,
        check=True,
        encoding=encoding,
        errors=errors,
        text=text,
        universal_newlines=universal_newlines,
        executable=executable,
    )
    return cp.stdout
"##;

const LOGGING_SRC: &str = r##"
import io
import os
import sys
import time

CRITICAL = 50
FATAL = 50
ERROR = 40
WARNING = 30
WARN = 30
INFO = 20
DEBUG = 10
NOTSET = 0

_levelToName = {
    CRITICAL: "CRITICAL",
    ERROR: "ERROR",
    WARNING: "WARNING",
    INFO: "INFO",
    DEBUG: "DEBUG",
    NOTSET: "NOTSET",
}

_nameToLevel = {
    "CRITICAL": CRITICAL,
    "FATAL": FATAL,
    "ERROR": ERROR,
    "WARNING": WARNING,
    "WARN": WARNING,
    "INFO": INFO,
    "DEBUG": DEBUG,
    "NOTSET": NOTSET,
}

_startTime = time.time()
BASIC_FORMAT = "%(levelname)s:%(name)s:%(message)s"


def _str_replace(text, old, new):
    parts = []
    start = 0
    step = len(old)
    if step == 0:
        return text
    while True:
        idx = text.find(old, start)
        if idx < 0:
            parts.append(text[start:])
            break
        parts.append(text[start:idx])
        parts.append(new)
        start = idx + step
    return "".join(parts)


def getLevelName(level):
    if isinstance(level, int):
        if level in _levelToName:
            return _levelToName[level]
        return "Level " + str(level)
    if isinstance(level, str):
        if level in _nameToLevel:
            return _nameToLevel[level]
        return "Level " + level
    return "Level " + str(level)


def addLevelName(level, levelName):
    _levelToName[level] = levelName
    _nameToLevel[levelName] = level


def _check_level(level):
    if isinstance(level, int):
        return level
    if isinstance(level, str):
        if level in _nameToLevel:
            return _nameToLevel[level]
        raise ValueError("Unknown level: " + repr(level))
    raise TypeError("Level not an integer or a valid string: " + repr(level))


def _pad2(n):
    if n < 10:
        return "0" + str(n)
    return str(n)


def _pad3(n):
    if n < 10:
        return "00" + str(n)
    if n < 100:
        return "0" + str(n)
    return str(n)


def _civil_from_days(z):
    z = z + 719468
    era = z // 146097 if z >= 0 else (z - 146096) // 146097
    doe = z - era * 146097
    yoe = (doe - doe // 1460 + doe // 36524 - doe // 146096) // 365
    y = yoe + era * 400
    doy = doe - (365 * yoe + yoe // 4 - yoe // 100)
    mp = (5 * doy + 2) // 153
    d = doy - (153 * mp + 2) // 5 + 1
    m = mp + 3 if mp < 10 else mp - 9
    if m <= 2:
        y += 1
    return (y, m, d)


def _format_utc_time(created, datefmt=None):
    secs = int(created)
    msecs = int((created - secs) * 1000.0)
    if msecs < 0:
        msecs = 0
    if msecs >= 1000:
        msecs = 999
    days = secs // 86400
    rem = secs - days * 86400
    hour = rem // 3600
    rem = rem - hour * 3600
    minute = rem // 60
    second = rem - minute * 60
    ymd = _civil_from_days(days)
    y = ymd[0]
    mo = ymd[1]
    d = ymd[2]
    if datefmt is not None:
        out = datefmt
        out = _str_replace(out, "%Y", str(y))
        out = _str_replace(out, "%m", _pad2(mo))
        out = _str_replace(out, "%d", _pad2(d))
        out = _str_replace(out, "%H", _pad2(hour))
        out = _str_replace(out, "%M", _pad2(minute))
        out = _str_replace(out, "%S", _pad2(second))
        return out
    return str(y) + "-" + _pad2(mo) + "-" + _pad2(d) + " " + _pad2(hour) + ":" + _pad2(minute) + ":" + _pad2(second) + "," + _pad3(msecs)


def _percent_format(fmt, args):
    if isinstance(args, tuple) and len(args) == 1 and isinstance(args[0], dict):
        mapping = args[0]
        parts = []
        i = 0
        n = len(fmt)
        while i < n:
            ch = fmt[i]
            if ch == "%" and i + 1 < n:
                nxt = fmt[i + 1]
                if nxt == "%":
                    parts.append("%")
                    i += 2
                    continue
                if nxt == "(":
                    end = fmt.find(")", i + 2)
                    if end >= 0 and end + 1 < n:
                        key = fmt[i + 2:end]
                        spec = fmt[end + 1]
                        if key in mapping:
                            val = mapping[key]
                            if spec == "r":
                                parts.append(repr(val))
                            else:
                                parts.append(str(val))
                            i = end + 2
                            continue
            parts.append(ch)
            i += 1
        return "".join(parts)

    if isinstance(args, tuple) or isinstance(args, list):
        items = args
    else:
        items = (args,)
    parts = []
    i = 0
    n = len(fmt)
    arg_idx = 0
    while i < n:
        ch = fmt[i]
        if ch == "%" and i + 1 < n:
            nxt = fmt[i + 1]
            if nxt == "%":
                parts.append("%")
                i += 2
                continue
            j = i + 1
            while j < n and fmt[j] in "-+ #0123456789.":
                j += 1
            if j < n and fmt[j] in "sdiuxXoefgGcr":
                spec = fmt[j]
                if arg_idx < len(items):
                    val = items[arg_idx]
                    arg_idx += 1
                    if spec == "r":
                        parts.append(repr(val))
                    elif spec == "d" or spec == "i" or spec == "u":
                        parts.append(str(int(val)))
                    else:
                        parts.append(str(val))
                    i = j + 1
                    continue
        parts.append(ch)
        i += 1
    return "".join(parts)


class LogRecord:
    def __init__(self, name, level, pathname, lineno, msg, args, exc_info, func=None, sinfo=None):
        ct = time.time()
        self.name = name
        self.msg = msg
        self.args = args
        self._args = args
        self.levelname = getLevelName(level)
        self.levelno = level
        self.pathname = pathname
        self.filename = os.path.basename(pathname)
        stem = os.path.splitext(self.filename)[0]
        self.module = stem
        self.exc_info = exc_info
        self.exc_text = None
        self.stack_info = sinfo
        self.lineno = lineno
        self.funcName = func
        self.created = ct
        self.msecs = int((ct - int(ct)) * 1000.0)
        self.relativeCreated = (ct - _startTime) * 1000.0
        self.process = os.getpid()
        self.asctime = ""

    def getMessage(self):
        msg = str(self.msg)
        if self._args:
            return _percent_format(msg, self._args)
        return msg


class Formatter:
    def __init__(self, fmt=None, datefmt=None, style="%"):
        if fmt is None:
            if style == "{":
                self._fmt = "{message}"
            elif style == "$":
                self._fmt = "$message"
            else:
                self._fmt = "%(message)s"
        else:
            self._fmt = fmt
        self.datefmt = datefmt
        self._style = style

    def usesTime(self):
        if self._style == "{":
            return "{asctime" in self._fmt
        if self._style == "$":
            return ("$asctime" in self._fmt) or ("${asctime}" in self._fmt)
        return "%(asctime)" in self._fmt

    def formatTime(self, record, datefmt=None):
        df = datefmt if datefmt is not None else self.datefmt
        return _format_utc_time(record.created, df)

    def formatMessage(self, record):
        msg = record.getMessage()
        func = record.funcName if record.funcName is not None else ""
        if self._style == "%":
            out = self._fmt
            out = _str_replace(out, "%(name)s", str(record.name))
            out = _str_replace(out, "%(levelname)s", str(record.levelname))
            out = _str_replace(out, "%(levelno)d", str(record.levelno))
            out = _str_replace(out, "%(levelno)s", str(record.levelno))
            out = _str_replace(out, "%(message)s", msg)
            out = _str_replace(out, "%(asctime)s", str(record.asctime))
            out = _str_replace(out, "%(pathname)s", str(record.pathname))
            out = _str_replace(out, "%(filename)s", str(record.filename))
            out = _str_replace(out, "%(module)s", str(record.module))
            out = _str_replace(out, "%(lineno)d", str(record.lineno))
            out = _str_replace(out, "%(lineno)s", str(record.lineno))
            out = _str_replace(out, "%(funcName)s", str(func))
            out = _str_replace(out, "%(process)d", str(record.process))
            return out
        if self._style == "{":
            out = self._fmt
            out = _str_replace(out, "{name}", str(record.name))
            out = _str_replace(out, "{levelname}", str(record.levelname))
            out = _str_replace(out, "{levelno}", str(record.levelno))
            out = _str_replace(out, "{message}", msg)
            out = _str_replace(out, "{asctime}", str(record.asctime))
            out = _str_replace(out, "{pathname}", str(record.pathname))
            out = _str_replace(out, "{filename}", str(record.filename))
            out = _str_replace(out, "{module}", str(record.module))
            out = _str_replace(out, "{lineno}", str(record.lineno))
            out = _str_replace(out, "{funcName}", str(func))
            out = _str_replace(out, "{process}", str(record.process))
            return out
        if self._style == "$":
            out = self._fmt
            out = _str_replace(out, "${name}", str(record.name))
            out = _str_replace(out, "$name", str(record.name))
            out = _str_replace(out, "${levelname}", str(record.levelname))
            out = _str_replace(out, "$levelname", str(record.levelname))
            out = _str_replace(out, "${levelno}", str(record.levelno))
            out = _str_replace(out, "$levelno", str(record.levelno))
            out = _str_replace(out, "${message}", msg)
            out = _str_replace(out, "$message", msg)
            out = _str_replace(out, "${asctime}", str(record.asctime))
            out = _str_replace(out, "$asctime", str(record.asctime))
            return out
        raise ValueError("Style must be one of: %, {, $")

    def format(self, record):
        if self.usesTime():
            record.asctime = self.formatTime(record, self.datefmt)
        return self.formatMessage(record)


_defaultFormatter = Formatter()


class Filter:
    def __init__(self, name=""):
        self.name = name
        self.nlen = len(name)

    def filter(self, record):
        if self.nlen == 0:
            return True
        if self.name == record.name:
            return True
        if not record.name.startswith(self.name):
            return False
        return record.name[self.nlen] == "."


class Handler:
    def __init__(self, level=0):
        self.level = _check_level(level)
        self.formatter = None
        self.filters = []
        self._name = None

    def get_name(self):
        return self._name

    def set_name(self, name):
        self._name = name

    def setLevel(self, level):
        self.level = _check_level(level)

    def setFormatter(self, fmt):
        self.formatter = fmt

    def addFilter(self, flt):
        if flt not in self.filters:
            self.filters.append(flt)

    def removeFilter(self, flt):
        if flt in self.filters:
            self.filters.remove(flt)

    def filter(self, record):
        for f in self.filters:
            if not f.filter(record):
                return False
        return True

    def format(self, record):
        fmt = self.formatter if self.formatter is not None else _defaultFormatter
        return fmt.format(record)

    def emit(self, record):
        raise NotImplementedError("emit must be implemented by Handler subclasses")

    def handle(self, record):
        rv = self.filter(record)
        if rv:
            self.emit(record)
        return rv

    def flush(self):
        return None

    def close(self):
        return None


class StreamHandler(Handler):
    terminator = "\n"

    def __init__(self, stream=None):
        Handler.__init__(self)
        if stream is None:
            self.stream = sys.stderr
        else:
            self.stream = stream

    def setStream(self, stream):
        result = self.stream
        self.flush()
        self.stream = stream
        return result

    def emit(self, record):
        msg = self.format(record)
        stream = self.stream
        stream.write(msg + self.terminator)
        self.flush()

    def flush(self):
        if self.stream is not None and hasattr(self.stream, "flush"):
            self.stream.flush()


class FileHandler(StreamHandler):
    def __init__(self, filename, mode="a", encoding=None, delay=False):
        self.baseFilename = os.path.abspath(filename)
        self.mode = mode
        self.encoding = encoding if encoding is not None else "utf-8"
        self.delay = delay
        if delay:
            Handler.__init__(self)
            self.stream = None
        else:
            StreamHandler.__init__(self, self._open())

    def _open(self):
        return io.open(self.baseFilename, self.mode, encoding=self.encoding)

    def emit(self, record):
        if self.stream is None:
            self.stream = self._open()
        StreamHandler.emit(self, record)

    def close(self):
        stream = self.stream
        self.stream = None
        if stream is not None:
            stream.flush()
            stream.close()


class NullHandler(Handler):
    def handle(self, record):
        return None

    def emit(self, record):
        return None


class Logger:
    def __init__(self, name, level=0):
        self.name = name
        self.level = _check_level(level)
        self.parent = None
        self.propagate = True
        self.handlers = []
        self.filters = []
        self.disabled = False

    def setLevel(self, level):
        self.level = _check_level(level)

    def getEffectiveLevel(self):
        logger = self
        while logger is not None:
            if logger.level != NOTSET:
                return logger.level
            logger = logger.parent
        return NOTSET

    def isEnabledFor(self, level):
        if self.disabled:
            return False
        return level >= self.getEffectiveLevel()

    def addFilter(self, flt):
        if flt not in self.filters:
            self.filters.append(flt)

    def removeFilter(self, flt):
        if flt in self.filters:
            self.filters.remove(flt)

    def filter(self, record):
        for f in self.filters:
            if not f.filter(record):
                return False
        return True

    def addHandler(self, hdlr):
        if hdlr not in self.handlers:
            self.handlers.append(hdlr)

    def removeHandler(self, hdlr):
        if hdlr in self.handlers:
            self.handlers.remove(hdlr)

    def hasHandlers(self):
        c = self
        while c is not None:
            if len(c.handlers) > 0:
                return True
            if not c.propagate:
                break
            c = c.parent
        return False

    def getChild(self, suffix):
        if self.name == "root":
            return getLogger(suffix)
        return getLogger(self.name + "." + suffix)

    def makeRecord(self, name, level, fn, lno, msg, args, exc_info, func=None, extra=None, sinfo=None):
        return LogRecord(name, level, fn, lno, msg, args, exc_info, func=func, sinfo=sinfo)

    def callHandlers(self, record):
        c = self
        while c is not None:
            for hdlr in c.handlers:
                if record.levelno >= hdlr.level:
                    hdlr.handle(record)
            if not c.propagate:
                break
            c = c.parent

    def handle(self, record):
        if not self.disabled and self.filter(record):
            self.callHandlers(record)

    def _log(self, level, msg, args, exc_info=None, extra=None, stack_info=False):
        record = self.makeRecord(self.name, level, "(unknown)", 0, msg, args, exc_info)
        self.handle(record)

    def debug(self, msg, *args):
        if self.isEnabledFor(DEBUG):
            self._log(DEBUG, msg, args)

    def info(self, msg, *args):
        if self.isEnabledFor(INFO):
            self._log(INFO, msg, args)

    def warning(self, msg, *args):
        if self.isEnabledFor(WARNING):
            self._log(WARNING, msg, args)

    def warn(self, msg, *args):
        self.warning(msg, *args)

    def error(self, msg, *args):
        if self.isEnabledFor(ERROR):
            self._log(ERROR, msg, args)

    def critical(self, msg, *args):
        if self.isEnabledFor(CRITICAL):
            self._log(CRITICAL, msg, args)

    def fatal(self, msg, *args):
        self.critical(msg, *args)

    def exception(self, msg, *args):
        if self.isEnabledFor(ERROR):
            self._log(ERROR, msg, args)

    def log(self, level, msg, *args):
        lvl = _check_level(level)
        if self.isEnabledFor(lvl):
            self._log(lvl, msg, args)


root = Logger("root", WARNING)
_loggers = {}


def _fixup_parents(logger):
    name = logger.name
    i = name.rfind(".")
    rv = None
    while i > 0 and rv is None:
        substr = name[:i]
        if substr in _loggers:
            rv = _loggers[substr]
        else:
            i = substr.rfind(".")
    if rv is None:
        rv = root
    logger.parent = rv


def _fixup_children(parent):
    prefix = parent.name + "."
    for name in _loggers:
        child = _loggers[name]
        if name.startswith(prefix):
            if child.parent is None or child.parent is root or len(child.parent.name) < len(parent.name):
                child.parent = parent


def getLogger(name=None):
    if name is None or len(name) == 0 or name == "root":
        return root
    if name in _loggers:
        return _loggers[name]
    logger = Logger(name, NOTSET)
    _loggers[name] = logger
    _fixup_parents(logger)
    _fixup_children(logger)
    return logger


def basicConfig(
    filename=None,
    filemode="a",
    format=None,
    datefmt=None,
    style="%",
    level=None,
    stream=None,
    handlers=None,
    force=False,
):
    if force:
        for h in list(root.handlers):
            root.removeHandler(h)
            h.close()
    if len(root.handlers) == 0:
        if handlers is not None and (filename is not None or stream is not None):
            raise ValueError("'stream' or 'filename' should not be specified together with 'handlers'")
        if handlers is None:
            if filename is not None:
                h = FileHandler(filename, filemode)
            else:
                h = StreamHandler(stream)
            handlers = [h]
        fmt_str = format if format is not None else BASIC_FORMAT
        fmt = Formatter(fmt_str, datefmt, style)
        for h in handlers:
            if h.formatter is None:
                h.setFormatter(fmt)
            root.addHandler(h)
    if level is not None:
        root.setLevel(level)


def debug(msg, *args):
    if len(root.handlers) == 0:
        basicConfig()
    root.debug(msg, *args)


def info(msg, *args):
    if len(root.handlers) == 0:
        basicConfig()
    root.info(msg, *args)


def warning(msg, *args):
    if len(root.handlers) == 0:
        basicConfig()
    root.warning(msg, *args)


def warn(msg, *args):
    warning(msg, *args)


def error(msg, *args):
    if len(root.handlers) == 0:
        basicConfig()
    root.error(msg, *args)


def critical(msg, *args):
    if len(root.handlers) == 0:
        basicConfig()
    root.critical(msg, *args)


def fatal(msg, *args):
    critical(msg, *args)


def exception(msg, *args):
    if len(root.handlers) == 0:
        basicConfig()
    root.exception(msg, *args)


def log(level, msg, *args):
    if len(root.handlers) == 0:
        basicConfig()
    root.log(level, msg, *args)
"##;

const ZIPFILE_SRC: &str = r##"
import io
import os
import posix
import struct
import zlib

ZIP_STORED = 0
ZIP_DEFLATED = 8
ZIP64_LIMIT = 2147483647

_LOCAL_SIG = 0x04034B50
_CD_SIG = 0x02014B50
_EOCD_SIG = 0x06054B50


class BadZipFile(Exception):
    pass


class LargeZipFile(Exception):
    pass


def _join_bytes(chunks):
    buf = []
    for chunk in chunks:
        for b in chunk:
            buf.append(b)
    return bytes(buf)


def _to_bytes(data):
    if isinstance(data, str):
        return data.encode("utf-8")
    if isinstance(data, bytes):
        return data
    return bytes(data)


def _makedirs(path):
    if len(path) == 0:
        return
    parts = path.split("/")
    cur = "/" if path.startswith("/") else ""
    for part in parts:
        if len(part) == 0 or part == ".":
            continue
        if len(cur) == 0 or cur == "/":
            cur = cur + part
        else:
            cur = cur + "/" + part
        try:
            st = posix.stat(cur)
            if (st[0] & 0o170000) != 0o040000:
                raise OSError("Path exists and is not a directory: " + cur)
        except OSError:
            os.mkdir(cur)


def _find_eocd(data):
    n = len(data)
    if n < 22:
        return -1
    limit = n - 65557
    if limit < 0:
        limit = 0
    pos = n - 22
    while pos >= limit:
        if data[pos] == 0x50 and data[pos + 1] == 0x4B and data[pos + 2] == 0x05 and data[pos + 3] == 0x06:
            return pos
        pos -= 1
    return -1


def _dos_date_time(dt):
    year = dt[0]
    month = dt[1]
    day = dt[2]
    hour = dt[3]
    minute = dt[4]
    second = dt[5]
    if year < 1980:
        year = 1980
    dosdate = ((year - 1980) << 9) | (month << 5) | day
    dostime = (hour << 11) | (minute << 5) | (second // 2)
    return (dostime, dosdate)


def _unpack_dos_dt(dostime, dosdate):
    year = ((dosdate >> 9) & 0x7F) + 1980
    month = (dosdate >> 5) & 0x0F
    day = dosdate & 0x1F
    hour = (dostime >> 11) & 0x1F
    minute = (dostime >> 5) & 0x3F
    second = (dostime & 0x1F) * 2
    return (year, month, day, hour, minute, second)


class ZipInfo:
    def __init__(self, filename="NoName", date_time=None):
        self.filename = filename
        if date_time is None:
            self.date_time = (1980, 1, 1, 0, 0, 0)
        else:
            self.date_time = date_time
        self.compress_type = ZIP_STORED
        self.comment = bytes([])
        self.extra = bytes([])
        self.create_system = 3
        self.create_version = 20
        self.extract_version = 20
        self.reserved = 0
        self.flag_bits = 0
        self.volume = 0
        self.internal_attr = 0
        self.external_attr = 0
        self.header_offset = 0
        self.CRC = 0
        self.compress_size = 0
        self.file_size = 0

    def is_dir(self):
        return self.filename.endswith("/")


class ZipFile:
    def __init__(self, file, mode="r", compression=0, allowZip64=True, compresslevel=None):
        is_path = isinstance(file, str)
        self.filename = file if is_path else None
        self.mode = mode
        self.compression = compression
        self.compresslevel = compresslevel
        self._allowZip64 = allowZip64
        if not is_path:
            self._fileobj = file
        self._closed = False
        self._modified = False
        self.comment = bytes([])
        self._infos = []
        self._by_name = {}
        self._raw_data = {}

        if mode == "r":
            if is_path:
                with io.open(file, "rb") as f:
                    data = f.read()
            else:
                data = file.read()
            self._load_archive(data)
        elif mode == "a":
            exists = False
            data = bytes([])
            if is_path:
                try:
                    with io.open(file, "rb") as f:
                        data = f.read()
                    exists = True
                except OSError:
                    exists = False
            else:
                data = file.read()
                exists = len(data) > 0
            if exists and len(data) > 0:
                self._load_archive(data)
        elif mode == "w" or mode == "x":
            if mode == "x" and self.filename is not None:
                if os.path.exists(self.filename):
                    raise OSError("File exists: " + self.filename)
            self._modified = True
        else:
            raise ValueError("ZipFile requires mode 'r', 'w', 'x', or 'a'")

    def _load_archive(self, data):
        eocd_pos = _find_eocd(data)
        if eocd_pos < 0:
            raise BadZipFile("File is not a zip file")
        eocd = struct.unpack("<IHHHHIIH", data[eocd_pos:eocd_pos + 22])
        entries_count = eocd[4]
        cd_size = eocd[5]
        cd_offset = eocd[6]
        comment_len = eocd[7]
        if eocd_pos + 22 + comment_len <= len(data):
            self.comment = data[eocd_pos + 22:eocd_pos + 22 + comment_len]
        if cd_offset + cd_size > len(data):
            raise BadZipFile("Truncated central directory")
        pos = cd_offset
        i = 0
        while i < entries_count:
            if pos + 46 > len(data):
                raise BadZipFile("Truncated central directory entry")
            hdr = struct.unpack("<IHHHHHHIIIHHHHHII", data[pos:pos + 46])
            if hdr[0] != _CD_SIG:
                raise BadZipFile("Bad magic number for central directory")
            fn_len = hdr[10]
            ex_len = hdr[11]
            cm_len = hdr[12]
            name_bytes = data[pos + 46:pos + 46 + fn_len]
            extra_bytes = data[pos + 46 + fn_len:pos + 46 + fn_len + ex_len]
            comment_bytes = data[pos + 46 + fn_len + ex_len:pos + 46 + fn_len + ex_len + cm_len]
            pos = pos + 46 + fn_len + ex_len + cm_len

            info = ZipInfo(name_bytes.decode("utf-8"), _unpack_dos_dt(hdr[5], hdr[6]))
            info.create_version = hdr[1] & 0xFF
            info.create_system = (hdr[1] >> 8) & 0xFF
            info.extract_version = hdr[2]
            info.flag_bits = hdr[3]
            info.compress_type = hdr[4]
            info.CRC = hdr[7]
            info.compress_size = hdr[8]
            info.file_size = hdr[9]
            info.extra = extra_bytes
            info.comment = comment_bytes
            info.volume = hdr[13]
            info.internal_attr = hdr[14]
            info.external_attr = hdr[15]
            info.header_offset = hdr[16]

            lpos = info.header_offset
            if lpos + 30 > len(data):
                raise BadZipFile("Truncated local file header")
            lhdr = struct.unpack("<IHHHHHIIIHH", data[lpos:lpos + 30])
            if lhdr[0] != _LOCAL_SIG:
                raise BadZipFile("Bad magic number for file header")
            lfn_len = lhdr[9]
            lex_len = lhdr[10]
            dstart = lpos + 30 + lfn_len + lex_len
            dend = dstart + info.compress_size
            if dend > len(data):
                raise BadZipFile("Truncated file data")

            self._infos.append(info)
            self._by_name[info.filename] = info
            self._raw_data[info.filename] = data[dstart:dend]
            i += 1

    def namelist(self):
        names = []
        for info in self._infos:
            names.append(info.filename)
        return names

    def infolist(self):
        return list(self._infos)

    def getinfo(self, name):
        if name not in self._by_name:
            raise KeyError("There is no item named " + repr(name) + " in the archive")
        return self._by_name[name]

    def read(self, name, pwd=None):
        if isinstance(name, ZipInfo):
            info = name
        else:
            info = self.getinfo(name)
        raw = self._raw_data[info.filename]
        if info.compress_type == ZIP_STORED:
            out = raw
        elif info.compress_type == ZIP_DEFLATED:
            out = zlib.decompress(raw, -15)
        else:
            raise NotImplementedError("Unsupported compression method: " + str(info.compress_type))
        crc = zlib.crc32(out) & 0xFFFFFFFF
        if crc != (info.CRC & 0xFFFFFFFF):
            raise BadZipFile("Bad CRC-32 for file " + repr(info.filename))
        return out

    def writestr(self, zinfo_or_arcname, data, compress_type=None, compresslevel=None):
        if self._closed:
            raise ValueError("Attempt to write to ZIP archive that was already closed")
        if self.mode == "r":
            raise ValueError("Attempt to write to ZIP archive opened in read mode")
        if isinstance(zinfo_or_arcname, ZipInfo):
            info = zinfo_or_arcname
        else:
            info = ZipInfo(zinfo_or_arcname)
            info.compress_type = self.compression
        if compress_type is not None:
            info.compress_type = compress_type
        raw = _to_bytes(data)
        info.file_size = len(raw)
        info.CRC = zlib.crc32(raw) & 0xFFFFFFFF
        lvl = compresslevel if compresslevel is not None else self.compresslevel
        if lvl is None:
            lvl = -1
        if info.compress_type == ZIP_STORED:
            comp = raw
        elif info.compress_type == ZIP_DEFLATED:
            comp = zlib.compress(raw, lvl, -15)
        else:
            raise NotImplementedError("Unsupported compression method: " + str(info.compress_type))
        info.compress_size = len(comp)
        if info.filename in self._by_name:
            idx = 0
            while idx < len(self._infos):
                if self._infos[idx].filename == info.filename:
                    self._infos[idx] = info
                    break
                idx += 1
        else:
            self._infos.append(info)
        self._by_name[info.filename] = info
        self._raw_data[info.filename] = comp
        self._modified = True

    def write(self, filename, arcname=None, compress_type=None, compresslevel=None):
        name = arcname if arcname is not None else filename
        st = posix.stat(filename)
        if (st[0] & 0o170000) == 0o040000:
            if not name.endswith("/"):
                name = name + "/"
            info = ZipInfo(name)
            info.compress_type = ZIP_STORED
            self.writestr(info, bytes([]))
            return
        with io.open(filename, "rb") as f:
            data = f.read()
        info = ZipInfo(name)
        info.compress_type = compress_type if compress_type is not None else self.compression
        self.writestr(info, data, compress_type=info.compress_type, compresslevel=compresslevel)

    def extract(self, member, path=None, pwd=None):
        if isinstance(member, ZipInfo):
            info = member
        else:
            info = self.getinfo(member)
        base = path if path is not None else os.getcwd()
        rel = info.filename
        while rel.startswith("/"):
            rel = rel[1:]
        target = os.path.join(base, rel)
        if info.is_dir():
            _makedirs(target)
            return target
        parent = os.path.dirname(target)
        if len(parent) > 0:
            _makedirs(parent)
        data = self.read(info, pwd=pwd)
        with io.open(target, "wb") as f:
            f.write(data)
        return target

    def extractall(self, path=None, members=None, pwd=None):
        items = members if members is not None else self._infos
        for item in items:
            self.extract(item, path=path, pwd=pwd)

    def testzip(self):
        for info in self._infos:
            try:
                self.read(info)
            except BadZipFile:
                return info.filename
        return None

    def _build_archive(self):
        chunks = []
        cd_chunks = []
        offset = 0
        for info in self._infos:
            name_b = info.filename.encode("utf-8")
            comp = self._raw_data[info.filename]
            dt = _dos_date_time(info.date_time)
            dostime = dt[0]
            dosdate = dt[1]
            info.header_offset = offset
            local_hdr = struct.pack(
                "<IHHHHHIIIHH",
                _LOCAL_SIG,
                info.extract_version,
                info.flag_bits,
                info.compress_type,
                dostime,
                dosdate,
                info.CRC & 0xFFFFFFFF,
                len(comp),
                info.file_size,
                len(name_b),
                len(info.extra),
            )
            chunks.append(local_hdr)
            chunks.append(name_b)
            chunks.append(info.extra)
            chunks.append(comp)
            offset = offset + len(local_hdr) + len(name_b) + len(info.extra) + len(comp)

            ver_made = ((info.create_system & 0xFF) << 8) | (info.create_version & 0xFF)
            cd_hdr = struct.pack(
                "<IHHHHHHIIIHHHHHII",
                _CD_SIG,
                ver_made,
                info.extract_version,
                info.flag_bits,
                info.compress_type,
                dostime,
                dosdate,
                info.CRC & 0xFFFFFFFF,
                len(comp),
                info.file_size,
                len(name_b),
                len(info.extra),
                len(info.comment),
                info.volume,
                info.internal_attr,
                info.external_attr,
                info.header_offset,
            )
            cd_chunks.append(cd_hdr)
            cd_chunks.append(name_b)
            cd_chunks.append(info.extra)
            cd_chunks.append(info.comment)

        cd_data = _join_bytes(cd_chunks)
        cd_offset = offset
        count = len(self._infos)
        eocd = struct.pack(
            "<IHHHHIIH",
            _EOCD_SIG,
            0,
            0,
            count,
            count,
            len(cd_data),
            cd_offset,
            len(self.comment),
        )
        chunks.append(cd_data)
        chunks.append(eocd)
        chunks.append(self.comment)
        return _join_bytes(chunks)

    def close(self):
        if self._closed:
            return
        self._closed = True
        if self._modified:
            blob = self._build_archive()
            if self.filename is not None:
                with io.open(self.filename, "wb") as f:
                    f.write(blob)
            else:
                self._fileobj.write(blob)

    def __enter__(self):
        return self

    def __exit__(self, exc_type, exc_val, exc_tb):
        self.close()
        return False


def is_zipfile(filename):
    try:
        if isinstance(filename, str):
            with io.open(filename, "rb") as f:
                data = f.read()
        else:
            pos = filename.tell()
            data = filename.read()
            filename.seek(pos)
        return _find_eocd(data) >= 0
    except Exception:
        return False
"##;

const TARFILE_SRC: &str = r##"
import io
import os
import posix
import zlib

REGTYPE = bytes([48])
AREGTYPE = bytes([0])
LNKTYPE = bytes([49])
SYMTYPE = bytes([50])
CHRTYPE = bytes([51])
BLKTYPE = bytes([52])
DIRTYPE = bytes([53])
FIFOTYPE = bytes([54])

BLOCKSIZE = 512
RECORDSIZE = 10240
USTAR_FORMAT = 0
GNU_FORMAT = 1
DEFAULT_FORMAT = 1
ENCODING = "utf-8"


class TarError(Exception):
    pass


class ReadError(TarError):
    pass


class CompressionError(TarError):
    pass


def _join_bytes(chunks):
    buf = []
    for chunk in chunks:
        for b in chunk:
            buf.append(b)
    return bytes(buf)


def _to_bytes(data):
    if isinstance(data, str):
        return data.encode("utf-8")
    if isinstance(data, bytes):
        return data
    return bytes(data)


def _makedirs(path):
    if len(path) == 0:
        return
    parts = path.split("/")
    cur = "/" if path.startswith("/") else ""
    for part in parts:
        if len(part) == 0 or part == ".":
            continue
        if len(cur) == 0 or cur == "/":
            cur = cur + part
        else:
            cur = cur + "/" + part
        try:
            st = posix.stat(cur)
            if (st[0] & 0o170000) != 0o040000:
                raise OSError("Path exists and is not a directory: " + cur)
        except OSError:
            os.mkdir(cur)


def _is_zero_block(block):
    for b in block:
        if b != 0:
            return False
    return True


def _strip_nul_field(raw):
    end = len(raw)
    i = 0
    while i < end:
        if raw[i] == 0:
            end = i
            break
        i += 1
    return raw[:end].decode("utf-8")


def _parse_octal(raw):
    s = ""
    for b in raw:
        if b == 0:
            break
        if b == 32:
            if len(s) > 0:
                break
            continue
        s = s + chr(b)
    if len(s) == 0:
        return 0
    val = 0
    for ch in s:
        d = ord(ch) - 48
        if d < 0 or d > 7:
            raise ReadError("Invalid octal field in tar header")
        val = val * 8 + d
    return val


def _format_octal(val, length):
    if val < 0:
        val = 0
    digits = ""
    if val == 0:
        digits = "0"
    else:
        v = val
        while v > 0:
            digits = chr(48 + (v & 7)) + digits
            v = v >> 3
    pad_len = length - 1 - len(digits)
    if pad_len < 0:
        pad_len = 0
    s = ("0" * pad_len) + digits
    buf = []
    for ch in s:
        buf.append(ord(ch))
    buf.append(0)
    while len(buf) < length:
        buf.append(0)
    return buf[:length]


def _write_field(hdr, offset, length, text):
    raw = text.encode("utf-8")
    n = len(raw)
    if n > length:
        n = length
    i = 0
    while i < n:
        hdr[offset + i] = raw[i]
        i += 1


def _calc_checksum(block):
    total = 0
    i = 0
    while i < 512:
        if i >= 148 and i < 156:
            total += 32
        else:
            total += block[i]
        i += 1
    return total


class _TarMemberReader:
    def __init__(self, data):
        self._data = data
        self._pos = 0
        self.closed = False

    def read(self, size=-1):
        if self.closed:
            raise ValueError("I/O operation on closed file")
        if size is None or size < 0:
            out = self._data[self._pos:]
            self._pos = len(self._data)
            return out
        out = self._data[self._pos:self._pos + size]
        self._pos += len(out)
        return out

    def readline(self):
        if self.closed:
            raise ValueError("I/O operation on closed file")
        n = len(self._data)
        if self._pos >= n:
            return bytes([])
        i = self._pos
        while i < n:
            if self._data[i] == 10:
                out = self._data[self._pos:i + 1]
                self._pos = i + 1
                return out
            i += 1
        out = self._data[self._pos:]
        self._pos = n
        return out

    def close(self):
        self.closed = True

    def __enter__(self):
        return self

    def __exit__(self, exc_type, exc_val, exc_tb):
        self.close()
        return False


class TarInfo:
    def __init__(self, name=""):
        self.name = name
        self.mode = 0o644
        self.uid = 0
        self.gid = 0
        self.size = 0
        self.mtime = 0
        self.chksum = 0
        self.type = REGTYPE
        self.linkname = ""
        self.uname = ""
        self.gname = ""
        self.devmajor = 0
        self.devminor = 0
        self.offset = 0
        self.offset_data = 0

    def isfile(self):
        return self.type == REGTYPE or self.type == AREGTYPE

    def isreg(self):
        return self.isfile()

    def isdir(self):
        return self.type == DIRTYPE

    def issym(self):
        return self.type == SYMTYPE

    def islnk(self):
        return self.type == LNKTYPE

    def tobuf(self, format=1, encoding="utf-8", errors="surrogateescape"):
        hdr = [0] * 512
        _write_field(hdr, 0, 100, self.name)
        mode_b = _format_octal(self.mode & 0o7777, 8)
        uid_b = _format_octal(self.uid, 8)
        gid_b = _format_octal(self.gid, 8)
        size_b = _format_octal(self.size, 12)
        mtime_b = _format_octal(int(self.mtime), 12)
        i = 0
        while i < 8:
            hdr[100 + i] = mode_b[i]
            hdr[108 + i] = uid_b[i]
            hdr[116 + i] = gid_b[i]
            i += 1
        i = 0
        while i < 12:
            hdr[124 + i] = size_b[i]
            hdr[136 + i] = mtime_b[i]
            i += 1
        t = self.type
        if isinstance(t, str):
            hdr[156] = ord(t[0])
        elif len(t) > 0:
            hdr[156] = t[0]
        else:
            hdr[156] = 48
        _write_field(hdr, 157, 100, self.linkname)
        _write_field(hdr, 257, 6, "ustar")
        hdr[262] = 0
        hdr[263] = 48
        hdr[264] = 48
        _write_field(hdr, 265, 32, self.uname)
        _write_field(hdr, 297, 32, self.gname)
        dmaj = _format_octal(self.devmajor, 8)
        dmin = _format_octal(self.devminor, 8)
        i = 0
        while i < 8:
            hdr[329 + i] = dmaj[i]
            hdr[337 + i] = dmin[i]
            i += 1
        chksum = _calc_checksum(hdr)
        chk_b = _format_octal(chksum, 7)
        i = 0
        while i < 7:
            hdr[148 + i] = chk_b[i]
            i += 1
        hdr[155] = 32
        return bytes(hdr)


def _parse_header(block, offset):
    if len(block) < 512 or _is_zero_block(block):
        return None
    stored = _parse_octal(block[148:156])
    computed = _calc_checksum(block)
    if stored != computed:
        raise ReadError("Invalid tar header checksum")
    info = TarInfo()
    name = _strip_nul_field(block[0:100])
    prefix = _strip_nul_field(block[345:500])
    if len(prefix) > 0 and block[257:262] == bytes([117, 115, 116, 97, 114]):
        info.name = prefix + "/" + name
    else:
        info.name = name
    info.mode = _parse_octal(block[100:108])
    info.uid = _parse_octal(block[108:116])
    info.gid = _parse_octal(block[116:124])
    info.size = _parse_octal(block[124:136])
    info.mtime = _parse_octal(block[136:148])
    info.chksum = stored
    info.type = bytes([block[156]])
    if info.type == AREGTYPE:
        if info.name.endswith("/"):
            info.type = DIRTYPE
        else:
            info.type = REGTYPE
    info.linkname = _strip_nul_field(block[157:257])
    info.uname = _strip_nul_field(block[265:297])
    info.gname = _strip_nul_field(block[297:329])
    info.devmajor = _parse_octal(block[329:337])
    info.devminor = _parse_octal(block[337:345])
    info.offset = offset
    info.offset_data = offset + 512
    return info


class TarFile:
    def __init__(self, name=None, mode="r", fileobj=None, format=1, compresslevel=9):
        self.name = name
        self.mode = mode
        self.format = format
        self._fileobj = fileobj
        self._compresslevel = compresslevel
        self._closed = False
        self._members = []
        self._by_name = {}
        self._data_map = {}
        self._chunks = []

        parts = mode.split(":")
        base_mode = parts[0]
        comp = parts[1] if len(parts) > 1 else ""
        if base_mode != "r" and base_mode != "w" and base_mode != "x":
            raise ValueError("Unsupported tarfile mode: " + repr(mode))
        if comp != "" and comp != "gz" and comp != "*":
            raise CompressionError("Unsupported compression: " + repr(comp))
        self._write_mode = (base_mode == "w" or base_mode == "x")
        self._gzip = (comp == "gz")

        if base_mode == "x" and name is not None and os.path.exists(name):
            raise OSError("File exists: " + name)

        if not self._write_mode:
            if fileobj is not None:
                raw = fileobj.read()
            elif name is not None:
                with io.open(name, "rb") as f:
                    raw = f.read()
            else:
                raise ValueError("TarFile requires a name or fileobj")
            is_gz = (comp == "gz") or ((comp == "" or comp == "*") and len(raw) >= 2 and raw[0] == 0x1F and raw[1] == 0x8B)
            if is_gz:
                raw = zlib.decompress(raw, 16 + zlib.MAX_WBITS)
            self._load(raw)

    def _load(self, data):
        pos = 0
        n = len(data)
        while pos + 512 <= n:
            block = data[pos:pos + 512]
            if _is_zero_block(block):
                break
            info = _parse_header(block, pos)
            if info is None:
                break
            dstart = pos + 512
            dend = dstart + info.size
            if dend > n:
                raise ReadError("Truncated tar archive")
            self._members.append(info)
            self._by_name[info.name] = info
            self._data_map[info.name] = data[dstart:dend]
            padded = ((info.size + 511) // 512) * 512
            pos = dstart + padded

    def getmembers(self):
        return list(self._members)

    def getnames(self):
        names = []
        for m in self._members:
            names.append(m.name)
        return names

    def getmember(self, name):
        if name not in self._by_name:
            raise KeyError("filename " + repr(name) + " not found")
        return self._by_name[name]

    def extractfile(self, member):
        if isinstance(member, TarInfo):
            info = member
        else:
            info = self.getmember(member)
        if not info.isfile():
            return None
        return _TarMemberReader(self._data_map[info.name])

    def extract(self, member, path=".", set_attrs=True):
        if isinstance(member, TarInfo):
            info = member
        else:
            info = self.getmember(member)
        rel = info.name
        while rel.startswith("/"):
            rel = rel[1:]
        target = os.path.join(path, rel)
        if info.isdir():
            _makedirs(target)
        elif info.issym():
            parent = os.path.dirname(target)
            if len(parent) > 0:
                _makedirs(parent)
            os.symlink(info.linkname, target)
        elif info.isfile():
            parent = os.path.dirname(target)
            if len(parent) > 0:
                _makedirs(parent)
            with io.open(target, "wb") as f:
                f.write(self._data_map[info.name])
            if set_attrs:
                try:
                    os.chmod(target, info.mode)
                except OSError:
                    pass

    def extractall(self, path=".", members=None):
        items = members if members is not None else self._members
        for item in items:
            self.extract(item, path=path)

    def gettarinfo(self, name=None, arcname=None, fileobj=None):
        if name is None and fileobj is not None:
            return TarInfo("")
        if arcname is None:
            arcname = name
        st = posix.lstat(name)
        info = TarInfo(arcname)
        info.mode = st[0] & 0o7777
        info.uid = st[4]
        info.gid = st[5]
        info.mtime = int(st[8])
        ftype = st[0] & 0o170000
        if ftype == 0o040000:
            info.type = DIRTYPE
            info.size = 0
        elif ftype == 0o120000:
            info.type = SYMTYPE
            info.linkname = os.readlink(name)
            info.size = 0
        else:
            info.type = REGTYPE
            info.size = st[6]
        return info

    def addfile(self, tarinfo, fileobj=None):
        if self._closed:
            raise ValueError("I/O operation on closed TarFile")
        if not self._write_mode:
            raise ValueError("Cannot add to TarFile opened for reading")
        data = bytes([])
        if fileobj is not None and tarinfo.size > 0:
            data = _to_bytes(fileobj.read(tarinfo.size))
            tarinfo.size = len(data)
        self._chunks.append(tarinfo.tobuf(self.format))
        if len(data) > 0:
            self._chunks.append(data)
            rem = len(data) % 512
            if rem != 0:
                self._chunks.append(bytes([0] * (512 - rem)))
        self._members.append(tarinfo)
        self._by_name[tarinfo.name] = tarinfo
        self._data_map[tarinfo.name] = data

    def add(self, name, arcname=None, recursive=True):
        if arcname is None:
            arcname = name
        info = self.gettarinfo(name, arcname)
        if info.isfile():
            with io.open(name, "rb") as f:
                self.addfile(info, f)
        elif info.isdir():
            self.addfile(info)
            if recursive:
                for entry in sorted(os.listdir(name)):
                    child_path = os.path.join(name, entry)
                    child_arc = os.path.join(arcname, entry)
                    self.add(child_path, child_arc, recursive=True)
        else:
            self.addfile(info)

    def close(self):
        if self._closed:
            return
        self._closed = True
        if self._write_mode:
            self._chunks.append(bytes([0] * 1024))
            raw = _join_bytes(self._chunks)
            if self._gzip:
                raw = zlib.compress(raw, self._compresslevel, 16 + zlib.MAX_WBITS)
            if self._fileobj is not None:
                self._fileobj.write(raw)
            elif self.name is not None:
                with io.open(self.name, "wb") as f:
                    f.write(raw)

    def __enter__(self):
        return self

    def __exit__(self, exc_type, exc_val, exc_tb):
        self.close()
        return False


def open(name=None, mode="r", fileobj=None, bufsize=10240, compresslevel=9):
    return TarFile(name=name, mode=mode, fileobj=fileobj, compresslevel=compresslevel)


def is_tarfile(name):
    try:
        with TarFile(name, "r:*") as tf:
            return len(tf.getmembers()) >= 0
    except Exception:
        return False
"##;

const SOCKET_SRC: &str = r##"
import _socket

AF_UNSPEC = _socket.const("AF_UNSPEC")
AF_INET = _socket.const("AF_INET")
AF_INET6 = _socket.const("AF_INET6")
AF_UNIX = _socket.const("AF_UNIX")
SOCK_STREAM = _socket.const("SOCK_STREAM")
SOCK_DGRAM = _socket.const("SOCK_DGRAM")
SOCK_RAW = _socket.const("SOCK_RAW")
IPPROTO_IP = _socket.const("IPPROTO_IP")
IPPROTO_TCP = _socket.const("IPPROTO_TCP")
IPPROTO_UDP = _socket.const("IPPROTO_UDP")
SOL_SOCKET = _socket.const("SOL_SOCKET")
SO_REUSEADDR = _socket.const("SO_REUSEADDR")
SO_REUSEPORT = _socket.const("SO_REUSEPORT")
SO_KEEPALIVE = _socket.const("SO_KEEPALIVE")
SO_BROADCAST = _socket.const("SO_BROADCAST")
SO_RCVBUF = _socket.const("SO_RCVBUF")
SO_SNDBUF = _socket.const("SO_SNDBUF")
SO_ERROR = _socket.const("SO_ERROR")
TCP_NODELAY = _socket.const("TCP_NODELAY")
SHUT_RD = _socket.const("SHUT_RD")
SHUT_WR = _socket.const("SHUT_WR")
SHUT_RDWR = _socket.const("SHUT_RDWR")
MSG_PEEK = _socket.const("MSG_PEEK")
MSG_DONTWAIT = _socket.const("MSG_DONTWAIT")
SOMAXCONN = _socket.const("SOMAXCONN")
AI_PASSIVE = _socket.const("AI_PASSIVE")
AI_CANONNAME = _socket.const("AI_CANONNAME")
AI_NUMERICHOST = _socket.const("AI_NUMERICHOST")


class error(OSError):
    pass


class herror(OSError):
    pass


class gaierror(OSError):
    pass


class timeout(OSError):
    pass


_default_timeout = None


def _unwrap(pair):
    val = pair[0]
    err = pair[1]
    if err is not None:
        kind = err[0]
        msg = err[2]
        if kind == 1:
            raise timeout(msg)
        if kind == 2:
            raise gaierror(msg)
        if kind == 3:
            raise ValueError(msg)
        raise OSError(msg)
    return val


def _join_bytes(chunks):
    buf = []
    for chunk in chunks:
        for b in chunk:
            buf.append(b)
    return bytes(buf)


def getdefaulttimeout():
    return _default_timeout


def setdefaulttimeout(val):
    global _default_timeout
    if val is None:
        _default_timeout = None
    else:
        fv = float(val)
        if fv < 0.0:
            raise ValueError("Timeout value out of range")
        _default_timeout = fv


class _SocketFile:
    def __init__(self, sock, mode="r"):
        self._sock = sock
        self._mode = mode
        self._binary = "b" in mode
        self._writable = ("w" in mode) or ("a" in mode) or ("+" in mode)
        self._buf = bytes([])
        self._closed = False

    def read(self, size=-1):
        if self._closed:
            raise ValueError("I/O operation on closed file")
        if size is None or size < 0:
            chunks = []
            if len(self._buf) > 0:
                chunks.append(self._buf)
                self._buf = bytes([])
            while True:
                data = self._sock.recv(65536)
                if len(data) == 0:
                    break
                chunks.append(data)
            out = _join_bytes(chunks)
        else:
            chunks = []
            need = size
            if len(self._buf) > 0:
                take = self._buf[:need]
                self._buf = self._buf[len(take):]
                chunks.append(take)
                need -= len(take)
            while need > 0:
                data = self._sock.recv(need)
                if len(data) == 0:
                    break
                chunks.append(data)
                need -= len(data)
            out = _join_bytes(chunks)
        if self._binary:
            return out
        return out.decode("utf-8")

    def readline(self, size=-1):
        if self._closed:
            raise ValueError("I/O operation on closed file")
        while True:
            i = 0
            n = len(self._buf)
            while i < n:
                if size is not None and size >= 0 and i >= size:
                    out = self._buf[:size]
                    self._buf = self._buf[size:]
                    if self._binary:
                        return out
                    return out.decode("utf-8")
                if self._buf[i] == 10:
                    out = self._buf[:i + 1]
                    self._buf = self._buf[i + 1:]
                    if self._binary:
                        return out
                    return out.decode("utf-8")
                i += 1
            if size is not None and size >= 0 and n >= size:
                out = self._buf[:size]
                self._buf = self._buf[size:]
                if self._binary:
                    return out
                return out.decode("utf-8")
            chunk = self._sock.recv(4096)
            if len(chunk) == 0:
                out = self._buf
                self._buf = bytes([])
                if self._binary:
                    return out
                return out.decode("utf-8")
            self._buf = _join_bytes([self._buf, chunk])

    def readlines(self):
        lines = []
        while True:
            line = self.readline()
            if len(line) == 0:
                break
            lines.append(line)
        return lines

    def write(self, data):
        if self._closed or not self._writable:
            raise ValueError("I/O operation on closed or read-only file")
        if self._binary:
            if isinstance(data, bytes):
                raw = data
            else:
                raw = bytes(data)
        else:
            raw = data.encode("utf-8")
        self._sock.sendall(raw)
        return len(data)

    def writelines(self, lines):
        for line in lines:
            self.write(line)

    def flush(self):
        return None

    def close(self):
        self._closed = True

    def __enter__(self):
        return self

    def __exit__(self, exc_type, exc_val, exc_tb):
        self.close()
        return False


class socket:
    def __init__(self, family=-1, type=-1, proto=-1, fileno=None):
        if family == -1:
            family = AF_INET
        if type == -1:
            type = SOCK_STREAM
        if proto == -1:
            proto = 0
        self.family = family
        self.type = type
        self.proto = proto
        self._closed = False
        if _default_timeout is None:
            self._timeout = -1.0
        else:
            self._timeout = _default_timeout
        if fileno is None:
            self._fd = _unwrap(_socket.create(family, type, proto))
        else:
            self._fd = int(fileno)
        if self._timeout == 0.0:
            _unwrap(_socket.setblocking(self._fd, 0))

    def fileno(self):
        return self._fd

    def _effective_timeout(self):
        if self._timeout < 0.0:
            return -1.0
        return self._timeout

    def gettimeout(self):
        if self._timeout < 0.0:
            return None
        return self._timeout

    def settimeout(self, value):
        if value is None:
            self._timeout = -1.0
            _unwrap(_socket.setblocking(self._fd, 1))
        else:
            fv = float(value)
            if fv < 0.0:
                raise ValueError("Timeout value out of range")
            self._timeout = fv
            if fv == 0.0:
                _unwrap(_socket.setblocking(self._fd, 0))
            else:
                _unwrap(_socket.setblocking(self._fd, 1))

    def setblocking(self, flag):
        if flag:
            self.settimeout(None)
        else:
            self.settimeout(0.0)

    def getblocking(self):
        return self._timeout != 0.0

    def bind(self, address):
        _unwrap(_socket.bind(self._fd, self.family, address))

    def listen(self, backlog=128):
        _unwrap(_socket.listen(self._fd, backlog))

    def accept(self):
        pair = _unwrap(_socket.accept(self._fd, self.family, self._effective_timeout()))
        conn = socket(self.family, self.type, self.proto, fileno=pair[0])
        if _default_timeout is None:
            conn.settimeout(None)
        else:
            conn.settimeout(_default_timeout)
        return (conn, pair[1])

    def connect(self, address):
        _unwrap(_socket.connect(self._fd, self.family, address, self._effective_timeout()))

    def connect_ex(self, address):
        pair = _socket.connect(self._fd, self.family, address, self._effective_timeout())
        if pair[1] is None:
            return 0
        return pair[1][1]

    def send(self, data, flags=0):
        return _unwrap(_socket.send(self._fd, data, flags, self._effective_timeout()))

    def sendall(self, data, flags=0):
        if isinstance(data, bytes):
            raw = data
        else:
            raw = bytes(data)
        total = len(raw)
        sent = 0
        while sent < total:
            n = self.send(raw[sent:], flags)
            if n <= 0:
                raise OSError("socket connection broken")
            sent += n

    def sendto(self, data, address):
        return _unwrap(_socket.sendto(self._fd, data, 0, self.family, address, self._effective_timeout()))

    def recv(self, bufsize, flags=0):
        return _unwrap(_socket.recv(self._fd, bufsize, flags, self._effective_timeout()))

    def recvfrom(self, bufsize, flags=0):
        return _unwrap(_socket.recvfrom(self._fd, bufsize, flags, self.family, self._effective_timeout()))

    def recv_into(self, buffer, nbytes=0, flags=0):
        cap = nbytes if nbytes > 0 else len(buffer)
        data = self.recv(cap, flags)
        n = len(data)
        i = 0
        while i < n:
            buffer[i] = data[i]
            i += 1
        return n

    def getsockname(self):
        return _unwrap(_socket.getsockname(self._fd, self.family))

    def getpeername(self):
        return _unwrap(_socket.getpeername(self._fd, self.family))

    def setsockopt(self, level, optname, value):
        if isinstance(value, bool):
            val = 1 if value else 0
        else:
            val = int(value)
        _unwrap(_socket.setsockopt_int(self._fd, level, optname, val))

    def getsockopt(self, level, optname):
        return _unwrap(_socket.getsockopt_int(self._fd, level, optname))

    def shutdown(self, how):
        _unwrap(_socket.shutdown(self._fd, how))

    def dup(self):
        nfd = _unwrap(_socket.dup(self._fd))
        return socket(self.family, self.type, self.proto, fileno=nfd)

    def makefile(self, mode="r", buffering=None, encoding=None, errors=None, newline=None):
        return _SocketFile(self, mode)

    def close(self):
        if not self._closed:
            self._closed = True
            fd = self._fd
            self._fd = -1
            if fd >= 0:
                _unwrap(_socket.close(fd))

    def __enter__(self):
        return self

    def __exit__(self, exc_type, exc_val, exc_tb):
        self.close()
        return False


def socketpair(family=-1, type=-1, proto=0):
    if family == -1:
        family = AF_UNIX
    if type == -1:
        type = SOCK_STREAM
    pair = _unwrap(_socket.socketpair(family, type, proto))
    return (socket(family, type, proto, fileno=pair[0]), socket(family, type, proto, fileno=pair[1]))


def getaddrinfo(host, port, family=0, type=0, proto=0, flags=0):
    return _unwrap(_socket.getaddrinfo(host, port, family, type, proto, flags))


def gethostname():
    return _unwrap(_socket.gethostname())


def gethostbyname(hostname):
    infos = getaddrinfo(hostname, None, AF_INET, SOCK_STREAM)
    if len(infos) == 0:
        raise gaierror("Name or service not known")
    return infos[0][4][0]


def inet_aton(ip_string):
    return _unwrap(_socket.inet_aton(ip_string))


def inet_ntoa(packed_ip):
    return _unwrap(_socket.inet_ntoa(packed_ip))


def htons(x):
    return _socket.htons(x)


def ntohs(x):
    return _socket.ntohs(x)


def htonl(x):
    return _socket.htonl(x)


def ntohl(x):
    return _socket.ntohl(x)


def create_connection(address, timeout=None, source_address=None):
    host = address[0]
    port = address[1]
    last_err = None
    infos = getaddrinfo(host, port, 0, SOCK_STREAM)
    for info in infos:
        af = info[0]
        socktype = info[1]
        proto = info[2]
        sa = info[4]
        sock = None
        try:
            sock = socket(af, socktype, proto)
            if timeout is not None:
                sock.settimeout(timeout)
            if source_address is not None:
                sock.bind(source_address)
            sock.connect(sa)
            return sock
        except OSError as e:
            last_err = e
            if sock is not None:
                sock.close()
    if last_err is not None:
        raise last_err
    raise OSError("getaddrinfo returns an empty list")
"##;

const SELECT_SRC: &str = r##"
import _select
import posix

POLLIN = _select.const("POLLIN")
POLLPRI = _select.const("POLLPRI")
POLLOUT = _select.const("POLLOUT")
POLLERR = _select.const("POLLERR")
POLLHUP = _select.const("POLLHUP")
POLLNVAL = _select.const("POLLNVAL")

EPOLLIN = _select.const("EPOLLIN")
EPOLLPRI = _select.const("EPOLLPRI")
EPOLLOUT = _select.const("EPOLLOUT")
EPOLLERR = _select.const("EPOLLERR")
EPOLLHUP = _select.const("EPOLLHUP")
EPOLLET = _select.const("EPOLLET")
EPOLLONESHOT = _select.const("EPOLLONESHOT")
EPOLL_CLOEXEC = _select.const("EPOLL_CLOEXEC")
_EPOLL_CTL_ADD = _select.const("EPOLL_CTL_ADD")
_EPOLL_CTL_DEL = _select.const("EPOLL_CTL_DEL")
_EPOLL_CTL_MOD = _select.const("EPOLL_CTL_MOD")


class error(OSError):
    pass


def _unwrap(pair):
    val = pair[0]
    err = pair[1]
    if err is not None:
        kind = err[0]
        msg = err[2]
        if kind == 3:
            raise ValueError(msg)
        raise OSError(msg)
    return val


def _to_fd(obj):
    if isinstance(obj, int):
        return obj
    return obj.fileno()


def select(rlist, wlist, xlist, timeout=None):
    rfds = []
    rmap = {}
    for o in rlist:
        fd = _to_fd(o)
        rfds.append(fd)
        rmap[fd] = o
    wfds = []
    wmap = {}
    for o in wlist:
        fd = _to_fd(o)
        wfds.append(fd)
        wmap[fd] = o
    xfds = []
    xmap = {}
    for o in xlist:
        fd = _to_fd(o)
        xfds.append(fd)
        xmap[fd] = o
    t = -1.0 if timeout is None else float(timeout)
    res = _unwrap(_select.select(rfds, wfds, xfds, t))
    r_out = []
    for fd in res[0]:
        r_out.append(rmap[fd])
    w_out = []
    for fd in res[1]:
        w_out.append(wmap[fd])
    x_out = []
    for fd in res[2]:
        x_out.append(xmap[fd])
    return (r_out, w_out, x_out)


class poll:
    def __init__(self):
        self._mask_map = {}

    def register(self, fd, eventmask=None):
        if eventmask is None:
            eventmask = POLLIN | POLLPRI | POLLOUT
        self._mask_map[_to_fd(fd)] = int(eventmask)

    def modify(self, fd, eventmask):
        k = _to_fd(fd)
        if k not in self._mask_map:
            raise OSError("No such file descriptor registered")
        self._mask_map[k] = int(eventmask)

    def unregister(self, fd):
        k = _to_fd(fd)
        if k not in self._mask_map:
            raise KeyError(k)
        del self._mask_map[k]

    def poll(self, timeout=None):
        fds = []
        evs = []
        for fd in self._mask_map:
            fds.append(fd)
            evs.append(self._mask_map[fd])
        t = -1.0 if timeout is None else float(timeout)
        return _unwrap(_select.poll(fds, evs, t))


class epoll:
    def __init__(self, sizehint=-1, flags=0):
        self._epfd = _unwrap(_select.epoll_create(flags))
        self.closed = False

    def fileno(self):
        return self._epfd

    def register(self, fd, eventmask=None):
        if eventmask is None:
            eventmask = EPOLLIN | EPOLLPRI | EPOLLOUT
        _unwrap(_select.epoll_ctl(self._epfd, _EPOLL_CTL_ADD, _to_fd(fd), int(eventmask)))

    def modify(self, fd, eventmask):
        _unwrap(_select.epoll_ctl(self._epfd, _EPOLL_CTL_MOD, _to_fd(fd), int(eventmask)))

    def unregister(self, fd):
        _unwrap(_select.epoll_ctl(self._epfd, _EPOLL_CTL_DEL, _to_fd(fd), 0))

    def poll(self, timeout=-1, maxevents=-1):
        t = -1.0 if timeout is None else float(timeout) * 1000.0
        return _unwrap(_select.epoll_wait(self._epfd, maxevents, t))

    def close(self):
        if not self.closed:
            self.closed = True
            posix.close(self._epfd)

    def __enter__(self):
        return self

    def __exit__(self, exc_type, exc_val, exc_tb):
        self.close()
        return False
"##;

const SELECTORS_SRC: &str = r##"
import select

EVENT_READ = 1
EVENT_WRITE = 2


class SelectorKey:
    def __init__(self, fileobj, fd, events, data):
        self.fileobj = fileobj
        self.fd = fd
        self.events = events
        self.data = data

    def __repr__(self):
        return "SelectorKey(fileobj=" + repr(self.fileobj) + ", fd=" + repr(self.fd) + ", events=" + repr(self.events) + ", data=" + repr(self.data) + ")"


def _fileobj_to_fd(fileobj):
    if isinstance(fileobj, int):
        return fileobj
    return int(fileobj.fileno())


class BaseSelector:
    def __init__(self):
        self._fd_to_key = {}

    def register(self, fileobj, events, data=None):
        fd = _fileobj_to_fd(fileobj)
        if fd in self._fd_to_key:
            raise KeyError(repr(fileobj) + " (FD " + str(fd) + ") is already registered")
        key = SelectorKey(fileobj, fd, events, data)
        self._fd_to_key[fd] = key
        return key

    def unregister(self, fileobj):
        fd = _fileobj_to_fd(fileobj)
        if fd not in self._fd_to_key:
            raise KeyError(repr(fileobj) + " is not registered")
        key = self._fd_to_key[fd]
        del self._fd_to_key[fd]
        return key

    def modify(self, fileobj, events, data=None):
        self.unregister(fileobj)
        return self.register(fileobj, events, data)

    def get_key(self, fileobj):
        fd = _fileobj_to_fd(fileobj)
        if fd not in self._fd_to_key:
            raise KeyError(repr(fileobj) + " is not registered")
        return self._fd_to_key[fd]

    def get_map(self):
        return dict(self._fd_to_key)

    def close(self):
        self._fd_to_key = {}

    def __enter__(self):
        return self

    def __exit__(self, exc_type, exc_val, exc_tb):
        self.close()
        return False


class SelectSelector(BaseSelector):
    def select(self, timeout=None):
        rlist = []
        wlist = []
        for fd in self._fd_to_key:
            key = self._fd_to_key[fd]
            if key.events & EVENT_READ:
                rlist.append(fd)
            if key.events & EVENT_WRITE:
                wlist.append(fd)
        res = select.select(rlist, wlist, [], timeout)
        r_set = set(res[0])
        w_set = set(res[1])
        ready = []
        for fd in self._fd_to_key:
            ev = 0
            if fd in r_set:
                ev = ev | EVENT_READ
            if fd in w_set:
                ev = ev | EVENT_WRITE
            if ev != 0:
                ready.append((self._fd_to_key[fd], ev))
        return ready


class PollSelector(BaseSelector):
    def __init__(self):
        BaseSelector.__init__(self)
        self._poller = select.poll()

    def register(self, fileobj, events, data=None):
        key = BaseSelector.register(self, fileobj, events, data)
        mask = 0
        if events & EVENT_READ:
            mask = mask | select.POLLIN
        if events & EVENT_WRITE:
            mask = mask | select.POLLOUT
        self._poller.register(key.fd, mask)
        return key

    def unregister(self, fileobj):
        key = BaseSelector.unregister(self, fileobj)
        self._poller.unregister(key.fd)
        return key

    def select(self, timeout=None):
        t_ms = None if timeout is None else timeout * 1000.0
        pairs = self._poller.poll(t_ms)
        ready = []
        for pair in pairs:
            fd = pair[0]
            rev = pair[1]
            ev = 0
            if rev & ~select.POLLOUT:
                ev = ev | EVENT_READ
            if rev & ~select.POLLIN:
                ev = ev | EVENT_WRITE
            if fd in self._fd_to_key:
                ready.append((self._fd_to_key[fd], ev))
        return ready


class DefaultSelector(PollSelector):
    pass
"##;

const SSL_SRC: &str = r##"
import _ssl
import socket

PROTOCOL_TLS = _ssl.const("PROTOCOL_TLS")
PROTOCOL_SSLv23 = _ssl.const("PROTOCOL_SSLv23")
PROTOCOL_TLS_CLIENT = _ssl.const("PROTOCOL_TLS_CLIENT")
PROTOCOL_TLS_SERVER = _ssl.const("PROTOCOL_TLS_SERVER")
CERT_NONE = _ssl.const("CERT_NONE")
CERT_OPTIONAL = _ssl.const("CERT_OPTIONAL")
CERT_REQUIRED = _ssl.const("CERT_REQUIRED")
HAS_SNI = _ssl.const("HAS_SNI") != 0
HAS_ALPN = _ssl.const("HAS_ALPN") != 0
HAS_TLSv1_2 = _ssl.const("HAS_TLSv1_2") != 0
HAS_TLSv1_3 = _ssl.const("HAS_TLSv1_3") != 0
TLS1_2_VERSION = _ssl.const("TLS1_2_VERSION")
TLS1_3_VERSION = _ssl.const("TLS1_3_VERSION")

OPENSSL_VERSION = ""


class SSLError(OSError):
    pass


class SSLZeroReturnError(SSLError):
    pass


class SSLWantReadError(SSLError):
    pass


class SSLWantWriteError(SSLError):
    pass


class SSLCertVerificationError(SSLError):
    pass


class Purpose:
    SERVER_AUTH = 1
    CLIENT_AUTH = 2


def _unwrap(pair):
    val = pair[0]
    err = pair[1]
    if err is not None:
        kind = err[0]
        msg = err[2]
        if kind == 1:
            raise SSLZeroReturnError(msg)
        if kind == 2:
            raise SSLWantReadError(msg)
        if kind == 3:
            raise SSLWantWriteError(msg)
        if kind == 4:
            raise SSLCertVerificationError(msg)
        if kind == 5:
            raise ValueError(msg)
        raise SSLError(msg)
    return val


def _init_version():
    global OPENSSL_VERSION
    pair = _ssl.openssl_version()
    if pair[1] is None:
        OPENSSL_VERSION = pair[0]


_init_version()


def _join_bytes(chunks):
    buf = []
    for chunk in chunks:
        for b in chunk:
            buf.append(b)
    return bytes(buf)


class _SSLSocketFile:
    def __init__(self, ssock, mode="r"):
        self._sock = ssock
        self._mode = mode
        self._binary = "b" in mode
        self._writable = ("w" in mode) or ("a" in mode) or ("+" in mode)
        self._buf = bytes([])
        self._closed = False

    def read(self, size=-1):
        if self._closed:
            raise ValueError("I/O operation on closed file")
        if size is None or size < 0:
            chunks = []
            if len(self._buf) > 0:
                chunks.append(self._buf)
                self._buf = bytes([])
            while True:
                data = self._sock.read(65536)
                if len(data) == 0:
                    break
                chunks.append(data)
            out = _join_bytes(chunks)
        else:
            chunks = []
            need = size
            if len(self._buf) > 0:
                take = self._buf[:need]
                self._buf = self._buf[len(take):]
                chunks.append(take)
                need -= len(take)
            while need > 0:
                data = self._sock.read(need)
                if len(data) == 0:
                    break
                chunks.append(data)
                need -= len(data)
            out = _join_bytes(chunks)
        if self._binary:
            return out
        return out.decode("utf-8")

    def readline(self, size=-1):
        if self._closed:
            raise ValueError("I/O operation on closed file")
        while True:
            i = 0
            n = len(self._buf)
            while i < n:
                if size is not None and size >= 0 and i >= size:
                    out = self._buf[:size]
                    self._buf = self._buf[size:]
                    if self._binary:
                        return out
                    return out.decode("utf-8")
                if self._buf[i] == 10:
                    out = self._buf[:i + 1]
                    self._buf = self._buf[i + 1:]
                    if self._binary:
                        return out
                    return out.decode("utf-8")
                i += 1
            if size is not None and size >= 0 and n >= size:
                out = self._buf[:size]
                self._buf = self._buf[size:]
                if self._binary:
                    return out
                return out.decode("utf-8")
            chunk = self._sock.read(4096)
            if len(chunk) == 0:
                out = self._buf
                self._buf = bytes([])
                if self._binary:
                    return out
                return out.decode("utf-8")
            self._buf = _join_bytes([self._buf, chunk])

    def write(self, data):
        if self._closed or not self._writable:
            raise ValueError("I/O operation on closed or read-only file")
        if self._binary:
            raw = data if isinstance(data, bytes) else bytes(data)
        else:
            raw = data.encode("utf-8")
        self._sock.sendall(raw)
        return len(data)

    def flush(self):
        return None

    def close(self):
        self._closed = True

    def __enter__(self):
        return self

    def __exit__(self, exc_type, exc_val, exc_tb):
        self.close()
        return False


class SSLSocket:
    def __init__(self, sock, context, server_side=False, server_hostname=None, do_handshake_on_connect=True):
        self._sock = sock
        self.context = context
        self.server_side = server_side
        self.server_hostname = server_hostname
        self._closed = False
        self._ssl_id = _unwrap(_ssl.ssl_new(context._ctx_id, sock.fileno(), 1 if server_side else 0, server_hostname))
        if do_handshake_on_connect:
            self.do_handshake()

    def fileno(self):
        return self._sock.fileno()

    def do_handshake(self):
        _unwrap(_ssl.handshake(self._ssl_id))

    def read(self, n=1024):
        return _unwrap(_ssl.read(self._ssl_id, n))

    def recv(self, buflen=1024, flags=0):
        return self.read(buflen)

    def write(self, data):
        return _unwrap(_ssl.write(self._ssl_id, data))

    def send(self, data, flags=0):
        return self.write(data)

    def sendall(self, data, flags=0):
        raw = data if isinstance(data, bytes) else bytes(data)
        total = len(raw)
        sent = 0
        while sent < total:
            n = self.write(raw[sent:])
            if n <= 0:
                raise SSLError("SSL connection broken")
            sent += n

    def recv_into(self, buffer, nbytes=0, flags=0):
        cap = nbytes if nbytes > 0 else len(buffer)
        data = self.read(cap)
        n = len(data)
        i = 0
        while i < n:
            buffer[i] = data[i]
            i += 1
        return n

    def pending(self):
        return _unwrap(_ssl.pending(self._ssl_id))

    def version(self):
        return _unwrap(_ssl.version(self._ssl_id))

    def cipher(self):
        return _unwrap(_ssl.cipher(self._ssl_id))

    def selected_alpn_protocol(self):
        return _unwrap(_ssl.selected_alpn(self._ssl_id))

    def getpeercert(self, binary_form=False):
        return _unwrap(_ssl.getpeercert(self._ssl_id, 1 if binary_form else 0))

    def getsockname(self):
        return self._sock.getsockname()

    def getpeername(self):
        return self._sock.getpeername()

    def settimeout(self, value):
        self._sock.settimeout(value)

    def gettimeout(self):
        return self._sock.gettimeout()

    def makefile(self, mode="r", buffering=None, encoding=None, errors=None, newline=None):
        return _SSLSocketFile(self, mode)

    def unwrap(self):
        _unwrap(_ssl.shutdown(self._ssl_id))
        if self._ssl_id > 0:
            _ssl.free(self._ssl_id)
            self._ssl_id = 0
        return self._sock

    def shutdown(self, how):
        self._sock.shutdown(how)

    def close(self):
        if not self._closed:
            self._closed = True
            if self._ssl_id > 0:
                try:
                    _ssl.shutdown(self._ssl_id)
                except SSLError:
                    pass
                _ssl.free(self._ssl_id)
                self._ssl_id = 0
            self._sock.close()

    def __enter__(self):
        return self

    def __exit__(self, exc_type, exc_val, exc_tb):
        self.close()
        return False


class SSLContext:
    def __init__(self, protocol=-1):
        if protocol == -1:
            protocol = PROTOCOL_TLS_CLIENT
        self.protocol = protocol
        self._ctx_id = _unwrap(_ssl.ctx_new(protocol))
        if protocol == PROTOCOL_TLS_CLIENT:
            self._verify_mode = CERT_REQUIRED
            self._check_hostname = True
        else:
            self._verify_mode = CERT_NONE
            self._check_hostname = False

    @property
    def verify_mode(self):
        return self._verify_mode

    @verify_mode.setter
    def verify_mode(self, value):
        _unwrap(_ssl.ctx_set_verify(self._ctx_id, value))
        self._verify_mode = value

    @property
    def check_hostname(self):
        return self._check_hostname

    @check_hostname.setter
    def check_hostname(self, value):
        flag = 1 if value else 0
        _unwrap(_ssl.ctx_set_check_hostname(self._ctx_id, flag))
        self._check_hostname = bool(value)

    def load_default_verify_paths(self):
        _unwrap(_ssl.ctx_load_default_verify_paths(self._ctx_id))

    def load_verify_locations(self, cafile=None, capath=None, cadata=None):
        _unwrap(_ssl.ctx_load_verify_locations(self._ctx_id, cafile, capath))

    def load_cert_chain(self, certfile, keyfile=None, password=None):
        _unwrap(_ssl.ctx_load_cert_chain(self._ctx_id, certfile, keyfile, password))

    def set_alpn_protocols(self, protocols):
        _unwrap(_ssl.ctx_set_alpn_protocols(self._ctx_id, list(protocols)))

    def set_ciphers(self, ciphers):
        _unwrap(_ssl.ctx_set_ciphers(self._ctx_id, ciphers))

    def wrap_socket(self, sock, server_side=False, do_handshake_on_connect=True, server_hostname=None):
        return SSLSocket(sock, self, server_side=server_side, server_hostname=server_hostname, do_handshake_on_connect=do_handshake_on_connect)


def create_default_context(purpose=1, cafile=None, capath=None, cadata=None):
    if purpose == 1:
        ctx = SSLContext(PROTOCOL_TLS_CLIENT)
        if cafile is not None or capath is not None:
            ctx.load_verify_locations(cafile=cafile, capath=capath)
        else:
            ctx.load_default_verify_paths()
        return ctx
    ctx = SSLContext(PROTOCOL_TLS_SERVER)
    if cafile is not None or capath is not None:
        ctx.load_verify_locations(cafile=cafile, capath=capath)
    return ctx
"##;

const IPADDRESS_SRC: &str = r##"
IPV4LENGTH = 32
IPV6LENGTH = 128


class AddressValueError(ValueError):
    pass


class NetmaskValueError(ValueError):
    pass


def _parse_ipv4_int(s):
    parts = s.split(".")
    if len(parts) != 4:
        raise AddressValueError("Expected 4 octets in " + repr(s))
    val = 0
    for part in parts:
        if len(part) == 0:
            raise AddressValueError("Empty octet in " + repr(s))
        if len(part) > 1 and part[0] == "0":
            raise AddressValueError("Leading zeros are not permitted in " + repr(part))
        for ch in part:
            if ch < "0" or ch > "9":
                raise AddressValueError("Only decimal digits permitted in " + repr(part))
        oct_val = int(part)
        if oct_val < 0 or oct_val > 255:
            raise AddressValueError("Octet out of range in " + repr(s))
        val = (val << 8) | oct_val
    return val


def _format_ipv4(val):
    a = (val >> 24) & 0xFF
    b = (val >> 16) & 0xFF
    c = (val >> 8) & 0xFF
    d = val & 0xFF
    return str(a) + "." + str(b) + "." + str(c) + "." + str(d)


def _hex_group(val):
    digits = "0123456789abcdef"
    if val == 0:
        return "0"
    out = ""
    v = val
    while v > 0:
        out = digits[v & 0xF] + out
        v = v >> 4
    return out


def _hex_group_pad(val):
    s = _hex_group(val)
    while len(s) < 4:
        s = "0" + s
    return s


def _parse_hex_group(s):
    if len(s) == 0 or len(s) > 4:
        raise AddressValueError("Invalid IPv6 hextet: " + repr(s))
    val = 0
    for ch in s:
        o = ord(ch)
        if o >= 48 and o <= 57:
            d = o - 48
        elif o >= 65 and o <= 70:
            d = o - 55
        elif o >= 97 and o <= 102:
            d = o - 87
        else:
            raise AddressValueError("Invalid hex digit in " + repr(s))
        val = (val << 4) | d
    return val


def _parse_ipv6_int(s):
    if len(s) == 0:
        raise AddressValueError("Address cannot be empty")
    if "%" in s:
        s = s[:s.find("%")]
    parts = s.split("::")
    if len(parts) > 2:
        raise AddressValueError("At most one '::' permitted in " + repr(s))
    if len(parts) == 2:
        left = parts[0].split(":") if len(parts[0]) > 0 else []
        right = parts[1].split(":") if len(parts[1]) > 0 else []
        missing = 8 - len(left) - len(right)
        if missing < 1:
            raise AddressValueError("Too many parts in " + repr(s))
        groups = left + (["0"] * missing) + right
    else:
        groups = s.split(":")
        if len(groups) != 8:
            raise AddressValueError("Expected 8 hextets in " + repr(s))
    val = 0
    for g in groups:
        val = (val << 16) | _parse_hex_group(g)
    return val


def _ipv6_groups(val):
    groups = []
    shift = 112
    i = 0
    while i < 8:
        groups.append((val >> shift) & 0xFFFF)
        shift -= 16
        i += 1
    return groups


def _format_ipv6_compressed(val):
    groups = _ipv6_groups(val)
    best_start = -1
    best_len = 0
    cur_start = -1
    cur_len = 0
    i = 0
    while i < 8:
        if groups[i] == 0:
            if cur_start < 0:
                cur_start = i
                cur_len = 1
            else:
                cur_len += 1
            if cur_len > best_len:
                best_start = cur_start
                best_len = cur_len
        else:
            cur_start = -1
            cur_len = 0
        i += 1
    if best_len < 2:
        parts = []
        for g in groups:
            parts.append(_hex_group(g))
        return ":".join(parts)
    left = []
    i = 0
    while i < best_start:
        left.append(_hex_group(groups[i]))
        i += 1
    right = []
    i = best_start + best_len
    while i < 8:
        right.append(_hex_group(groups[i]))
        i += 1
    return ":".join(left) + "::" + ":".join(right)


def _format_ipv6_exploded(val):
    groups = _ipv6_groups(val)
    parts = []
    for g in groups:
        parts.append(_hex_group_pad(g))
    return ":".join(parts)


def _int_to_bytes_be(val, length):
    buf = [0] * length
    v = val
    i = length - 1
    while i >= 0:
        buf[i] = v & 0xFF
        v = v >> 8
        i -= 1
    return bytes(buf)


def _bytes_to_int_be(raw):
    val = 0
    for b in raw:
        val = (val << 8) | b
    return val


def _prefix_mask(prefixlen, total_bits):
    if prefixlen <= 0:
        return 0
    if prefixlen >= total_bits:
        return (1 << total_bits) - 1
    return ((1 << prefixlen) - 1) << (total_bits - prefixlen)


def _parse_prefixlen(s, max_bits):
    if len(s) == 0:
        raise NetmaskValueError("Empty prefix length")
    for ch in s:
        if ch < "0" or ch > "9":
            raise NetmaskValueError("Invalid prefix length: " + repr(s))
    n = int(s)
    if n < 0 or n > max_bits:
        raise NetmaskValueError("Prefix length out of range: " + repr(s))
    return n


class IPv4Address:
    def __init__(self, address):
        self.version = 4
        self.max_prefixlen = 32
        if isinstance(address, IPv4Address):
            self._ip = address._ip
        elif isinstance(address, int):
            if address < 0 or address > 0xFFFFFFFF:
                raise AddressValueError("IPv4 integer out of range")
            self._ip = address
        elif isinstance(address, bytes):
            if len(address) != 4:
                raise AddressValueError("IPv4 bytes must have length 4")
            self._ip = _bytes_to_int_be(address)
        elif isinstance(address, str):
            self._ip = _parse_ipv4_int(address)
        else:
            raise AddressValueError("Unsupported IPv4 address: " + repr(address))

    @property
    def packed(self):
        return _int_to_bytes_be(self._ip, 4)

    @property
    def exploded(self):
        return _format_ipv4(self._ip)

    @property
    def compressed(self):
        return _format_ipv4(self._ip)

    @property
    def is_loopback(self):
        return (self._ip & 0xFF000000) == 0x7F000000

    @property
    def is_unspecified(self):
        return self._ip == 0

    @property
    def is_multicast(self):
        return (self._ip & 0xF0000000) == 0xE0000000

    @property
    def is_link_local(self):
        return (self._ip & 0xFFFF0000) == 0xA9FE0000

    @property
    def is_private(self):
        if (self._ip & 0xFF000000) == 0x0A000000:
            return True
        if (self._ip & 0xFFF00000) == 0xAC100000:
            return True
        if (self._ip & 0xFFFF0000) == 0xC0A80000:
            return True
        if self.is_loopback or self.is_link_local or self.is_unspecified:
            return True
        return False

    @property
    def is_global(self):
        return (not self.is_private) and (not self.is_multicast)

    def __int__(self):
        return self._ip

    def __str__(self):
        return _format_ipv4(self._ip)

    def __repr__(self):
        return "IPv4Address(" + repr(_format_ipv4(self._ip)) + ")"

    def __eq__(self, other):
        if isinstance(other, IPv4Address):
            return self._ip == other._ip
        return False

    def __lt__(self, other):
        if isinstance(other, IPv4Address):
            return self._ip < other._ip
        raise TypeError("Cannot compare IPv4Address with incompatible type")

    def __le__(self, other):
        if isinstance(other, IPv4Address):
            return self._ip <= other._ip
        raise TypeError("Cannot compare IPv4Address with incompatible type")

    def __gt__(self, other):
        if isinstance(other, IPv4Address):
            return self._ip > other._ip
        raise TypeError("Cannot compare IPv4Address with incompatible type")

    def __ge__(self, other):
        if isinstance(other, IPv4Address):
            return self._ip >= other._ip
        raise TypeError("Cannot compare IPv4Address with incompatible type")

    def __hash__(self):
        return hash(self._ip)

    def __add__(self, other):
        return IPv4Address(self._ip + int(other))

    def __sub__(self, other):
        if isinstance(other, IPv4Address):
            return self._ip - other._ip
        return IPv4Address(self._ip - int(other))


class IPv6Address:
    def __init__(self, address):
        self.version = 6
        self.max_prefixlen = 128
        if isinstance(address, IPv6Address):
            self._ip = address._ip
        elif isinstance(address, int):
            if address < 0 or address >= (1 << 128):
                raise AddressValueError("IPv6 integer out of range")
            self._ip = address
        elif isinstance(address, bytes):
            if len(address) != 16:
                raise AddressValueError("IPv6 bytes must have length 16")
            self._ip = _bytes_to_int_be(address)
        elif isinstance(address, str):
            self._ip = _parse_ipv6_int(address)
        else:
            raise AddressValueError("Unsupported IPv6 address: " + repr(address))

    @property
    def packed(self):
        return _int_to_bytes_be(self._ip, 16)

    @property
    def exploded(self):
        return _format_ipv6_exploded(self._ip)

    @property
    def compressed(self):
        return _format_ipv6_compressed(self._ip)

    @property
    def is_loopback(self):
        return self._ip == 1

    @property
    def is_unspecified(self):
        return self._ip == 0

    @property
    def is_multicast(self):
        return (self._ip >> 120) == 0xFF

    @property
    def is_link_local(self):
        return (self._ip >> 118) == 0x3FA

    @property
    def is_private(self):
        if (self._ip >> 121) == 0x7E:
            return True
        if self.is_loopback or self.is_link_local or self.is_unspecified:
            return True
        return False

    def __int__(self):
        return self._ip

    def __str__(self):
        return _format_ipv6_compressed(self._ip)

    def __repr__(self):
        return "IPv6Address(" + repr(_format_ipv6_compressed(self._ip)) + ")"

    def __eq__(self, other):
        if isinstance(other, IPv6Address):
            return self._ip == other._ip
        return False

    def __lt__(self, other):
        if isinstance(other, IPv6Address):
            return self._ip < other._ip
        raise TypeError("Cannot compare IPv6Address with incompatible type")

    def __hash__(self):
        return hash(self._ip)


class IPv4Network:
    def __init__(self, address, strict=True):
        self.version = 4
        self.max_prefixlen = 32
        s = str(address)
        slash = s.find("/")
        if slash < 0:
            addr_part = s
            prefix = 32
        else:
            addr_part = s[:slash]
            prefix = _parse_prefixlen(s[slash + 1:], 32)
        raw_ip = _parse_ipv4_int(addr_part)
        mask = _prefix_mask(prefix, 32)
        net_ip = raw_ip & mask
        if strict and raw_ip != net_ip:
            raise ValueError(s + " has host bits set")
        self.prefixlen = prefix
        self._mask = mask
        self._hostmask = 0xFFFFFFFF ^ mask
        self.network_address = IPv4Address(net_ip)
        self.broadcast_address = IPv4Address(net_ip | self._hostmask)
        self.netmask = IPv4Address(mask)
        self.hostmask = IPv4Address(self._hostmask)
        self.num_addresses = 1 << (32 - prefix)

    @property
    def with_prefixlen(self):
        return str(self.network_address) + "/" + str(self.prefixlen)

    def __contains__(self, other):
        if not isinstance(other, IPv4Address):
            return False
        return (other._ip & self._mask) == self.network_address._ip

    def overlaps(self, other):
        if not isinstance(other, IPv4Network):
            raise TypeError("Expected IPv4Network")
        return (other.network_address._ip in self) or (other.broadcast_address._ip in self) or (self.network_address._ip in other)

    def _contains_int(self, ip):
        return (ip & self._mask) == self.network_address._ip

    def hosts(self):
        if self.prefixlen == 32:
            return [self.network_address]
        if self.prefixlen == 31:
            return [self.network_address, self.broadcast_address]
        out = []
        cur = self.network_address._ip + 1
        end = self.broadcast_address._ip
        while cur < end:
            out.append(IPv4Address(cur))
            cur += 1
        return out

    def subnets(self, prefixlen_diff=1):
        new_prefix = self.prefixlen + prefixlen_diff
        if new_prefix > 32:
            raise ValueError("new prefix must be <= 32")
        step = 1 << (32 - new_prefix)
        out = []
        cur = self.network_address._ip
        end = self.broadcast_address._ip
        while cur <= end:
            out.append(IPv4Network(str(IPv4Address(cur)) + "/" + str(new_prefix)))
            cur += step
        return out

    def __str__(self):
        return self.with_prefixlen

    def __repr__(self):
        return "IPv4Network(" + repr(self.with_prefixlen) + ")"

    def __eq__(self, other):
        if isinstance(other, IPv4Network):
            return self.network_address._ip == other.network_address._ip and self.prefixlen == other.prefixlen
        return False


class IPv6Network:
    def __init__(self, address, strict=True):
        self.version = 6
        self.max_prefixlen = 128
        s = str(address)
        slash = s.find("/")
        if slash < 0:
            addr_part = s
            prefix = 128
        else:
            addr_part = s[:slash]
            prefix = _parse_prefixlen(s[slash + 1:], 128)
        raw_ip = _parse_ipv6_int(addr_part)
        mask = _prefix_mask(prefix, 128)
        full = (1 << 128) - 1
        net_ip = raw_ip & mask
        if strict and raw_ip != net_ip:
            raise ValueError(s + " has host bits set")
        self.prefixlen = prefix
        self._mask = mask
        self._hostmask = full ^ mask
        self.network_address = IPv6Address(net_ip)
        self.broadcast_address = IPv6Address(net_ip | self._hostmask)
        self.netmask = IPv6Address(mask)
        self.num_addresses = 1 << (128 - prefix)

    @property
    def with_prefixlen(self):
        return str(self.network_address) + "/" + str(self.prefixlen)

    def __contains__(self, other):
        if not isinstance(other, IPv6Address):
            return False
        return (other._ip & self._mask) == self.network_address._ip

    def overlaps(self, other):
        if not isinstance(other, IPv6Network):
            raise TypeError("Expected IPv6Network")
        return (
            ((other.network_address._ip & self._mask) == self.network_address._ip)
            or ((self.network_address._ip & other._mask) == other.network_address._ip)
        )

    def __str__(self):
        return self.with_prefixlen

    def __repr__(self):
        return "IPv6Network(" + repr(self.with_prefixlen) + ")"

    def __eq__(self, other):
        if isinstance(other, IPv6Network):
            return self.network_address._ip == other.network_address._ip and self.prefixlen == other.prefixlen
        return False


def ip_address(address):
    if isinstance(address, IPv4Address) or isinstance(address, IPv6Address):
        return address
    if isinstance(address, int):
        if address >= 0 and address <= 0xFFFFFFFF:
            return IPv4Address(address)
        return IPv6Address(address)
    if isinstance(address, bytes):
        if len(address) == 4:
            return IPv4Address(address)
        if len(address) == 16:
            return IPv6Address(address)
        raise ValueError("Invalid byte length for IP address")
    s = str(address)
    if ":" in s:
        return IPv6Address(s)
    return IPv4Address(s)


def ip_network(address, strict=True):
    s = str(address)
    if ":" in s:
        return IPv6Network(s, strict=strict)
    return IPv4Network(s, strict=strict)
"##;

const HTTP_SRC: &str = r##"
OK = 200
CREATED = 201
ACCEPTED = 202
NO_CONTENT = 204
MOVED_PERMANENTLY = 301
FOUND = 302
SEE_OTHER = 303
NOT_MODIFIED = 304
TEMPORARY_REDIRECT = 307
PERMANENT_REDIRECT = 308
BAD_REQUEST = 400
UNAUTHORIZED = 401
FORBIDDEN = 403
NOT_FOUND = 404
METHOD_NOT_ALLOWED = 405
INTERNAL_SERVER_ERROR = 500
NOT_IMPLEMENTED = 501
BAD_GATEWAY = 502
SERVICE_UNAVAILABLE = 503
"##;

const HTTP_CLIENT_SRC: &str = r##"
import socket
import ssl

HTTP_PORT = 80
HTTPS_PORT = 443

responses = {
    200: "OK",
    201: "Created",
    202: "Accepted",
    204: "No Content",
    301: "Moved Permanently",
    302: "Found",
    303: "See Other",
    304: "Not Modified",
    307: "Temporary Redirect",
    308: "Permanent Redirect",
    400: "Bad Request",
    401: "Unauthorized",
    403: "Forbidden",
    404: "Not Found",
    405: "Method Not Allowed",
    500: "Internal Server Error",
    501: "Not Implemented",
    502: "Bad Gateway",
    503: "Service Unavailable",
}


class HTTPException(Exception):
    pass


class NotConnected(HTTPException):
    pass


class InvalidURL(HTTPException):
    pass


class UnknownProtocol(HTTPException):
    pass


class BadStatusLine(HTTPException):
    pass


class IncompleteRead(HTTPException):
    pass


def _join_bytes(chunks):
    buf = []
    for chunk in chunks:
        for b in chunk:
            buf.append(b)
    return bytes(buf)


def _strip_crlf(line):
    n = len(line)
    if n >= 2 and line[n - 2] == "\r" and line[n - 1] == "\n":
        return line[:n - 2]
    if n >= 1 and (line[n - 1] == "\n" or line[n - 1] == "\r"):
        return line[:n - 1]
    return line


def _parse_hex_int(s):
    s = s.strip()
    semi = s.find(";")
    if semi >= 0:
        s = s[:semi].strip()
    if len(s) == 0:
        raise BadStatusLine("Invalid chunk size")
    val = 0
    for ch in s:
        o = ord(ch)
        if o >= 48 and o <= 57:
            d = o - 48
        elif o >= 65 and o <= 70:
            d = o - 55
        elif o >= 97 and o <= 102:
            d = o - 87
        else:
            raise BadStatusLine("Invalid hex digit in chunk size")
        val = (val << 4) | d
    return val


class HTTPMessage:
    def __init__(self):
        self._items = []

    def add_header(self, name, value):
        self._items.append((name, value))

    def __setitem__(self, name, value):
        self._items.append((name, value))

    def __getitem__(self, name):
        low = name.lower()
        for pair in self._items:
            if pair[0].lower() == low:
                return pair[1]
        return None

    def get(self, name, default=None):
        val = self[name]
        if val is None:
            return default
        return val

    def get_all(self, name, default=None):
        low = name.lower()
        out = []
        for pair in self._items:
            if pair[0].lower() == low:
                out.append(pair[1])
        if len(out) == 0:
            return default
        return out

    def items(self):
        return list(self._items)

    def keys(self):
        out = []
        for pair in self._items:
            out.append(pair[0])
        return out

    def values(self):
        out = []
        for pair in self._items:
            out.append(pair[1])
        return out

    def __contains__(self, name):
        low = name.lower()
        for pair in self._items:
            if pair[0].lower() == low:
                return True
        return False

    def __len__(self):
        return len(self._items)

    def get_content_type(self):
        ct = self.get("Content-Type", "text/plain")
        semi = ct.find(";")
        if semi >= 0:
            ct = ct[:semi]
        return ct.strip().lower()


def _read_line_from_sock(sock, buf_holder):
    buf = buf_holder[0]
    while True:
        i = 0
        n = len(buf)
        while i < n:
            if buf[i] == 10:
                line = buf[:i + 1]
                buf_holder[0] = buf[i + 1:]
                return line
            i += 1
        chunk = sock.recv(4096)
        if len(chunk) == 0:
            buf_holder[0] = bytes([])
            return buf
        buf = _join_bytes([buf, chunk])


def _read_exact_from_sock(sock, buf_holder, count):
    chunks = []
    need = count
    buf = buf_holder[0]
    if len(buf) > 0:
        take = buf[:need]
        buf_holder[0] = buf[len(take):]
        chunks.append(take)
        need -= len(take)
    while need > 0:
        chunk = sock.recv(need if need < 65536 else 65536)
        if len(chunk) == 0:
            break
        chunks.append(chunk)
        need -= len(chunk)
    return _join_bytes(chunks)


def _read_all_from_sock(sock, buf_holder):
    chunks = []
    if len(buf_holder[0]) > 0:
        chunks.append(buf_holder[0])
        buf_holder[0] = bytes([])
    while True:
        chunk = sock.recv(65536)
        if len(chunk) == 0:
            break
        chunks.append(chunk)
    return _join_bytes(chunks)


def _read_headers_from_holder(sock, buf_holder):
    msg = HTTPMessage()
    while True:
        raw = _read_line_from_sock(sock, buf_holder)
        if len(raw) == 0:
            break
        line = _strip_crlf(raw.decode("utf-8"))
        if len(line) == 0:
            break
        colon = line.find(":")
        if colon > 0:
            k = line[:colon].strip()
            v = line[colon + 1:].strip()
            msg.add_header(k, v)
    return msg


class HTTPResponse:
    def __init__(self, sock, method=None):
        self._sock = sock
        self._method = method if method is not None else "GET"
        self._buf = [bytes([])]
        self._body = None
        self._pos = 0
        self.closed = False
        self.version = 11
        self.status = 0
        self.code = 0
        self.reason = ""
        self.headers = HTTPMessage()
        self.msg = self.headers

    def begin(self):
        raw = _read_line_from_sock(self._sock, self._buf)
        if len(raw) == 0:
            raise BadStatusLine("Empty status line")
        line = _strip_crlf(raw.decode("utf-8"))
        if not line.startswith("HTTP/"):
            raise BadStatusLine(line)
        parts = line.split(" ", 2)
        if len(parts) < 2:
            raise BadStatusLine(line)
        ver_str = parts[0]
        if ver_str == "HTTP/1.0":
            self.version = 10
        else:
            self.version = 11
        self.status = int(parts[1])
        self.code = self.status
        self.reason = parts[2] if len(parts) > 2 else ""
        self.headers = _read_headers_from_holder(self._sock, self._buf)
        self.msg = self.headers

    def _load_body(self):
        if self._body is not None:
            return self._body
        if self._method == "HEAD" or self.status == 204 or self.status == 304 or (self.status >= 100 and self.status < 200):
            self._body = bytes([])
            return self._body
        te = self.headers.get("Transfer-Encoding", "")
        if "chunked" in te.lower():
            chunks = []
            while True:
                sz_raw = _read_line_from_sock(self._sock, self._buf)
                if len(sz_raw) == 0:
                    break
                sz = _parse_hex_int(_strip_crlf(sz_raw.decode("utf-8")))
                if sz == 0:
                    _read_line_from_sock(self._sock, self._buf)
                    break
                chunks.append(_read_exact_from_sock(self._sock, self._buf, sz))
                _read_line_from_sock(self._sock, self._buf)
            self._body = _join_bytes(chunks)
            return self._body
        cl = self.headers.get("Content-Length")
        if cl is not None:
            n = int(cl.strip())
            self._body = _read_exact_from_sock(self._sock, self._buf, n)
            return self._body
        self._body = _read_all_from_sock(self._sock, self._buf)
        return self._body

    def read(self, amt=None):
        body = self._load_body()
        if amt is None or amt < 0:
            out = body[self._pos:]
            self._pos = len(body)
            return out
        out = body[self._pos:self._pos + amt]
        self._pos += len(out)
        return out

    def getheader(self, name, default=None):
        return self.headers.get(name, default)

    def getheaders(self):
        return self.headers.items()

    def close(self):
        self.closed = True

    def __enter__(self):
        return self

    def __exit__(self, exc_type, exc_val, exc_tb):
        self.close()
        return False


class HTTPConnection:
    def __init__(self, host, port=None, timeout=None, source_address=None):
        self.host = host
        self.port = HTTP_PORT if port is None else int(port)
        self.timeout = timeout
        self.source_address = source_address
        self._sock = None
        self._last_method = "GET"
        self._debuglevel = 0

    def set_debuglevel(self, level):
        self._debuglevel = level

    def connect(self):
        self._sock = socket.create_connection((self.host, self.port), self.timeout, self.source_address)

    def request(self, method, url, body=None, headers=None):
        if self._sock is None:
            self.connect()
        self._last_method = method
        hdrs = {}
        has_host = False
        has_cl = False
        has_conn = False
        if headers is not None:
            for k in headers:
                low = k.lower()
                if low == "host":
                    has_host = True
                elif low == "content-length":
                    has_cl = True
                elif low == "connection":
                    has_conn = True
                hdrs[k] = headers[k]
        if not has_host:
            if (self.port == 80):
                hdrs["Host"] = self.host
            else:
                hdrs["Host"] = self.host + ":" + str(self.port)
        payload = bytes([])
        if body is not None:
            if isinstance(body, str):
                payload = body.encode("utf-8")
            elif isinstance(body, bytes):
                payload = body
            else:
                payload = bytes(body)
            if not has_cl:
                hdrs["Content-Length"] = str(len(payload))
        if not has_conn:
            hdrs["Connection"] = "close"
        target = url if len(url) > 0 else "/"
        lines = [method + " " + target + " HTTP/1.1\r\n"]
        for k in hdrs:
            lines.append(k + ": " + str(hdrs[k]) + "\r\n")
        lines.append("\r\n")
        head_bytes = "".join(lines).encode("utf-8")
        self._sock.sendall(head_bytes)
        if len(payload) > 0:
            self._sock.sendall(payload)

    def getresponse(self):
        if self._sock is None:
            raise NotConnected("Not connected")
        resp = HTTPResponse(self._sock, method=self._last_method)
        resp.begin()
        return resp

    def close(self):
        if self._sock is not None:
            self._sock.close()
            self._sock = None


class HTTPSConnection(HTTPConnection):
    def __init__(self, host, port=None, timeout=None, source_address=None, context=None):
        self.host = host
        self.port = HTTPS_PORT if port is None else int(port)
        self.timeout = timeout
        self.source_address = source_address
        self._sock = None
        self._last_method = "GET"
        self._debuglevel = 0
        self._has_ctx = context is not None
        if context is not None:
            self._context = context

    def connect(self):
        raw = socket.create_connection((self.host, self.port), self.timeout, self.source_address)
        if self._has_ctx:
            ctx = self._context
        else:
            ctx = ssl.create_default_context()
        self._sock = ctx.wrap_socket(raw, server_hostname=self.host)
"##;

const HTTP_SERVER_SRC: &str = r##"
import http.client
import socket


def _join_bytes(chunks):
    buf = []
    for chunk in chunks:
        for b in chunk:
            buf.append(b)
    return bytes(buf)


def _strip_crlf(line):
    n = len(line)
    if n >= 2 and line[n - 2] == "\r" and line[n - 1] == "\n":
        return line[:n - 2]
    if n >= 1 and (line[n - 1] == "\n" or line[n - 1] == "\r"):
        return line[:n - 1]
    return line


class _ConnReader:
    def __init__(self, sock):
        self._sock = sock
        self._buf = bytes([])

    def readline(self):
        while True:
            i = 0
            n = len(self._buf)
            while i < n:
                if self._buf[i] == 10:
                    out = self._buf[:i + 1]
                    self._buf = self._buf[i + 1:]
                    return out
                i += 1
            chunk = self._sock.recv(4096)
            if len(chunk) == 0:
                out = self._buf
                self._buf = bytes([])
                return out
            self._buf = _join_bytes([self._buf, chunk])

    def read(self, size=-1):
        if size is None or size < 0:
            chunks = []
            if len(self._buf) > 0:
                chunks.append(self._buf)
                self._buf = bytes([])
            while True:
                chunk = self._sock.recv(65536)
                if len(chunk) == 0:
                    break
                chunks.append(chunk)
            return _join_bytes(chunks)
        chunks = []
        need = size
        if len(self._buf) > 0:
            take = self._buf[:need]
            self._buf = self._buf[len(take):]
            chunks.append(take)
            need -= len(take)
        while need > 0:
            chunk = self._sock.recv(need if need < 65536 else 65536)
            if len(chunk) == 0:
                break
            chunks.append(chunk)
            need -= len(chunk)
        return _join_bytes(chunks)


class _ConnWriter:
    def __init__(self, sock):
        self._sock = sock

    def write(self, data):
        raw = data.encode("utf-8") if isinstance(data, str) else (data if isinstance(data, bytes) else bytes(data))
        self._sock.sendall(raw)
        return len(raw)

    def flush(self):
        return None


class BaseHTTPRequestHandler:
    protocol_version = "HTTP/1.0"

    def __init__(self, request, client_address, server):
        self.connection = request
        self.client_address = client_address
        self.server = server
        self.rfile = _ConnReader(request)
        self.wfile = _ConnWriter(request)
        self.command = ""
        self.path = ""
        self.request_version = ""
        self.headers = http.client.HTTPMessage()
        self._headers_buf = []
        self.handle_one_request()

    def parse_request(self):
        raw = self.rfile.readline()
        if len(raw) == 0:
            return False
        line = _strip_crlf(raw.decode("utf-8"))
        parts = line.split(" ")
        if len(parts) < 2:
            self.send_error(400, "Bad request syntax")
            return False
        self.command = parts[0]
        self.path = parts[1]
        self.request_version = parts[2] if len(parts) > 2 else "HTTP/0.9"
        hdrs = http.client.HTTPMessage()
        while True:
            hraw = self.rfile.readline()
            if len(hraw) == 0:
                break
            hline = _strip_crlf(hraw.decode("utf-8"))
            if len(hline) == 0:
                break
            colon = hline.find(":")
            if colon > 0:
                hdrs.add_header(hline[:colon].strip(), hline[colon + 1:].strip())
        self.headers = hdrs
        return True

    def handle_one_request(self):
        if not self.parse_request():
            return
        cmd = self.command
        if cmd == "GET":
            self.do_GET()
        elif cmd == "HEAD":
            self.do_HEAD()
        elif cmd == "POST":
            self.do_POST()
        elif cmd == "PUT":
            self.do_PUT()
        elif cmd == "DELETE":
            self.do_DELETE()
        elif cmd == "OPTIONS":
            self.do_OPTIONS()
        elif cmd == "PATCH":
            self.do_PATCH()
        else:
            self.send_error(501, "Unsupported method")

    def do_GET(self):
        self.send_error(501, "Unsupported method")

    def do_HEAD(self):
        self.send_error(501, "Unsupported method")

    def do_POST(self):
        self.send_error(501, "Unsupported method")

    def do_PUT(self):
        self.send_error(501, "Unsupported method")

    def do_DELETE(self):
        self.send_error(501, "Unsupported method")

    def do_OPTIONS(self):
        self.send_error(501, "Unsupported method")

    def do_PATCH(self):
        self.send_error(501, "Unsupported method")

    def send_response(self, code, message=None):
        self.log_message("%s %s %d", self.command, self.path, code)
        if message is None:
            if code in http.client.responses:
                message = http.client.responses[code]
            else:
                message = ""
        self._headers_buf.append(self.protocol_version + " " + str(code) + " " + message + "\r\n")

    def send_header(self, keyword, value):
        self._headers_buf.append(str(keyword) + ": " + str(value) + "\r\n")

    def end_headers(self):
        self._headers_buf.append("\r\n")
        self.wfile.write("".join(self._headers_buf).encode("utf-8"))
        self._headers_buf = []

    def send_error(self, code, message=None):
        if message is None:
            message = http.client.responses.get(code, "Error")
        body = (str(code) + " " + message + "\n").encode("utf-8")
        self.send_response(code, message)
        self.send_header("Content-Type", "text/plain")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        if self.command != "HEAD":
            self.wfile.write(body)

    def log_message(self, format, *args):
        return None


class HTTPServer:
    def __init__(self, server_address, RequestHandlerClass):
        self.RequestHandlerClass = RequestHandlerClass
        self._sock = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
        self._sock.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
        self._sock.bind(server_address)
        self._sock.listen(5)
        self.server_address = self._sock.getsockname()
        self.server_port = self.server_address[1]
        self._shutdown = False

    def handle_request(self):
        pair = self._sock.accept()
        conn = pair[0]
        addr = pair[1]
        try:
            self.RequestHandlerClass(conn, addr, self)
        finally:
            conn.close()

    def serve_forever(self):
        self._shutdown = False
        while not self._shutdown:
            self.handle_request()

    def shutdown(self):
        self._shutdown = True

    def server_close(self):
        self._sock.close()

    def __enter__(self):
        return self

    def __exit__(self, exc_type, exc_val, exc_tb):
        self.server_close()
        return False
"##;

const URLLIB_REQUEST_SRC: &str = r##"
import http.client
import io
import os
import ssl


class URLError(OSError):
    pass


class HTTPError(URLError):
    pass


def _split_url(url):
    sep = url.find("://")
    if sep < 0:
        raise ValueError("unknown url type: " + repr(url))
    scheme = url[:sep].lower()
    rest = url[sep + 3:]
    frag_idx = rest.find("#")
    if frag_idx >= 0:
        rest = rest[:frag_idx]
    slash = rest.find("/")
    qmark = rest.find("?")
    cut = -1
    if slash >= 0 and qmark >= 0:
        cut = slash if slash < qmark else qmark
    elif slash >= 0:
        cut = slash
    elif qmark >= 0:
        cut = qmark
    if cut < 0:
        netloc = rest
        path = "/"
    else:
        netloc = rest[:cut]
        path = rest[cut:]
        if not path.startswith("/"):
            path = "/" + path
    return (scheme, netloc, path)


def _split_host_port(netloc, default_port):
    if netloc.startswith("["):
        end = netloc.find("]")
        if end < 0:
            raise ValueError("Invalid IPv6 URL host: " + repr(netloc))
        host = netloc[1:end]
        if end + 1 < len(netloc) and netloc[end + 1] == ":":
            port = int(netloc[end + 2:])
        else:
            port = default_port
        return (host, port)
    colon = netloc.rfind(":")
    if colon >= 0:
        host = netloc[:colon]
        port = int(netloc[colon + 1:])
        return (host, port)
    return (netloc, default_port)


class _FileURLResponse:
    def __init__(self, path, url):
        self._path = path
        self.url = url
        self.status = None
        self.code = None
        self.headers = http.client.HTTPMessage()
        with io.open(path, "rb") as f:
            self._data = f.read()
        self._pos = 0
        self.closed = False

    def read(self, amt=None):
        if amt is None or amt < 0:
            out = self._data[self._pos:]
            self._pos = len(self._data)
            return out
        out = self._data[self._pos:self._pos + amt]
        self._pos += len(out)
        return out

    def geturl(self):
        return self.url

    def getcode(self):
        return self.status

    def close(self):
        self.closed = True

    def __enter__(self):
        return self

    def __exit__(self, exc_type, exc_val, exc_tb):
        self.close()
        return False


class _HTTPURLResponse:
    def __init__(self, conn, resp, url):
        self._conn = conn
        self._resp = resp
        self.url = url
        self.status = resp.status
        self.code = resp.status
        self.reason = resp.reason
        self.headers = resp.headers

    def read(self, amt=None):
        return self._resp.read(amt)

    def getheader(self, name, default=None):
        return self._resp.getheader(name, default)

    def geturl(self):
        return self.url

    def getcode(self):
        return self.status

    def close(self):
        self._resp.close()
        self._conn.close()

    def __enter__(self):
        return self

    def __exit__(self, exc_type, exc_val, exc_tb):
        self.close()
        return False


class Request:
    def __init__(self, url, data=None, headers=None, method=None):
        self.full_url = url
        self.data = data
        self.headers = {}
        if headers is not None:
            for k in headers:
                self.headers[k] = headers[k]
        self._method = method

    def add_header(self, key, val):
        self.headers[key] = val

    def get_header(self, header_name, default=None):
        low = header_name.lower()
        for k in self.headers:
            if k.lower() == low:
                return self.headers[k]
        return default

    def get_method(self):
        if self._method is not None:
            return self._method
        if self.data is not None:
            return "POST"
        return "GET"


def urlopen(url, data=None, timeout=None, cafile=None, capath=None, context=None):
    if isinstance(url, Request):
        cur_url = url.full_url
        method = url.get_method()
        req_data = data if data is not None else url.data
        req_headers = dict(url.headers)
    else:
        cur_url = url
        req_data = data
        method = "POST" if data is not None else "GET"
        req_headers = {}

    redirects = 0
    while True:
        parts = _split_url(cur_url)
        scheme = parts[0]
        netloc = parts[1]
        path = parts[2]
        if scheme == "file":
            file_path = path if len(netloc) == 0 else (netloc + path)
            if not os.path.exists(file_path):
                raise URLError("File not found: " + file_path)
            return _FileURLResponse(file_path, cur_url)
        if scheme == "http":
            hp = _split_host_port(netloc, 80)
            conn = http.client.HTTPConnection(hp[0], hp[1], timeout=timeout)
        elif scheme == "https":
            hp = _split_host_port(netloc, 443)
            if context is None and (cafile is not None or capath is not None):
                ctx = ssl.create_default_context(cafile=cafile, capath=capath)
            else:
                ctx = context
            conn = http.client.HTTPSConnection(hp[0], hp[1], timeout=timeout, context=ctx)
        else:
            raise URLError("unknown url type: " + repr(scheme))

        conn.request(method, path, body=req_data, headers=req_headers)
        resp = conn.getresponse()
        if resp.status in (301, 302, 303, 307, 308):
            loc = resp.getheader("Location")
            if loc is not None and redirects < 10:
                redirects += 1
                resp.close()
                conn.close()
                if "://" in loc:
                    cur_url = loc
                elif loc.startswith("/"):
                    cur_url = scheme + "://" + netloc + loc
                else:
                    cur_url = scheme + "://" + netloc + "/" + loc
                if resp.status in (301, 302, 303) and method == "POST":
                    method = "GET"
                    req_data = None
                continue
        if resp.status >= 400:
            code = resp.status
            reason = resp.reason
            resp.close()
            conn.close()
            raise HTTPError("HTTP Error " + str(code) + ": " + reason)
        return _HTTPURLResponse(conn, resp, cur_url)
"##;

const EMAIL_SRC: &str = r##"
# Minimal package root for email.message / email.parser without circular imports.
"##;

const EMAIL_MESSAGE_SRC: &str = r##"
import base64
import quopri


def _str_replace(text, old, new):
    parts = []
    start = 0
    step = len(old)
    if step == 0:
        return text
    while True:
        idx = text.find(old, start)
        if idx < 0:
            parts.append(text[start:])
            break
        parts.append(text[start:idx])
        parts.append(new)
        start = idx + step
    return "".join(parts)


def _extract_param(header_val, param_name, lowercase=False):
    if header_val is None:
        return None
    target = param_name.lower()
    parts = header_val.split(";")
    i = 1
    while i < len(parts):
        seg = parts[i].strip()
        eq = seg.find("=")
        if eq > 0:
            k = seg[:eq].strip().lower()
            if k == target:
                v = seg[eq + 1:].strip()
                if len(v) >= 2 and v[0] == "\"" and v[len(v) - 1] == "\"":
                    v = v[1:len(v) - 1]
                if lowercase:
                    return v.lower()
                return v
        i += 1
    return None


class Message:
    def __init__(self):
        self._headers = []
        self._payload = ""
        self._default_type = "text/plain"
        self._is_multipart = False
        self._parts = []

    def __setitem__(self, name, val):
        self._headers.append((str(name), str(val)))

    def __getitem__(self, name):
        low = name.lower()
        for pair in self._headers:
            if pair[0].lower() == low:
                return pair[1]
        return None

    def __delitem__(self, name):
        low = name.lower()
        kept = []
        for pair in self._headers:
            if pair[0].lower() != low:
                kept.append(pair)
        self._headers = kept

    def __contains__(self, name):
        low = name.lower()
        for pair in self._headers:
            if pair[0].lower() == low:
                return True
        return False

    def __len__(self):
        return len(self._headers)

    def get(self, name, failobj=None):
        val = self[name]
        if val is None:
            return failobj
        return val

    def get_all(self, name, failobj=None):
        low = name.lower()
        out = []
        for pair in self._headers:
            if pair[0].lower() == low:
                out.append(pair[1])
        if len(out) == 0:
            return failobj
        return out

    def add_header(self, _name, _value):
        self._headers.append((str(_name), str(_value)))

    def replace_header(self, _name, _value):
        low = _name.lower()
        i = 0
        while i < len(self._headers):
            if self._headers[i][0].lower() == low:
                self._headers[i] = (str(_name), str(_value))
                return
            i += 1
        raise KeyError(_name)

    def keys(self):
        out = []
        for pair in self._headers:
            out.append(pair[0])
        return out

    def values(self):
        out = []
        for pair in self._headers:
            out.append(pair[1])
        return out

    def items(self):
        return list(self._headers)

    def get_default_type(self):
        return self._default_type

    def set_default_type(self, ctype):
        self._default_type = ctype

    def get_content_type(self):
        raw = self.get("Content-Type")
        if raw is None:
            return self._default_type
        semi = raw.find(";")
        if semi >= 0:
            raw = raw[:semi]
        ct = raw.strip().lower()
        if "/" not in ct:
            return self._default_type
        return ct

    def get_content_maintype(self):
        ct = self.get_content_type()
        return ct.split("/", 1)[0]

    def get_content_subtype(self):
        ct = self.get_content_type()
        parts = ct.split("/", 1)
        return parts[1] if len(parts) > 1 else ""

    def get_content_charset(self, failobj=None):
        raw = self.get("Content-Type")
        cs = _extract_param(raw, "charset", True)
        if cs is None:
            return failobj
        return cs

    def get_boundary(self, failobj=None):
        raw = self.get("Content-Type")
        b = _extract_param(raw, "boundary")
        if b is None:
            return failobj
        return b

    def is_multipart(self):
        return self._is_multipart or self.get_content_maintype() == "multipart"

    def set_payload(self, payload, charset=None):
        if isinstance(payload, list):
            self._is_multipart = True
            self._parts = payload
            self._payload = ""
        else:
            self._is_multipart = False
            self._parts = []
            self._payload = payload
        if charset is not None:
            if "Content-Type" not in self:
                self["Content-Type"] = "text/plain; charset=\"" + str(charset) + "\""

    def get_payload(self, i=None, decode=False):
        if self._is_multipart:
            if i is None:
                return list(self._parts)
            return self._parts[i]
        if i is not None:
            raise TypeError("Expected list, got payload scalar")
        if not decode:
            return self._payload
        cte = self.get("Content-Transfer-Encoding", "").strip().lower()
        raw = self._payload.encode("utf-8") if isinstance(self._payload, str) else self._payload
        if cte == "base64":
            return base64.b64decode(raw)
        if cte == "quoted-printable":
            return quopri.decodestring(raw)
        return raw

    def attach(self, payload):
        if not self._is_multipart:
            self._is_multipart = True
            self._parts = []
        self._parts.append(payload)

    def as_string(self):
        lines = []
        for pair in self._headers:
            lines.append(pair[0] + ": " + pair[1] + "\n")
        lines.append("\n")
        if self._is_multipart:
            boundary = self.get_boundary("pyib_boundary")
            for part in self._parts:
                lines.append("--" + boundary + "\n")
                lines.append(part.as_string())
                if not lines[len(lines) - 1].endswith("\n"):
                    lines.append("\n")
            lines.append("--" + boundary + "--\n")
        else:
            if isinstance(self._payload, bytes):
                lines.append(self._payload.decode("utf-8"))
            else:
                lines.append(str(self._payload))
        return "".join(lines)

    def as_bytes(self):
        return self.as_string().encode("utf-8")

    def __str__(self):
        return self.as_string()


class EmailMessage(Message):
    def __init__(self):
        self._headers = []
        self._payload = ""
        self._default_type = "text/plain"
        self._is_multipart = False
        self._parts = []

    def set_content(self, content, subtype="plain", charset="utf-8"):
        self._is_multipart = False
        self._parts = []
        if "Content-Type" in self:
            del self["Content-Type"]
        if isinstance(content, bytes):
            self["Content-Type"] = "application/octet-stream"
            self["Content-Transfer-Encoding"] = "base64"
            self._payload = base64.b64encode(content).decode("utf-8")
        else:
            self["Content-Type"] = "text/" + subtype + "; charset=\"" + charset + "\""
            text = str(content)
            if not text.endswith("\n"):
                text = text + "\n"
            self._payload = text

    def get_content(self):
        if self._is_multipart:
            return list(self._parts)
        cte = self.get("Content-Transfer-Encoding", "").strip().lower()
        if cte == "base64":
            raw = self._payload.encode("utf-8") if isinstance(self._payload, str) else self._payload
            return base64.b64decode(raw)
        if cte == "quoted-printable":
            raw = self._payload.encode("utf-8") if isinstance(self._payload, str) else self._payload
            return quopri.decodestring(raw).decode("utf-8")
        return self._payload
"##;

const EMAIL_PARSER_SRC: &str = r##"
import email.message


def _normalize_newlines(text):
    parts = []
    i = 0
    n = len(text)
    while i < n:
        ch = text[i]
        if ch == "\r":
            if i + 1 < n and text[i + 1] == "\n":
                i += 1
            parts.append("\n")
        else:
            parts.append(ch)
        i += 1
    return "".join(parts)


def _parse_message_str(text, headersonly=False):
    norm = _normalize_newlines(text)
    msg = email.message.Message()
    sep = norm.find("\n\n")
    if sep < 0:
        header_block = norm
        body = ""
    else:
        header_block = norm[:sep]
        body = norm[sep + 2:]

    cur_name = None
    cur_val = ""
    for line in header_block.split("\n"):
        if len(line) == 0:
            continue
        if line[0] == " " or line[0] == "\t":
            if cur_name is not None:
                cur_val = cur_val + " " + line.strip()
        else:
            if cur_name is not None:
                msg.add_header(cur_name, cur_val)
            colon = line.find(":")
            if colon > 0:
                cur_name = line[:colon].strip()
                cur_val = line[colon + 1:].strip()
            else:
                cur_name = None
                cur_val = ""
    if cur_name is not None:
        msg.add_header(cur_name, cur_val)

    if headersonly:
        return msg

    boundary = msg.get_boundary()
    if msg.get_content_maintype() == "multipart" and boundary is not None:
        marker = "--" + boundary
        end_marker = marker + "--"
        raw_parts = body.split(marker)
        parsed = []
        i = 1
        while i < len(raw_parts):
            chunk = raw_parts[i]
            if chunk.startswith("--"):
                break
            if chunk.startswith("\n"):
                chunk = chunk[1:]
            if chunk.endswith("\n"):
                chunk = chunk[:len(chunk) - 1]
            if chunk != end_marker:
                parsed.append(_parse_message_str(chunk, False))
            i += 1
        msg.set_payload(parsed)
    else:
        msg.set_payload(body)
    return msg


class Parser:
    def __init__(self):
        self._headersonly = False

    def parsestr(self, text, headersonly=False):
        return _parse_message_str(text, headersonly or self._headersonly)

    def parse(self, fp, headersonly=False):
        return self.parsestr(fp.read(), headersonly=headersonly)


class HeaderParser(Parser):
    def __init__(self):
        self._headersonly = True


class BytesParser:
    def __init__(self):
        self._headersonly = False

    def parsebytes(self, text, headersonly=False):
        return _parse_message_str(text.decode("utf-8"), headersonly or self._headersonly)

    def parse(self, fp, headersonly=False):
        return self.parsebytes(fp.read(), headersonly=headersonly)
"##;

const FTPLIB_SRC: &str = r##"
import socket

FTP_PORT = 21
MAXLINE = 8192


class Error(Exception):
    pass


class error_reply(Error):
    pass


class error_temp(Error):
    pass


class error_perm(Error):
    pass


class error_proto(Error):
    pass


def _join_bytes(chunks):
    buf = []
    for chunk in chunks:
        for b in chunk:
            buf.append(b)
    return bytes(buf)


def _strip_crlf(line):
    n = len(line)
    if n >= 2 and line[n - 2] == "\r" and line[n - 1] == "\n":
        return line[:n - 2]
    if n >= 1 and (line[n - 1] == "\n" or line[n - 1] == "\r"):
        return line[:n - 1]
    return line


def _is_digits3(s):
    if len(s) < 3:
        return False
    return (s[0] >= "0" and s[0] <= "9") and (s[1] >= "0" and s[1] <= "9") and (s[2] >= "0" and s[2] <= "9")


def parse227(resp):
    if len(resp) < 3 or resp[:3] != "227":
        raise error_reply(resp)
    start = resp.find("(")
    end = resp.find(")", start + 1 if start >= 0 else 0)
    if start < 0 or end < 0:
        raise error_proto(resp)
    nums = resp[start + 1:end].split(",")
    if len(nums) != 6:
        raise error_proto(resp)
    host = nums[0].strip() + "." + nums[1].strip() + "." + nums[2].strip() + "." + nums[3].strip()
    port = (int(nums[4].strip()) << 8) + int(nums[5].strip())
    return (host, port)


def _parse_resp_prefix(resp, prefix):
    if not resp.startswith(prefix):
        raise error_reply(resp)
    q1 = resp.find("\"")
    if q1 < 0:
        return None
    q2 = resp.find("\"", q1 + 1)
    if q2 < 0:
        return None
    return resp[q1 + 1:q2]


class FTP:
    def __init__(self, host="", user="", passwd="", acct="", timeout=None):
        self.host = ""
        self.port = FTP_PORT
        self.timeout = timeout
        self.sock = None
        self._buf = bytes([])
        self.welcome = ""
        self.passiveserver = True
        if len(host) > 0:
            self.connect(host)
            if len(user) > 0:
                self.login(user, passwd, acct)

    def _readline(self):
        while True:
            i = 0
            n = len(self._buf)
            while i < n:
                if self._buf[i] == 10:
                    line = self._buf[:i + 1]
                    self._buf = self._buf[i + 1:]
                    return line.decode("utf-8")
                i += 1
            chunk = self.sock.recv(4096)
            if len(chunk) == 0:
                raise EOFError("FTP connection closed")
            self._buf = _join_bytes([self._buf, chunk])

    def _getmultiline(self):
        line = _strip_crlf(self._readline())
        if len(line) >= 4 and line[3] == "-":
            code = line[:3]
            lines = [line]
            while True:
                nextline = _strip_crlf(self._readline())
                lines.append(nextline)
                if len(nextline) >= 4 and nextline[:3] == code and nextline[3] == " ":
                    break
            return "\n".join(lines)
        return line

    def _getresp(self):
        resp = self._getmultiline()
        if len(resp) == 0:
            raise error_proto("Empty FTP response")
        c = resp[0]
        if c == "1" or c == "2" or c == "3":
            return resp
        if c == "4":
            raise error_temp(resp)
        if c == "5":
            raise error_perm(resp)
        raise error_proto(resp)

    def _putcmd(self, line):
        self.sock.sendall((line + "\r\n").encode("utf-8"))

    def connect(self, host="", port=0, timeout=-999):
        if len(host) > 0:
            self.host = host
        if port > 0:
            self.port = port
        if timeout != -999:
            self.timeout = timeout
        self.sock = socket.create_connection((self.host, self.port), self.timeout)
        self._buf = bytes([])
        self.welcome = self._getresp()
        return self.welcome

    def sendcmd(self, cmd):
        self._putcmd(cmd)
        return self._getresp()

    def voidcmd(self, cmd):
        resp = self.sendcmd(cmd)
        if resp[0] != "2":
            raise error_reply(resp)
        return resp

    def login(self, user="anonymous", passwd="", acct=""):
        if len(user) == 0:
            user = "anonymous"
        resp = self.sendcmd("USER " + user)
        if resp[0] == "3":
            resp = self.sendcmd("PASS " + passwd)
        if resp[0] == "3":
            resp = self.sendcmd("ACCT " + acct)
        if resp[0] != "2":
            raise error_reply(resp)
        return resp

    def pwd(self):
        resp = self.voidcmd("PWD")
        val = _parse_resp_prefix(resp, "257")
        return val if val is not None else resp

    def cwd(self, dirname):
        return self.voidcmd("CWD " + dirname)

    def mkd(self, dirname):
        resp = self.voidcmd("MKD " + dirname)
        val = _parse_resp_prefix(resp, "257")
        return val if val is not None else dirname

    def rmd(self, dirname):
        return self.voidcmd("RMD " + dirname)

    def delete(self, filename):
        return self.voidcmd("DELE " + filename)

    def rename(self, fromname, toname):
        resp = self.sendcmd("RNFR " + fromname)
        if resp[0] != "3":
            raise error_reply(resp)
        return self.voidcmd("RNTO " + toname)

    def size(self, filename):
        resp = self.sendcmd("SIZE " + filename)
        if resp[:3] == "213":
            return int(resp[3:].strip())
        return None

    def noop(self):
        return self.voidcmd("NOOP")

    def makepasv(self):
        return parse227(self.sendcmd("PASV"))

    def ntransfercmd(self, cmd):
        hp = self.makepasv()
        conn = socket.create_connection(hp, self.timeout)
        resp = self.sendcmd(cmd)
        if resp[0] != "1":
            conn.close()
            raise error_reply(resp)
        return conn

    def retrbinary(self, cmd, callback, blocksize=8192):
        self.voidcmd("TYPE I")
        conn = self.ntransfercmd(cmd)
        try:
            while True:
                data = conn.recv(blocksize)
                if len(data) == 0:
                    break
                callback(data)
        finally:
            conn.close()
        return self._getresp()

    def retrlines(self, cmd, callback=None):
        self.voidcmd("TYPE A")
        conn = self.ntransfercmd(cmd)
        chunks = []
        try:
            while True:
                data = conn.recv(8192)
                if len(data) == 0:
                    break
                chunks.append(data)
        finally:
            conn.close()
        text = _join_bytes(chunks).decode("utf-8")
        for line in text.split("\n"):
            cleaned = _strip_crlf(line)
            if len(cleaned) == 0:
                continue
            if callback is not None:
                callback(cleaned)
        return self._getresp()

    def storbinary(self, cmd, fp, blocksize=8192):
        self.voidcmd("TYPE I")
        conn = self.ntransfercmd(cmd)
        try:
            while True:
                buf = fp.read(blocksize)
                if len(buf) == 0:
                    break
                conn.sendall(buf)
        finally:
            conn.close()
        return self._getresp()

    def quit(self):
        resp = self.voidcmd("QUIT")
        self.close()
        return resp

    def close(self):
        if self.sock is not None:
            self.sock.close()
            self.sock = None

    def __enter__(self):
        return self

    def __exit__(self, exc_type, exc_val, exc_tb):
        if self.sock is not None:
            try:
                self.quit()
            except Exception:
                self.close()
        return False
"##;

const SMTPLIB_SRC: &str = r##"
import socket
import ssl

SMTP_PORT = 25
SMTP_SSL_PORT = 465


class SMTPException(OSError):
    pass


class SMTPServerDisconnected(SMTPException):
    pass


class SMTPResponseException(SMTPException):
    pass


class SMTPSenderRefused(SMTPResponseException):
    pass


class SMTPRecipientsRefused(SMTPException):
    pass


class SMTPDataError(SMTPResponseException):
    pass


class SMTPAuthenticationError(SMTPResponseException):
    pass


class SMTPHeloError(SMTPResponseException):
    pass


def _join_bytes(chunks):
    buf = []
    for chunk in chunks:
        for b in chunk:
            buf.append(b)
    return bytes(buf)


def _strip_crlf(line):
    n = len(line)
    if n >= 2 and line[n - 2] == "\r" and line[n - 1] == "\n":
        return line[:n - 2]
    if n >= 1 and (line[n - 1] == "\n" or line[n - 1] == "\r"):
        return line[:n - 1]
    return line


def _quoteaddr(addr):
    if "<" in addr and ">" in addr:
        return addr
    return "<" + addr + ">"


def _quotedata(data):
    out = []
    i = 0
    n = len(data)
    lines = []
    start = 0
    while i < n:
        if data[i] == "\r":
            lines.append(data[start:i])
            if i + 1 < n and data[i + 1] == "\n":
                i += 1
            start = i + 1
        elif data[i] == "\n":
            lines.append(data[start:i])
            start = i + 1
        i += 1
    if start < n:
        lines.append(data[start:])
    for line in lines:
        if line.startswith("."):
            out.append("." + line + "\r\n")
        else:
            out.append(line + "\r\n")
    out.append(".\r\n")
    return "".join(out)


class SMTP:
    def __init__(self, host="", port=0, local_hostname=None, timeout=None):
        self.host = host
        self.port = port if port > 0 else SMTP_PORT
        self.local_hostname = local_hostname if local_hostname is not None else "localhost"
        self.timeout = timeout
        self.sock = None
        self._buf = bytes([])
        self.helo_resp = None
        self.ehlo_resp = None
        self.esmtp_features = {}
        self.does_esmtp = False
        if len(host) > 0:
            self.connect(host, self.port)

    def _readline(self):
        while True:
            i = 0
            n = len(self._buf)
            while i < n:
                if self._buf[i] == 10:
                    line = self._buf[:i + 1]
                    self._buf = self._buf[i + 1:]
                    return line
                i += 1
            chunk = self.sock.recv(4096)
            if len(chunk) == 0:
                raise SMTPServerDisconnected("Connection unexpectedly closed")
            self._buf = _join_bytes([self._buf, chunk])

    def _send(self, raw):
        if self.sock is None:
            raise SMTPServerDisconnected("please run connect() first")
        self.sock.sendall(raw)

    def putcmd(self, cmd, args=""):
        if len(args) == 0:
            line = cmd + "\r\n"
        else:
            line = cmd + " " + args + "\r\n"
        self._send(line.encode("utf-8"))

    def getreply(self):
        if self.sock is None:
            raise SMTPServerDisconnected("please run connect() first")
        resp_lines = []
        errcode = -1
        while True:
            raw = self._readline()
            line = _strip_crlf(raw.decode("utf-8"))
            if len(line) < 3:
                raise SMTPServerDisconnected("Invalid SMTP reply: " + line)
            errcode = int(line[:3])
            resp_lines.append(line[4:] if len(line) > 4 else "")
            if len(line) < 4 or line[3] != "-":
                break
        return (errcode, "\n".join(resp_lines).encode("utf-8"))

    def docmd(self, cmd, args=""):
        self.putcmd(cmd, args)
        return self.getreply()

    def connect(self, host="localhost", port=0):
        self.host = host
        self.port = port if port > 0 else SMTP_PORT
        self.sock = socket.create_connection((self.host, self.port), self.timeout)
        self._buf = bytes([])
        return self.getreply()

    def helo(self, name=""):
        h = name if len(name) > 0 else self.local_hostname
        res = self.docmd("HELO", h)
        self.helo_resp = res[1]
        return res

    def ehlo(self, name=""):
        h = name if len(name) > 0 else self.local_hostname
        res = self.docmd("EHLO", h)
        code = res[0]
        msg = res[1]
        self.ehlo_resp = msg
        self.esmtp_features = {}
        if code == 250:
            self.does_esmtp = True
            lines = msg.decode("utf-8").split("\n")
            i = 1
            while i < len(lines):
                ln = lines[i].strip()
                if len(ln) > 0:
                    sp = ln.find(" ")
                    if sp > 0:
                        self.esmtp_features[ln[:sp].lower()] = ln[sp + 1:].strip()
                    else:
                        self.esmtp_features[ln.lower()] = ""
                i += 1
        return res

    def has_extn(self, opt):
        return opt.lower() in self.esmtp_features

    def ehlo_or_helo_if_needed(self):
        if self.helo_resp is None and self.ehlo_resp is None:
            res = self.ehlo()
            if res[0] < 200 or res[0] >= 300:
                res2 = self.helo()
                if res2[0] < 200 or res2[0] >= 300:
                    raise SMTPHeloError("HELO/EHLO failed: " + str(res2[0]))

    def mail(self, sender):
        return self.docmd("MAIL", "FROM:" + _quoteaddr(sender))

    def rcpt(self, recip):
        return self.docmd("RCPT", "TO:" + _quoteaddr(recip))

    def data(self, msg):
        res = self.docmd("DATA")
        if res[0] != 354:
            raise SMTPDataError("DATA command refused: " + str(res[0]))
        text = msg.decode("utf-8") if isinstance(msg, bytes) else str(msg)
        self._send(_quotedata(text).encode("utf-8"))
        return self.getreply()

    def sendmail(self, from_addr, to_addrs, msg):
        self.ehlo_or_helo_if_needed()
        res_m = self.mail(from_addr)
        if res_m[0] != 250:
            raise SMTPSenderRefused("MAIL FROM refused: " + str(res_m[0]))
        recips = [to_addrs] if isinstance(to_addrs, str) else list(to_addrs)
        refused = {}
        for r in recips:
            rr = self.rcpt(r)
            if rr[0] != 250 and rr[0] != 251:
                refused[r] = rr
        if len(refused) == len(recips):
            raise SMTPRecipientsRefused("All recipients refused")
        dr = self.data(msg)
        if dr[0] != 250:
            raise SMTPDataError("DATA rejected: " + str(dr[0]))
        return refused

    def send_message(self, msg, from_addr=None, to_addrs=None):
        sender = from_addr if from_addr is not None else msg["From"]
        if to_addrs is None:
            to_hdr = msg["To"]
            recips = [to_hdr] if to_hdr is not None else []
        elif isinstance(to_addrs, str):
            recips = [to_addrs]
        else:
            recips = list(to_addrs)
        return self.sendmail(sender, recips, msg.as_string())

    def starttls(self, context=None):
        res = self.docmd("STARTTLS")
        if res[0] != 220:
            raise SMTPResponseException("STARTTLS refused: " + str(res[0]))
        ctx = context if context is not None else ssl.create_default_context()
        self.sock = ctx.wrap_socket(self.sock, server_hostname=self.host)
        self._buf = bytes([])
        self.ehlo_resp = None
        self.helo_resp = None
        self.esmtp_features = {}
        return res

    def rset(self):
        return self.docmd("RSET")

    def noop(self):
        return self.docmd("NOOP")

    def quit(self):
        res = self.docmd("QUIT")
        self.close()
        return res

    def close(self):
        if self.sock is not None:
            self.sock.close()
            self.sock = None

    def __enter__(self):
        return self

    def __exit__(self, exc_type, exc_val, exc_tb):
        if self.sock is not None:
            try:
                self.quit()
            except Exception:
                self.close()
        return False


class SMTP_SSL(SMTP):
    def __init__(self, host="", port=0, local_hostname=None, timeout=None, context=None):
        self.host = host
        self.port = port if port > 0 else SMTP_SSL_PORT
        self.local_hostname = local_hostname if local_hostname is not None else "localhost"
        self.timeout = timeout
        self.sock = None
        self._buf = bytes([])
        self.helo_resp = None
        self.ehlo_resp = None
        self.esmtp_features = {}
        self.does_esmtp = False
        self._has_ctx = context is not None
        if context is not None:
            self._context = context
        if len(host) > 0:
            self.connect(host, self.port)

    def connect(self, host="localhost", port=0):
        self.host = host
        self.port = port if port > 0 else SMTP_SSL_PORT
        raw = socket.create_connection((self.host, self.port), self.timeout)
        if self._has_ctx:
            ctx = self._context
        else:
            ctx = ssl.create_default_context()
        self.sock = ctx.wrap_socket(raw, server_hostname=self.host)
        self._buf = bytes([])
        return self.getreply()
"##;

const THREADING_SRC: &str = r##"
import _thread
import time

TIMEOUT_MAX = _thread.TIMEOUT_MAX

class BrokenBarrierError(RuntimeError):
    pass

def local():
    raise TypeError("threading.local is supported as a native class base; direct local() construction is not supported")

def get_ident():
    return _thread.get_ident()

def _invoke_with_args(target, args):
    n = len(args)
    if n == 0:
        return target()
    if n == 1:
        return target(args[0])
    if n == 2:
        return target(args[0], args[1])
    if n == 3:
        return target(args[0], args[1], args[2])
    if n == 4:
        return target(args[0], args[1], args[2], args[3])
    if n == 5:
        return target(args[0], args[1], args[2], args[3], args[4])
    if n == 6:
        return target(args[0], args[1], args[2], args[3], args[4], args[5])
    if n == 7:
        return target(args[0], args[1], args[2], args[3], args[4], args[5], args[6])
    if n == 8:
        return target(args[0], args[1], args[2], args[3], args[4], args[5], args[6], args[7])
    raise RuntimeError("threading supports at most 8 positional arguments")

class Lock:
    def __init__(self):
        self._id = _thread._lock_new()

    def acquire(self, blocking=True, timeout=-1):
        b = 1 if blocking else 0
        t = -1.0 if timeout is None else float(timeout)
        if not blocking and t >= 0.0:
            raise ValueError("can't specify a timeout for a non-blocking call")
        return _thread._lock_acquire(self._id, b, t)

    def release(self):
        _thread._lock_release(self._id)

    def locked(self):
        return _thread._lock_locked(self._id)

    def __enter__(self):
        self.acquire()
        return True

    def __exit__(self, exc_type, exc_val, exc_tb):
        self.release()
        return False

class RLock:
    def __init__(self):
        self._id = _thread._rlock_new()

    def acquire(self, blocking=True, timeout=-1):
        b = 1 if blocking else 0
        t = -1.0 if timeout is None else float(timeout)
        if not blocking and t >= 0.0:
            raise ValueError("can't specify a timeout for a non-blocking call")
        return _thread._rlock_acquire(self._id, b, t)

    def release(self):
        _thread._rlock_release(self._id)

    def _is_owned(self):
        return _thread._rlock_locked(self._id)

    def __enter__(self):
        self.acquire()
        return True

    def __exit__(self, exc_type, exc_val, exc_tb):
        self.release()
        return False

class Condition:
    def __init__(self, lock=None):
        if lock is None:
            self._lock = RLock()
        else:
            self._lock = lock
        self._waiters_lock = _thread._lock_new()
        self._waiters = []

    def acquire(self, blocking=True, timeout=-1):
        return self._lock.acquire(blocking, timeout)

    def release(self):
        self._lock.release()

    def __enter__(self):
        return self._lock.__enter__()

    def __exit__(self, exc_type, exc_val, exc_tb):
        return self._lock.__exit__(exc_type, exc_val, exc_tb)

    def wait(self, timeout=None):
        waiter = _thread._lock_new()
        _thread._lock_acquire(waiter, 1, -1.0)
        _thread._lock_acquire(self._waiters_lock, 1, -1.0)
        self._waiters.append(waiter)
        _thread._lock_release(self._waiters_lock)
        self._lock.release()
        gotit = False
        try:
            if timeout is None:
                _thread._lock_acquire(waiter, 1, -1.0)
                gotit = True
            else:
                if timeout > 0:
                    gotit = _thread._lock_acquire(waiter, 1, float(timeout))
                else:
                    gotit = _thread._lock_acquire(waiter, 0, -1.0)
            return gotit
        finally:
            self._lock.acquire()
            if not gotit:
                _thread._lock_acquire(self._waiters_lock, 1, -1.0)
                if waiter in self._waiters:
                    self._waiters.remove(waiter)
                _thread._lock_release(self._waiters_lock)

    def wait_for(self, predicate, timeout=None):
        endtime = None
        waittime = timeout
        result = predicate()
        while not result:
            if waittime is not None:
                if endtime is None:
                    endtime = time.monotonic() + waittime
                else:
                    waittime = endtime - time.monotonic()
                    if waittime <= 0:
                        break
            self.wait(waittime)
            result = predicate()
        return result

    def notify(self, n=1):
        _thread._lock_acquire(self._waiters_lock, 1, -1.0)
        count = 0
        while count < n and len(self._waiters) > 0:
            waiter = self._waiters.pop(0)
            if _thread._lock_locked(waiter):
                _thread._lock_release(waiter)
            count += 1
        _thread._lock_release(self._waiters_lock)

    def notify_all(self):
        _thread._lock_acquire(self._waiters_lock, 1, -1.0)
        while len(self._waiters) > 0:
            waiter = self._waiters.pop(0)
            if _thread._lock_locked(waiter):
                _thread._lock_release(waiter)
        _thread._lock_release(self._waiters_lock)

class Event:
    def __init__(self):
        self._cond = Condition(Lock())
        self._flag = False

    def is_set(self):
        return self._flag

    def set(self):
        self._cond.acquire()
        try:
            self._flag = True
            self._cond.notify_all()
        finally:
            self._cond.release()

    def clear(self):
        self._cond.acquire()
        try:
            self._flag = False
        finally:
            self._cond.release()

    def wait(self, timeout=None):
        self._cond.acquire()
        try:
            signaled = self._flag
            if not signaled:
                signaled = self._cond.wait(timeout)
            return self._flag
        finally:
            self._cond.release()

class Semaphore:
    def __init__(self, value=1):
        if value < 0:
            raise ValueError("semaphore initial value must be >= 0")
        self._cond = Condition(Lock())
        self._value = value

    def acquire(self, blocking=True, timeout=None):
        if not blocking and timeout is not None:
            raise ValueError("can't specify a timeout for a non-blocking call")
        rc = False
        endtime = None
        self._cond.acquire()
        try:
            while self._value == 0:
                if not blocking:
                    break
                if timeout is not None:
                    if endtime is None:
                        endtime = time.monotonic() + timeout
                    else:
                        timeout = endtime - time.monotonic()
                        if timeout <= 0:
                            break
                self._cond.wait(timeout)
            else:
                self._value -= 1
                rc = True
        finally:
            self._cond.release()
        return rc

    def release(self, n=1):
        if n < 1:
            raise ValueError("n must be one or more")
        self._cond.acquire()
        try:
            self._value += n
            self._cond.notify(n)
        finally:
            self._cond.release()

    def __enter__(self):
        self.acquire()
        return True

    def __exit__(self, exc_type, exc_val, exc_tb):
        self.release()
        return False

class BoundedSemaphore:
    def __init__(self, value=1):
        if value < 0:
            raise ValueError("semaphore initial value must be >= 0")
        self._cond = Condition(Lock())
        self._value = value
        self._initial_value = value

    def acquire(self, blocking=True, timeout=None):
        if not blocking and timeout is not None:
            raise ValueError("can't specify a timeout for a non-blocking call")
        rc = False
        endtime = None
        self._cond.acquire()
        try:
            while self._value == 0:
                if not blocking:
                    break
                if timeout is not None:
                    if endtime is None:
                        endtime = time.monotonic() + timeout
                    else:
                        timeout = endtime - time.monotonic()
                        if timeout <= 0:
                            break
                self._cond.wait(timeout)
            else:
                self._value -= 1
                rc = True
        finally:
            self._cond.release()
        return rc

    def release(self, n=1):
        if n < 1:
            raise ValueError("n must be one or more")
        self._cond.acquire()
        try:
            if self._value + n > self._initial_value:
                raise ValueError("Semaphore released too many times")
            self._value += n
            self._cond.notify(n)
        finally:
            self._cond.release()

    def __enter__(self):
        self.acquire()
        return True

    def __exit__(self, exc_type, exc_val, exc_tb):
        self.release()
        return False

class Barrier:
    def __init__(self, parties, timeout=None):
        self._cond = Condition(Lock())
        self._parties = parties
        self._timeout = timeout
        self._state = 0
        self._count = 0

    def parties(self):
        return self._parties

    def wait(self, timeout=None):
        if timeout is None:
            timeout = self._timeout
        self._cond.acquire()
        try:
            if self._state == -1:
                raise BrokenBarrierError("Barrier broken")
            index = self._count
            self._count += 1
            if index + 1 == self._parties:
                self._state = 1
                self._count = 0
                self._cond.notify_all()
                return index
            gen = self._state
            endtime = None
            if timeout is not None:
                endtime = time.monotonic() + timeout
            while self._state == gen:
                rem = None
                if endtime is not None:
                    rem = endtime - time.monotonic()
                    if rem <= 0:
                        self._state = -1
                        self._cond.notify_all()
                        raise BrokenBarrierError("Barrier timed out")
                self._cond.wait(rem)
            if self._state == -1:
                raise BrokenBarrierError("Barrier broken")
            return index
        finally:
            self._cond.release()

    def reset(self):
        self._cond.acquire()
        try:
            self._state = 0
            self._count = 0
            self._cond.notify_all()
        finally:
            self._cond.release()

    def abort(self):
        self._cond.acquire()
        try:
            self._state = -1
            self._cond.notify_all()
        finally:
            self._cond.release()

    def broken(self):
        return self._state == -1

_counter_lock = _thread._lock_new()
_counter = [0]
_active_threads = {}
_active_lock = _thread._lock_new()

def _next_name():
    _thread._lock_acquire(_counter_lock, 1, -1.0)
    _counter[0] += 1
    n = _counter[0]
    _thread._lock_release(_counter_lock)
    return "Thread-" + str(n)

def _register_thread(ident, thr):
    _thread._lock_acquire(_active_lock, 1, -1.0)
    _active_threads[ident] = thr
    _thread._lock_release(_active_lock)

def _unregister_thread(ident):
    _thread._lock_acquire(_active_lock, 1, -1.0)
    if ident in _active_threads:
        _active_threads.pop(ident)
    _thread._lock_release(_active_lock)

class Thread:
    def __init__(self, group=None, target=None, name=None, args=(), daemon=False):
        if group is not None:
            raise ValueError("group argument must be None for now")
        self._target = target
        self._args = tuple(args)
        if name is None:
            self.name = _next_name()
        else:
            self.name = name
        self.daemon = daemon
        self._ident = None
        self._started = False
        self._done = Event()
        self._is_alive = False

    def _bootstrap(self):
        self._ident = _thread.get_ident()
        _register_thread(self._ident, self)
        try:
            self.run()
        finally:
            self._is_alive = False
            _unregister_thread(self._ident)
            self._done.set()

    def start(self):
        if self._started:
            raise RuntimeError("threads can only be started once")
        self._started = True
        self._is_alive = True
        _thread.start_new_thread(self._bootstrap, ())

    def run(self):
        if self._target is not None:
            _invoke_with_args(self._target, self._args)

    def join(self, timeout=None):
        if not self._started:
            raise RuntimeError("cannot join thread before it is started")
        self._done.wait(timeout)

    def is_alive(self):
        return self._is_alive

    def ident(self):
        return self._ident

class _MainThread:
    def __init__(self):
        self.name = "MainThread"
        self.daemon = False
        self._ident = _thread.get_ident()

    def is_alive(self):
        return True

    def ident(self):
        return self._ident

_main_thread = _MainThread()

def main_thread():
    return _main_thread

def current_thread():
    tid = _thread.get_ident()
    _thread._lock_acquire(_active_lock, 1, -1.0)
    t = _active_threads.get(tid, None)
    _thread._lock_release(_active_lock)
    if t is None:
        return _main_thread
    return t

def active_count():
    _thread._lock_acquire(_active_lock, 1, -1.0)
    n = len(_active_threads) + 1
    _thread._lock_release(_active_lock)
    return n

class Timer:
    def __init__(self, interval, function, args=()):
        self._interval = interval
        self._function = function
        self._args = tuple(args)
        self.name = _next_name()
        self.daemon = False
        self._ident = None
        self._started = False
        self._done = Event()
        self._is_alive = False
        self.finished = Event()

    def cancel(self):
        self.finished.set()

    def _bootstrap(self):
        self._ident = _thread.get_ident()
        _register_thread(self._ident, self)
        try:
            self.run()
        finally:
            self._is_alive = False
            _unregister_thread(self._ident)
            self._done.set()

    def start(self):
        if self._started:
            raise RuntimeError("threads can only be started once")
        self._started = True
        self._is_alive = True
        _thread.start_new_thread(self._bootstrap, ())

    def run(self):
        self.finished.wait(self._interval)
        if not self.finished.is_set():
            _invoke_with_args(self._function, self._args)
        self.finished.set()

    def join(self, timeout=None):
        if not self._started:
            raise RuntimeError("cannot join thread before it is started")
        self._done.wait(timeout)

    def is_alive(self):
        return self._is_alive
"##;

const QUEUE_SRC: &str = r##"
import threading
import time

class Empty(Exception):
    pass

class Full(Exception):
    pass

def _heap_push(heap, item):
    heap.append(item)
    pos = len(heap) - 1
    while pos > 0:
        parent = (pos - 1) // 2
        if heap[pos] < heap[parent]:
            tmp = heap[pos]
            heap[pos] = heap[parent]
            heap[parent] = tmp
            pos = parent
        else:
            break

def _heap_pop(heap):
    last = heap.pop()
    if len(heap) == 0:
        return last
    top = heap[0]
    heap[0] = last
    n = len(heap)
    pos = 0
    while True:
        left = 2 * pos + 1
        if left >= n:
            break
        child = left
        right = left + 1
        if right < n and heap[right] < heap[left]:
            child = right
        if heap[child] < heap[pos]:
            tmp = heap[pos]
            heap[pos] = heap[child]
            heap[child] = tmp
            pos = child
        else:
            break
    return top

class Queue:
    def __init__(self, maxsize=0):
        self.maxsize = maxsize
        self._items = []
        self._mutex = threading.Lock()
        self._not_empty = threading.Condition(self._mutex)
        self._not_full = threading.Condition(self._mutex)
        self._all_tasks_done = threading.Condition(self._mutex)
        self._unfinished_tasks = 0

    def qsize(self):
        self._mutex.acquire()
        try:
            return len(self._items)
        finally:
            self._mutex.release()

    def empty(self):
        self._mutex.acquire()
        try:
            return len(self._items) == 0
        finally:
            self._mutex.release()

    def full(self):
        self._mutex.acquire()
        try:
            return self.maxsize > 0 and len(self._items) >= self.maxsize
        finally:
            self._mutex.release()

    def put(self, item, block=True, timeout=None):
        self._not_full.acquire()
        try:
            if self.maxsize > 0:
                if not block:
                    if len(self._items) >= self.maxsize:
                        raise Full("queue full")
                elif timeout is None:
                    while len(self._items) >= self.maxsize:
                        self._not_full.wait()
                elif timeout < 0:
                    raise ValueError("'timeout' must be a non-negative number")
                else:
                    endtime = time.monotonic() + timeout
                    while len(self._items) >= self.maxsize:
                        remaining = endtime - time.monotonic()
                        if remaining <= 0.0:
                            raise Full("queue full")
                        self._not_full.wait(remaining)
            self._items.append(item)
            self._unfinished_tasks += 1
            self._not_empty.notify()
        finally:
            self._not_full.release()

    def put_nowait(self, item):
        return self.put(item, False, None)

    def get(self, block=True, timeout=None):
        self._not_empty.acquire()
        try:
            if not block:
                if len(self._items) == 0:
                    raise Empty("queue empty")
            elif timeout is None:
                while len(self._items) == 0:
                    self._not_empty.wait()
            elif timeout < 0:
                raise ValueError("'timeout' must be a non-negative number")
            else:
                endtime = time.monotonic() + timeout
                while len(self._items) == 0:
                    remaining = endtime - time.monotonic()
                    if remaining <= 0.0:
                        raise Empty("queue empty")
                    self._not_empty.wait(remaining)
            item = self._items.pop(0)
            self._not_full.notify()
            return item
        finally:
            self._not_empty.release()

    def get_nowait(self):
        return self.get(False, None)

    def task_done(self):
        self._all_tasks_done.acquire()
        try:
            unfinished = self._unfinished_tasks - 1
            if unfinished <= 0:
                if unfinished < 0:
                    raise ValueError("task_done() called too many times")
                self._all_tasks_done.notify_all()
            self._unfinished_tasks = unfinished
        finally:
            self._all_tasks_done.release()

    def join(self):
        self._all_tasks_done.acquire()
        try:
            while self._unfinished_tasks > 0:
                self._all_tasks_done.wait()
        finally:
            self._all_tasks_done.release()

class LifoQueue:
    def __init__(self, maxsize=0):
        self.maxsize = maxsize
        self._items = []
        self._mutex = threading.Lock()
        self._not_empty = threading.Condition(self._mutex)
        self._not_full = threading.Condition(self._mutex)
        self._all_tasks_done = threading.Condition(self._mutex)
        self._unfinished_tasks = 0

    def qsize(self):
        self._mutex.acquire()
        try:
            return len(self._items)
        finally:
            self._mutex.release()

    def empty(self):
        self._mutex.acquire()
        try:
            return len(self._items) == 0
        finally:
            self._mutex.release()

    def full(self):
        self._mutex.acquire()
        try:
            return self.maxsize > 0 and len(self._items) >= self.maxsize
        finally:
            self._mutex.release()

    def put(self, item, block=True, timeout=None):
        self._not_full.acquire()
        try:
            if self.maxsize > 0:
                if not block:
                    if len(self._items) >= self.maxsize:
                        raise Full("queue full")
                elif timeout is None:
                    while len(self._items) >= self.maxsize:
                        self._not_full.wait()
                elif timeout < 0:
                    raise ValueError("'timeout' must be a non-negative number")
                else:
                    endtime = time.monotonic() + timeout
                    while len(self._items) >= self.maxsize:
                        remaining = endtime - time.monotonic()
                        if remaining <= 0.0:
                            raise Full("queue full")
                        self._not_full.wait(remaining)
            self._items.append(item)
            self._unfinished_tasks += 1
            self._not_empty.notify()
        finally:
            self._not_full.release()

    def put_nowait(self, item):
        return self.put(item, False, None)

    def get(self, block=True, timeout=None):
        self._not_empty.acquire()
        try:
            if not block:
                if len(self._items) == 0:
                    raise Empty("queue empty")
            elif timeout is None:
                while len(self._items) == 0:
                    self._not_empty.wait()
            elif timeout < 0:
                raise ValueError("'timeout' must be a non-negative number")
            else:
                endtime = time.monotonic() + timeout
                while len(self._items) == 0:
                    remaining = endtime - time.monotonic()
                    if remaining <= 0.0:
                        raise Empty("queue empty")
                    self._not_empty.wait(remaining)
            item = self._items.pop()
            self._not_full.notify()
            return item
        finally:
            self._not_empty.release()

    def get_nowait(self):
        return self.get(False, None)

    def task_done(self):
        self._all_tasks_done.acquire()
        try:
            unfinished = self._unfinished_tasks - 1
            if unfinished <= 0:
                if unfinished < 0:
                    raise ValueError("task_done() called too many times")
                self._all_tasks_done.notify_all()
            self._unfinished_tasks = unfinished
        finally:
            self._all_tasks_done.release()

    def join(self):
        self._all_tasks_done.acquire()
        try:
            while self._unfinished_tasks > 0:
                self._all_tasks_done.wait()
        finally:
            self._all_tasks_done.release()

class PriorityQueue:
    def __init__(self, maxsize=0):
        self.maxsize = maxsize
        self._items = []
        self._mutex = threading.Lock()
        self._not_empty = threading.Condition(self._mutex)
        self._not_full = threading.Condition(self._mutex)
        self._all_tasks_done = threading.Condition(self._mutex)
        self._unfinished_tasks = 0

    def qsize(self):
        self._mutex.acquire()
        try:
            return len(self._items)
        finally:
            self._mutex.release()

    def empty(self):
        self._mutex.acquire()
        try:
            return len(self._items) == 0
        finally:
            self._mutex.release()

    def full(self):
        self._mutex.acquire()
        try:
            return self.maxsize > 0 and len(self._items) >= self.maxsize
        finally:
            self._mutex.release()

    def put(self, item, block=True, timeout=None):
        self._not_full.acquire()
        try:
            if self.maxsize > 0:
                if not block:
                    if len(self._items) >= self.maxsize:
                        raise Full("queue full")
                elif timeout is None:
                    while len(self._items) >= self.maxsize:
                        self._not_full.wait()
                elif timeout < 0:
                    raise ValueError("'timeout' must be a non-negative number")
                else:
                    endtime = time.monotonic() + timeout
                    while len(self._items) >= self.maxsize:
                        remaining = endtime - time.monotonic()
                        if remaining <= 0.0:
                            raise Full("queue full")
                        self._not_full.wait(remaining)
            _heap_push(self._items, item)
            self._unfinished_tasks += 1
            self._not_empty.notify()
        finally:
            self._not_full.release()

    def put_nowait(self, item):
        return self.put(item, False, None)

    def get(self, block=True, timeout=None):
        self._not_empty.acquire()
        try:
            if not block:
                if len(self._items) == 0:
                    raise Empty("queue empty")
            elif timeout is None:
                while len(self._items) == 0:
                    self._not_empty.wait()
            elif timeout < 0:
                raise ValueError("'timeout' must be a non-negative number")
            else:
                endtime = time.monotonic() + timeout
                while len(self._items) == 0:
                    remaining = endtime - time.monotonic()
                    if remaining <= 0.0:
                        raise Empty("queue empty")
                    self._not_empty.wait(remaining)
            item = _heap_pop(self._items)
            self._not_full.notify()
            return item
        finally:
            self._not_empty.release()

    def get_nowait(self):
        return self.get(False, None)

    def task_done(self):
        self._all_tasks_done.acquire()
        try:
            unfinished = self._unfinished_tasks - 1
            if unfinished <= 0:
                if unfinished < 0:
                    raise ValueError("task_done() called too many times")
                self._all_tasks_done.notify_all()
            self._unfinished_tasks = unfinished
        finally:
            self._all_tasks_done.release()

    def join(self):
        self._all_tasks_done.acquire()
        try:
            while self._unfinished_tasks > 0:
                self._all_tasks_done.wait()
        finally:
            self._all_tasks_done.release()
"##;

const CONCURRENT_SRC: &str = r##"
# Minimal concurrent package root (no circular imports).
"##;

const CONCURRENT_FUTURES_SRC: &str = r##"
import queue
import threading
import time

_PENDING = 0
_RUNNING = 1
_CANCELLED = 2
_FINISHED = 3

class CancelledError(Exception):
    pass

class TimeoutError(Exception):
    pass

class BrokenExecutor(RuntimeError):
    pass

class Future:
    def __init__(self):
        self._cond = threading.Condition(threading.Lock())
        self._state = _PENDING
        self._result = None
        self._exception = None
        self._has_exception = False
        self._callbacks = []

    def _invoke_callbacks(self):
        cbs = list(self._callbacks)
        self._callbacks = []
        for cb in cbs:
            cb(self)

    def cancel(self):
        self._cond.acquire()
        try:
            if self._state == _RUNNING or self._state == _FINISHED:
                return False
            if self._state == _CANCELLED:
                return True
            self._state = _CANCELLED
            self._cond.notify_all()
        finally:
            self._cond.release()
        self._invoke_callbacks()
        return True

    def cancelled(self):
        self._cond.acquire()
        try:
            return self._state == _CANCELLED
        finally:
            self._cond.release()

    def running(self):
        self._cond.acquire()
        try:
            return self._state == _RUNNING
        finally:
            self._cond.release()

    def done(self):
        self._cond.acquire()
        try:
            return self._state == _CANCELLED or self._state == _FINISHED
        finally:
            self._cond.release()

    def _set_running_or_notify_cancel(self):
        self._cond.acquire()
        try:
            if self._state == _CANCELLED:
                return False
            self._state = _RUNNING
            return True
        finally:
            self._cond.release()

    def set_result(self, result):
        self._cond.acquire()
        try:
            if self._state == _CANCELLED or self._state == _FINISHED:
                raise RuntimeError("invalid future state")
            self._result = result
            self._state = _FINISHED
            self._cond.notify_all()
        finally:
            self._cond.release()
        self._invoke_callbacks()

    def set_exception(self, exception):
        self._cond.acquire()
        try:
            if self._state == _CANCELLED or self._state == _FINISHED:
                raise RuntimeError("invalid future state")
            self._exception = exception
            self._has_exception = True
            self._state = _FINISHED
            self._cond.notify_all()
        finally:
            self._cond.release()
        self._invoke_callbacks()

    def result(self, timeout=None):
        self._cond.acquire()
        try:
            if self._state == _CANCELLED:
                raise CancelledError("future cancelled")
            if self._state == _FINISHED:
                if self._has_exception:
                    raise self._exception
                return self._result
            self._cond.wait(timeout)
            if self._state == _CANCELLED:
                raise CancelledError("future cancelled")
            if self._state == _FINISHED:
                if self._has_exception:
                    raise self._exception
                return self._result
            raise TimeoutError("future timed out")
        finally:
            self._cond.release()

    def exception(self, timeout=None):
        self._cond.acquire()
        try:
            if self._state == _CANCELLED:
                raise CancelledError("future cancelled")
            if self._state == _FINISHED:
                if self._has_exception:
                    return self._exception
                return None
            self._cond.wait(timeout)
            if self._state == _CANCELLED:
                raise CancelledError("future cancelled")
            if self._state == _FINISHED:
                if self._has_exception:
                    return self._exception
                return None
            raise TimeoutError("future timed out")
        finally:
            self._cond.release()

    def add_done_callback(self, fn):
        call_now = False
        self._cond.acquire()
        try:
            if self._state == _CANCELLED or self._state == _FINISHED:
                call_now = True
            else:
                self._callbacks.append(fn)
        finally:
            self._cond.release()
        if call_now:
            fn(self)

class _WorkItem:
    def __init__(self, future, fn, args):
        self.future = future
        self.fn = fn
        self._args = args

    def run(self):
        if not self.future._set_running_or_notify_cancel():
            return
        try:
            res = threading._invoke_with_args(self.fn, self._args)
            self.future.set_result(res)
        except Exception as exc:
            self.future.set_exception(exc)

class ThreadPoolExecutor:
    def __init__(self, max_workers=4):
        if max_workers is None or max_workers <= 0:
            max_workers = 4
        self._max_workers = max_workers
        self._work_queue = queue.Queue()
        self._threads = []
        self._shutdown = False
        self._shutdown_lock = threading.Lock()

    def _worker(self):
        while True:
            item = self._work_queue.get()
            if item is None:
                return
            item.run()

    def _adjust_thread_count(self):
        if len(self._threads) < self._max_workers:
            q = self._work_queue
            def _run_worker():
                while True:
                    item = q.get()
                    if item is None:
                        return
                    item.run()
            t = threading.Thread(None, _run_worker, None, (), True)
            t.start()
            self._threads.append(t)

    def submit(self, fn, *args):
        self._shutdown_lock.acquire()
        try:
            if self._shutdown:
                raise RuntimeError("cannot schedule new futures after shutdown")
            f = Future()
            item = _WorkItem(f, fn, args)
            self._work_queue.put(item)
            self._adjust_thread_count()
            return f
        finally:
            self._shutdown_lock.release()

    def map(self, fn, iterable):
        fs = []
        for item in iterable:
            fs.append(self.submit(fn, item))
        out = []
        for f in fs:
            out.append(f.result())
        return out

    def shutdown(self, wait=True):
        self._shutdown_lock.acquire()
        try:
            if not self._shutdown:
                self._shutdown = True
                for _ in self._threads:
                    self._work_queue.put(None)
        finally:
            self._shutdown_lock.release()
        if wait:
            for t in self._threads:
                t.join()

    def __enter__(self):
        return self

    def __exit__(self, exc_type, exc_val, exc_tb):
        self.shutdown(True)
        return False

def as_completed(fs, timeout=None):
    pending = list(fs)
    completed = []
    if len(pending) == 0:
        return completed
    lock = threading.Lock()
    cond = threading.Condition(lock)
    finished = []

    def _on_done(fut):
        cond.acquire()
        try:
            finished.append(fut)
            cond.notify()
        finally:
            cond.release()

    for f in pending:
        f.add_done_callback(_on_done)

    total = len(pending)
    endtime = None
    if timeout is not None:
        endtime = time.monotonic() + timeout

    cond.acquire()
    try:
        while len(completed) < total:
            while len(finished) == 0:
                if endtime is not None:
                    rem = endtime - time.monotonic()
                    if rem <= 0.0:
                        raise TimeoutError("futures unfinished")
                    cond.wait(rem)
                else:
                    cond.wait()
            while len(finished) > 0:
                completed.append(finished.pop(0))
    finally:
        cond.release()
    return completed

def wait(fs, timeout=None):
    items = list(fs)
    endtime = None
    if timeout is not None:
        endtime = time.monotonic() + timeout
    done = []
    not_done = []
    for f in items:
        if f.done():
            done.append(f)
        elif endtime is None:
            try:
                f.result()
            except Exception:
                pass
            done.append(f)
        else:
            rem = endtime - time.monotonic()
            if rem <= 0.0:
                not_done.append(f)
            else:
                try:
                    f.result(rem)
                    done.append(f)
                except TimeoutError:
                    not_done.append(f)
                except Exception:
                    done.append(f)
    return (set(done), set(not_done))
"##;

pub(crate) const CONTEXTVARS_SRC: &str = r##"import threading

_MISSING = "<Token.MISSING>"
_next_var_id = 0

class _ContextState(threading.local):
    def __init__(self):
        self.current = None

_state = _ContextState()

def _ensure_current():
    ctx = _state.current
    if ctx is None:
        ctx = Context()
        _state.current = ctx
    return ctx

def _get_current_context():
    return _ensure_current()

def _set_current_context(ctx):
    prev = _state.current
    _state.current = ctx
    return prev

class Token:
    MISSING = "<Token.MISSING>"

    def __init__(self, var, old_value):
        self._var = var
        self._old_value = old_value
        self._used = False

    @property
    def var(self):
        return self._var

    @property
    def old_value(self):
        return self._old_value

class ContextVar:
    def __init__(self, name, default="<Token.MISSING>"):
        global _next_var_id
        _next_var_id += 1
        self._id = _next_var_id
        self._name = name
        self._default = default

    @property
    def name(self):
        return self._name

    def get(self, default="<Token.MISSING>"):
        ctx = _ensure_current()
        if self._id in ctx._data:
            return ctx._data[self._id]
        if default is not _MISSING:
            return default
        if self._default is not _MISSING:
            return self._default
        raise LookupError(self._name)

    def set(self, value):
        ctx = _ensure_current()
        if self._id in ctx._data:
            old = ctx._data[self._id]
        else:
            old = _MISSING
        ctx._data[self._id] = value
        ctx._vars[self._id] = self
        return Token(self, old)

    def reset(self, token):
        if token._used:
            raise RuntimeError("Token has already been used once")
        if token._var is not self:
            raise ValueError("Token was created by a different ContextVar")
        ctx = _ensure_current()
        if token._old_value is _MISSING:
            if self._id in ctx._data:
                del ctx._data[self._id]
                del ctx._vars[self._id]
        else:
            ctx._data[self._id] = token._old_value
            ctx._vars[self._id] = self
        token._used = True

class Context:
    def __init__(self, data=None, vars_map=None):
        if data is None:
            self._data = {}
        else:
            self._data = dict(data)
        if vars_map is None:
            self._vars = {}
        else:
            self._vars = dict(vars_map)

    def get(self, var, default=None):
        if var._id in self._data:
            return self._data[var._id]
        return default

    def __getitem__(self, var):
        if var._id in self._data:
            return self._data[var._id]
        raise KeyError(var._name)

    def __contains__(self, var):
        return var._id in self._data

    def __len__(self):
        return len(self._data)

    def __iter__(self):
        return iter(self._vars.values())

    def keys(self):
        return list(self._vars.values())

    def values(self):
        out = []
        for k in self._data:
            out.append(self._data[k])
        return out

    def items(self):
        out = []
        for k in self._data:
            out.append((self._vars[k], self._data[k]))
        return out

    def copy(self):
        return Context(self._data, self._vars)

    def run(self, func, *args):
        prev = _state.current
        _state.current = self
        try:
            return func(*args)
        finally:
            _state.current = prev

def copy_context():
    ctx = _ensure_current()
    return ctx.copy()
"##;

pub(crate) const ASYNCIO_SRC: &str = r##"import select
import threading
import time
import contextvars

_PENDING = "PENDING"
_CANCELLED = "CANCELLED"
_FINISHED = "FINISHED"

class CancelledError(BaseException):
    pass

class InvalidStateError(Exception):
    pass

class _LoopState(threading.local):
    def __init__(self):
        self.loop = None
        self.running = None

_loop_state = _LoopState()
_task_seq = 0
_timer_seq = 0

class Handle:
    def __init__(self, callback, args, loop):
        self._callback = callback
        self._args = args
        self._loop = loop
        self._cancelled = False

    def cancel(self):
        if not self._cancelled:
            self._cancelled = True
            self._callback = None
            self._args = None

    def cancelled(self):
        return self._cancelled

    def _run(self):
        if self._cancelled:
            return
        cb = self._callback
        args = self._args
        self._callback = None
        self._args = None
        if cb is not None:
            cb(*args)

class TimerHandle(Handle):
    def __init__(self, when, callback, args, loop):
        Handle.__init__(self, callback, args, loop)
        self._when = when

    def when(self):
        return self._when

class _YieldOnce:
    def __await__(self):
        yield None
        return None

def _set_future_result_cb(fut, value):
    if not fut.done():
        fut.set_result(value)

def _task_step_cb(task):
    task._step()

def _run_coro_step_cb(coro):
    return coro.send(None)

def _throw_coro_step_cb(coro, exc):
    return coro.throw(exc)

def _make_wakeup_cb(task):
    def _cb(future):
        task._wakeup(future)
    return _cb

def _make_stop_cb(loop):
    def _cb(fut):
        loop.stop()
    return _cb

class Future:
    def __init__(self, loop=None):
        if loop is None:
            loop = get_event_loop()
        self._loop = loop
        self._state = _PENDING
        self._result = None
        self._exception = None
        self._callbacks = []
        self._asyncio_future_blocking = False
        self._cancel_message = None

    def get_loop(self):
        return self._loop

    def done(self):
        return self._state != _PENDING

    def cancelled(self):
        return self._state == _CANCELLED

    def _schedule_callbacks(self):
        cbs = self._callbacks
        if len(cbs) == 0:
            return
        self._callbacks = []
        for cb in cbs:
            self._loop.call_soon(cb, self)

    def set_result(self, result):
        if self._state != _PENDING:
            raise InvalidStateError("invalid state")
        self._result = result
        self._state = _FINISHED
        self._schedule_callbacks()

    def set_exception(self, exc):
        if self._state != _PENDING:
            raise InvalidStateError("invalid state")
        self._exception = exc
        self._state = _FINISHED
        self._schedule_callbacks()

    def cancel(self, msg=None):
        if self._state != _PENDING:
            return False
        self._state = _CANCELLED
        self._cancel_message = msg
        self._schedule_callbacks()
        return True

    def add_done_callback(self, fn):
        if self._state != _PENDING:
            self._loop.call_soon(fn, self)
        else:
            self._callbacks.append(fn)

    def remove_done_callback(self, fn):
        kept = []
        removed = 0
        for cb in self._callbacks:
            if cb is fn:
                removed += 1
            else:
                kept.append(cb)
        self._callbacks = kept
        return removed

    def result(self):
        if self._state == _CANCELLED:
            if self._cancel_message is not None:
                raise CancelledError(self._cancel_message)
            raise CancelledError("cancelled")
        if self._state != _FINISHED:
            raise InvalidStateError("Result is not ready.")
        if self._exception is not None:
            raise self._exception
        return self._result

    def exception(self):
        if self._state == _CANCELLED:
            if self._cancel_message is not None:
                raise CancelledError(self._cancel_message)
            raise CancelledError("cancelled")
        if self._state != _FINISHED:
            raise InvalidStateError("Exception is not set.")
        return self._exception

    def __await__(self):
        if not self.done():
            self._asyncio_future_blocking = True
            yield self
        if not self.done():
            raise RuntimeError("await wasn't used with future")
        return self.result()

class Task(Future):
    def __init__(self, coro, loop=None, name=None, context=None):
        global _task_seq
        Future.__init__(self, loop)
        _task_seq += 1
        self._coro = coro
        if name is None:
            self._name = "Task-" + str(_task_seq)
        else:
            self._name = name
        if context is None:
            self._context = contextvars.copy_context()
        else:
            self._context = context
        self._fut_waiter = None
        self._cancel_requested = False
        self._pending_exc = None
        self._started = False
        self._loop.call_soon(_task_step_cb, self)

    def get_coro(self):
        return self._coro

    def get_name(self):
        return self._name

    def set_name(self, name):
        self._name = str(name)

    def _finish_cancelled(self):
        if self._state == _PENDING:
            self._state = _CANCELLED
            self._schedule_callbacks()

    def cancel(self, msg=None):
        if self._state != _PENDING:
            return False
        self._cancel_requested = True
        if msg is not None:
            self._cancel_message = msg
        waiter = self._fut_waiter
        if waiter is not None:
            waiter.cancel(msg)
        else:
            self._loop.call_soon(_task_step_cb, self)
        return True

    def _wakeup(self, future):
        if self._fut_waiter is future:
            self._fut_waiter = None
        if self._state != _PENDING:
            return
        if self._cancel_requested or future.cancelled():
            if self._cancel_message is not None:
                self._pending_exc = CancelledError(self._cancel_message)
            else:
                self._pending_exc = CancelledError("cancelled")
            self._cancel_requested = False
        else:
            exc = future.exception()
            if exc is not None:
                self._pending_exc = exc
        self._step()

    def _step(self):
        if self._state != _PENDING:
            return
        if self._cancel_requested and not self._started:
            self._fut_waiter = None
            self._finish_cancelled()
            return
        if self._fut_waiter is not None:
            if not self._fut_waiter.done():
                return
            self._fut_waiter = None
        pending_exc = self._pending_exc
        self._pending_exc = None
        if pending_exc is None and self._cancel_requested:
            self._cancel_requested = False
            if self._cancel_message is not None:
                pending_exc = CancelledError(self._cancel_message)
            else:
                pending_exc = CancelledError("cancelled")
        try:
            if pending_exc is not None:
                result = self._context.run(_throw_coro_step_cb, self._coro, pending_exc)
            else:
                self._started = True
                result = self._context.run(_run_coro_step_cb, self._coro)
        except StopIteration as e:
            if self._cancel_requested:
                self._finish_cancelled()
            else:
                self.set_result(e.value)
            return
        except CancelledError:
            self._finish_cancelled()
            return
        except BaseException as exc:
            self.set_exception(exc)
            return

        if result is None:
            self._loop.call_soon(_task_step_cb, self)
        elif isinstance(result, Future):
            if result is self:
                self.set_exception(RuntimeError("Task cannot await on itself"))
                return
            result._asyncio_future_blocking = False
            self._fut_waiter = result
            result.add_done_callback(_make_wakeup_cb(self))
        else:
            self.set_exception(RuntimeError("Task got bad yield value"))

class _SelectorEventLoop:
    def __init__(self):
        self._ready = []
        self._scheduled = []
        self._readers = {}
        self._writers = {}
        self._running = False
        self._stopping = False
        self._closed = False

    def time(self):
        return time.monotonic()

    def is_running(self):
        return self._running

    def is_closed(self):
        return self._closed

    def stop(self):
        self._stopping = True

    def close(self):
        if self._running:
            raise RuntimeError("Cannot close a running event loop")
        self._closed = True
        self._ready = []
        self._scheduled = []
        self._readers = {}
        self._writers = {}

    def call_soon(self, callback, *args):
        handle = Handle(callback, args, self)
        self._ready.append(handle)
        return handle

    def call_at(self, when, callback, *args):
        global _timer_seq
        _timer_seq += 1
        handle = TimerHandle(when, callback, args, self)
        self._scheduled.append((when, _timer_seq, handle))
        return handle

    def call_later(self, delay, callback, *args):
        return self.call_at(self.time() + delay, callback, *args)

    def add_reader(self, fd, callback, *args):
        self._readers[fd] = (callback, args)

    def remove_reader(self, fd):
        if fd in self._readers:
            del self._readers[fd]
            return True
        return False

    def add_writer(self, fd, callback, *args):
        self._writers[fd] = (callback, args)

    def remove_writer(self, fd):
        if fd in self._writers:
            del self._writers[fd]
            return True
        return False

    def create_future(self):
        return Future(self)

    def create_task(self, coro, name=None):
        return Task(coro, self, name=name)

    def _next_deadline(self):
        best = None
        kept = []
        for entry in self._scheduled:
            when = entry[0]
            handle = entry[2]
            if handle._cancelled:
                continue
            kept.append(entry)
            if best is None or when < best:
                best = when
        self._scheduled = kept
        return best

    def _poll_io(self, timeout):
        rlist = list(self._readers.keys())
        wlist = list(self._writers.keys())
        if len(rlist) == 0 and len(wlist) == 0:
            if timeout is not None and timeout > 0.0:
                time.sleep(timeout)
            return
        if timeout is not None and timeout < 0.0:
            timeout = 0.0
        ready_r, ready_w, _ = select.select(rlist, wlist, [], timeout)
        for fd in ready_r:
            if fd in self._readers:
                cb, args = self._readers[fd]
                self.call_soon(cb, *args)
        for fd in ready_w:
            if fd in self._writers:
                cb, args = self._writers[fd]
                self.call_soon(cb, *args)

    def _run_once(self):
        timeout = None
        if len(self._ready) > 0 or self._stopping:
            timeout = 0.0
        else:
            deadline = self._next_deadline()
            if deadline is not None:
                rem = deadline - self.time()
                if rem < 0.0:
                    rem = 0.0
                timeout = rem
        if timeout is not None or len(self._readers) > 0 or len(self._writers) > 0:
            self._poll_io(timeout)

        now = self.time()
        still_scheduled = []
        due = []
        for entry in self._scheduled:
            when = entry[0]
            handle = entry[2]
            if handle._cancelled:
                continue
            if when <= now:
                due.append(entry)
            else:
                still_scheduled.append(entry)
        self._scheduled = still_scheduled
        while len(due) > 0:
            best_i = 0
            best_when = due[0][0]
            best_seq = due[0][1]
            i = 1
            while i < len(due):
                w = due[i][0]
                s = due[i][1]
                if w < best_when or (w == best_when and s < best_seq):
                    best_i = i
                    best_when = w
                    best_seq = s
                i += 1
            chosen = due.pop(best_i)
            self._ready.append(chosen[2])

        ntodo = len(self._ready)
        i = 0
        while i < ntodo:
            handle = self._ready.pop(0)
            handle._run()
            i += 1

    def run_forever(self):
        if self._closed:
            raise RuntimeError("Event loop is closed")
        prev_running = _loop_state.running
        self._running = True
        self._stopping = False
        _loop_state.running = self
        try:
            while True:
                self._run_once()
                if self._stopping:
                    break
        finally:
            self._stopping = False
            self._running = False
            _loop_state.running = prev_running

    def run_until_complete(self, future):
        fut = ensure_future(future, loop=self)
        stop_cb = _make_stop_cb(self)
        fut.add_done_callback(stop_cb)
        try:
            self.run_forever()
        finally:
            fut.remove_done_callback(stop_cb)
        if not fut.done():
            raise RuntimeError("Event loop stopped before Future completed.")
        return fut.result()

def new_event_loop():
    return _SelectorEventLoop()

def set_event_loop(loop):
    _loop_state.loop = loop

def get_running_loop():
    loop = _loop_state.running
    if loop is None:
        raise RuntimeError("no running event loop")
    return loop

def get_event_loop():
    loop = _loop_state.running
    if loop is not None:
        return loop
    loop = _loop_state.loop
    if loop is None or loop.is_closed():
        loop = new_event_loop()
        _loop_state.loop = loop
    return loop

def ensure_future(obj, loop=None):
    if isinstance(obj, Future):
        return obj
    if loop is None:
        loop = get_event_loop()
    return loop.create_task(obj)

def create_task(coro, name=None):
    loop = get_running_loop()
    return loop.create_task(coro, name=name)

def run(main):
    loop = new_event_loop()
    prev_loop = _loop_state.loop
    set_event_loop(loop)
    try:
        return loop.run_until_complete(main)
    finally:
        loop.close()
        set_event_loop(prev_loop)

async def sleep(delay, result=None):
    if delay <= 0:
        await _YieldOnce()
        return result
    loop = get_running_loop()
    fut = loop.create_future()
    loop.call_later(delay, _set_future_result_cb, fut, result)
    return await fut

class _GatherState:
    def __init__(self, loop, count, return_exceptions):
        self.outer = Future(loop)
        self.results = []
        i = 0
        while i < count:
            self.results.append(None)
            i += 1
        self.remaining = count
        self.return_exceptions = return_exceptions
        if count == 0:
            self.outer.set_result([])

    def attach(self, index, fut):
        def _done(done_fut):
            if self.outer.done():
                return
            if done_fut.cancelled():
                if self.return_exceptions:
                    self.results[index] = CancelledError("cancelled")
                else:
                    self.outer.cancel()
                    return
            else:
                exc = done_fut.exception()
                if exc is not None:
                    if self.return_exceptions:
                        self.results[index] = exc
                    else:
                        self.outer.set_exception(exc)
                        return
                else:
                    self.results[index] = done_fut.result()
            self.remaining -= 1
            if self.remaining == 0:
                self.outer.set_result(self.results)
        fut.add_done_callback(_done)

def gather(*coros_or_futures, return_exceptions=False):
    loop = get_running_loop()
    state = _GatherState(loop, len(coros_or_futures), return_exceptions)
    i = 0
    while i < len(coros_or_futures):
        fut = ensure_future(coros_or_futures[i], loop=loop)
        state.attach(i, fut)
        i += 1
    return state.outer

async def wait_for(aw, timeout):
    loop = get_running_loop()
    fut = ensure_future(aw, loop=loop)
    if timeout is None:
        return await fut
    if timeout <= 0:
        if fut.done():
            return fut.result()
        fut.cancel()
        raise TimeoutError("timed out")
    outer = loop.create_future()

    def _on_timeout():
        if not outer.done():
            fut.cancel()
            outer.set_exception(TimeoutError("timed out"))

    def _on_done(done_fut):
        timer.cancel()
        if outer.done():
            return
        if done_fut.cancelled():
            outer.cancel()
            return
        exc = done_fut.exception()
        if exc is not None:
            outer.set_exception(exc)
        else:
            outer.set_result(done_fut.result())

    timer = loop.call_later(timeout, _on_timeout)
    fut.add_done_callback(_on_done)
    return await outer

class Event:
    def __init__(self):
        self._value = False
        self._waiters = []

    def is_set(self):
        return self._value

    def set(self):
        if not self._value:
            self._value = True
            waiters = self._waiters
            self._waiters = []
            for fut in waiters:
                if not fut.done():
                    fut.set_result(True)

    def clear(self):
        self._value = False

    async def wait(self):
        if self._value:
            return True
        fut = get_running_loop().create_future()
        self._waiters.append(fut)
        await fut
        return True

class Lock:
    def __init__(self):
        self._locked = False
        self._waiters = []

    def locked(self):
        return self._locked

    async def acquire(self):
        if not self._locked:
            self._locked = True
            return True
        fut = get_running_loop().create_future()
        self._waiters.append(fut)
        await fut
        return True

    def release(self):
        if not self._locked:
            raise RuntimeError("Lock is not acquired.")
        while len(self._waiters) > 0:
            fut = self._waiters.pop(0)
            if not fut.done():
                fut.set_result(True)
                return
        self._locked = False

    async def __aenter__(self):
        await self.acquire()
        return None

    async def __aexit__(self, exc_type, exc, tb):
        self.release()
        return False

class Queue:
    def __init__(self, maxsize=0):
        self._maxsize = maxsize
        self._items = []
        self._getters = []
        self._putters = []

    def qsize(self):
        return len(self._items)

    def empty(self):
        return len(self._items) == 0

    def full(self):
        if self._maxsize <= 0:
            return False
        return len(self._items) >= self._maxsize

    def _wake_next(self, waiters):
        while len(waiters) > 0:
            fut = waiters.pop(0)
            if not fut.done():
                fut.set_result(None)
                return

    def put_nowait(self, item):
        if self.full():
            raise RuntimeError("QueueFull")
        self._items.append(item)
        self._wake_next(self._getters)

    def get_nowait(self):
        if self.empty():
            raise RuntimeError("QueueEmpty")
        item = self._items.pop(0)
        self._wake_next(self._putters)
        return item

    async def put(self, item):
        while self.full():
            fut = get_running_loop().create_future()
            self._putters.append(fut)
            await fut
        self.put_nowait(item)

    async def get(self):
        while self.empty():
            fut = get_running_loop().create_future()
            self._getters.append(fut)
            await fut
        return self.get_nowait()
"##;

pub(crate) const VIRTUAL_STDLIB: &[(&str, &str)] = &[
    ("itertools", ITERTOOLS_SRC),
    ("_collections", _COLLECTIONS_SRC),
    ("_codecs", _CODECS_SRC),
    ("_weakref", _WEAKREF_SRC),
    ("types", TYPES_SRC),
    ("_collections_abc", _COLLECTIONS_ABC_SRC),
    ("_io", _IO_SRC),
    ("io", IO_SRC),
    ("mmap", MMAP_SRC),
    ("struct", STRUCT_SRC),
    ("binascii", BINASCII_SRC),
    ("codecs", CODECS_SRC),
    ("array", ARRAY_SRC),
    ("_datetime", _DATETIME_SRC),
    ("datetime", DATETIME_SRC),
    ("unicodedata", UNICODEDATA_SRC),
    ("zlib", ZLIB_SRC),
    ("hashlib", HASHLIB_SRC),
    ("sqlite3", SQLITE3_SRC),
    ("base64", BASE64_SRC),
    ("hmac", HMAC_SRC),
    ("gzip", GZIP_SRC),
    ("calendar", CALENDAR_SRC),
    ("secrets", SECRETS_SRC),
    ("quopri", QUOPRI_SRC),
    ("glob", GLOB_SRC),
    ("tempfile", TEMPFILE_SRC),
    ("shutil", SHUTIL_SRC),
    ("configparser", CONFIGPARSER_SRC),
    ("tomllib", TOMLLIB_SRC),
    ("subprocess", SUBPROCESS_SRC),
    ("logging", LOGGING_SRC),
    ("zipfile", ZIPFILE_SRC),
    ("tarfile", TARFILE_SRC),
    ("socket", SOCKET_SRC),
    ("select", SELECT_SRC),
    ("selectors", SELECTORS_SRC),
    ("ssl", SSL_SRC),
    ("ipaddress", IPADDRESS_SRC),
    ("http", HTTP_SRC),
    ("http.client", HTTP_CLIENT_SRC),
    ("http.server", HTTP_SERVER_SRC),
    ("urllib.request", URLLIB_REQUEST_SRC),
    ("email", EMAIL_SRC),
    ("email.message", EMAIL_MESSAGE_SRC),
    ("email.parser", EMAIL_PARSER_SRC),
    ("ftplib", FTPLIB_SRC),
    ("smtplib", SMTPLIB_SRC),
    ("threading", THREADING_SRC),
    ("queue", QUEUE_SRC),
    ("concurrent", CONCURRENT_SRC),
    ("concurrent.futures", CONCURRENT_FUTURES_SRC),
    ("contextvars", CONTEXTVARS_SRC),
    ("asyncio", ASYNCIO_SRC),
];

pub(crate) fn lookup(name: &str) -> Option<&'static str> {
    VIRTUAL_STDLIB
        .iter()
        .find(|(module, _)| *module == name)
        .map(|(_, src)| *src)
}
