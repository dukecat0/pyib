nums = [3, -7, 2, 9]

print(len(nums))
print(sum(nums))
print(min(nums))
print(max(nums))
print(abs(-12))
print(int(4.8))
print(float(6.5))
print(str(123))
print(len("hello"))

# --------------------------------------------------------------- sorted
print(sorted([3, 1, 2]))
print(sorted([5, -2, 0, -7, 3]))
print(sorted([2.5, 0.25, -1.5, 9.0]))
print(sorted(["banana", "apple", "cherry", "date"]))
print(sorted([]))
print(sorted((4, 2, 3)))


def by_length(text):
    return len(text)


def second(pair):
    return pair[1]


# `key=` calls a program function per element -- an emitted loop dispatching
# through the value-call switch -- and the runtime then orders by comparing
# those keys.
print(sorted(["pear", "fig", "apple"], key=by_length))
print(sorted([(1, "b"), (2, "a"), (3, "a")], key=second))
# `reverse=True` is a reversal *after* the stable ascending sort, so equal keys
# keep their original order either way.
print(sorted([(1, "b"), (2, "a"), (3, "a")], key=second, reverse=True))
nums = [5, 2, 8, 2]
print(sorted(nums), sorted(nums, reverse=True))
print(sorted(nums, reverse=False))
# A closure as the key: the loop hands its cells over exactly as a call does.
def make_key(offset):
    def keyed(value):
        return value + offset

    return keyed


print(sorted([4, 1, 3], key=make_key(10)))
# Stability with equal keys: same-length words stay in input order both ways.
words = ["bb", "aa", "cc", "dd"]
print(sorted(words, key=by_length))
print(sorted(words, key=by_length, reverse=True))

# ----------------------------------------------------------------- any/all
print(any([0, 1, 2]))
print(any([0, 0.0, ""]))
print(any([False, None, 0]))
print(any([]))
print(any((0, 5)))
print(any(["", "x"]))
print(all([1, "a", [2]]))
print(all([1, 0, 2]))
print(all([0.0]))
print(all([]))
print(all((True, True)))
print(all(["", "x"]))

# ------------------------------------------------------------------ round
print(round(2.5))
print(round(3.5))
print(round(0.5))
print(round(-0.5))
print(round(-1.5))
print(round(2.4))
print(round(-2.6))
print(round(0))
print(round(3.14159, 2))
print(round(2.675, 2))
print(round(1234.5678, -2))
print(round(5, -1))
print(round(7, 0))
print(round(9.99, 1))

# -------------------------------------------------------------------- pow
print(pow(2, 10))
print(pow(2, 0))
print(pow(0, 0))
print(pow(0, 5))
print(pow(-2, 3))
print(pow(-2, 2))
print(pow(2, 52))
print(pow(2, -2))
print(pow(2.5, 2))
print(pow(4, 0.5))
print(pow(10, -1))
print(pow(3.0, 3))

# ----------------------------------------------------------------- divmod
print(divmod(7, 2))
print(divmod(-7, 2))
print(divmod(7, -2))
print(divmod(-7, -2))
print(divmod(0, 5))
print(divmod(7.5, 2))
print(divmod(7, 0.5))

# --------------------------------------------------------------- enumerate
print(list(enumerate([10, 20, 30])))
print(list(enumerate([])))
print(list(enumerate((1, 2))))
print(list(enumerate([7])))
print(len(list(enumerate([1, 2]))))

# -------------------------------------------------------------------- zip
print(list(zip([1, 2, 3], [4, 5, 6])))
print(list(zip([1, 2, 3], [4, 5])))
print(list(zip([], [4, 5])))
print(list(zip((1, 2), [9, 8])))

# -------------------------------------------------------------------- dict
d = dict()
print(d)
print(len(d))
print(repr(d))

# -------------------------------------------------------------------- repr
print(repr(42))
print(repr(2.5))
print(repr("hello"))
print(repr(""))
print(repr("it's"))
print(repr('say "hi"'))
print(repr([1, "x", 3.5]))
print(repr([]))
print(repr((1, "two")))
print(repr(("nested", [1, [2, [3]]])))
print(repr({"a": 1}))

# ---------------------------------------------------------------- ord/chr
print(ord("A"))
print(ord("z"))
print(ord("0"))
print(ord("é"))
print(ord("€"))
print(chr(65))
print(chr(233))
print(chr(0))
print(chr(0x10FFFF))
print(ord(chr(233)))
print(chr(ord("Q")))

# -------------------------------------------------------------------- hex
print(hex(255))
print(hex(-255))
print(hex(0))
print(hex(1024))
print(hex(-1))

# -------------------------------------------------------------- isinstance
class A:
    def __init__(self):
        self.x = 1


class B(A):
    pass


class C:
    pass


# A third level, so the base walk has to recurse rather than scan one row: D's
# direct bases hold only C2, and reaching A means following it. The walk reads
# a table the generated module emits, and reading it through a pointer
# declaration rather than an array one segfaulted here.
class C2(A):
    pass


class D(C2):
    pass


a = A()
b = B()
c = C()
d = D()
print(isinstance(d, D))
print(isinstance(d, C2))
print(isinstance(d, A))
print(isinstance(d, C))
print(isinstance(a, D))
print(isinstance(a, A))
print(isinstance(a, B))
print(isinstance(b, A))
print(isinstance(b, B))
print(isinstance(b, C))
print(isinstance(c, C))
print(isinstance(a, C))
print(isinstance(5, A))
print(isinstance("s", A))
print(isinstance([1], A))
print(isinstance(None, A))


# An iterable whose tag the lattice could not settle -- a list that arrived
# through a parameter of an unknown type -- reaches the sequence builtins via
# a runtime dispatch on the value's tag: whatever it turns out to be is
# materialised into a fresh list first.
def walk_untyped(xs):
    return sorted(xs), len(list(xs)), enumerate(xs) is not None


def total_any_all(xs):
    return any(xs), all(xs)


print(walk_untyped([3, 1, 2]))
print(total_any_all([0, 1]))
