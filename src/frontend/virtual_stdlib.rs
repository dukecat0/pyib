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


def _translate_newlines(text):
    return text.replace("\r\n", "\n").replace("\r", "\n")


def _normalize_encoding(encoding):
    if encoding is None:
        return "utf-8"
    return encoding.lower().replace("_", "-")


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
            s = s.replace("\n", self._newline)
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
];

pub(crate) fn lookup(name: &str) -> Option<&'static str> {
    VIRTUAL_STDLIB
        .iter()
        .find(|(module, _)| *module == name)
        .map(|(_, src)| *src)
}
