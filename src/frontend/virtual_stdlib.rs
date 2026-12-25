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
"#;

pub(crate) const VIRTUAL_STDLIB: &[(&str, &str)] = &[
    ("itertools", ITERTOOLS_SRC),
    ("_collections", _COLLECTIONS_SRC),
    ("_codecs", _CODECS_SRC),
    ("_weakref", _WEAKREF_SRC),
    ("types", TYPES_SRC),
    ("_collections_abc", _COLLECTIONS_ABC_SRC),
];

pub(crate) fn lookup(name: &str) -> Option<&'static str> {
    VIRTUAL_STDLIB
        .iter()
        .find(|(module, _)| *module == name)
        .map(|(_, src)| *src)
}
