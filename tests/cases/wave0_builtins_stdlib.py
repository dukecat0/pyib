import bisect
import colorsys
import heapq
import keyword
import stat
from collections import defaultdict

# object() sentinel, type identity, isinstance/issubclass, defaultdict(object)
s1 = object()
s2 = object()
print("sentinel:", s1 is s1, s1 is s2, s1 == s1, s1 == s2)
print("type:", type(s1) is object, object.__name__)
print("isinstance:", isinstance(s1, object), isinstance(42, object), isinstance("hi", object), isinstance([1], object))


class Sample:
    pass


inst = Sample()
print("class:", isinstance(inst, object), issubclass(Sample, object), issubclass(int, object), issubclass(object, object))

dd = defaultdict(object)
v_a = dd["a"]
v_b = dd["b"]
print("dd:", type(v_a) is object, v_a is not v_b, dd["a"] is v_a)

cls = object
s3 = cls()
print("cls():", type(s3) is object, s3 is not s1)

# Multi-arg min/max with key= and default=
print("min3:", min(5, 2, 8), min(3.5, 1, 2.5, 0.5))
print("max4:", max(1, 9, 3, 7), max("b", "z", "a", "m"))
print("min_key:", min("aaa", "b", "cc", key=len), max("aaa", "b", "cc", key=len))
print("min_default:", min([], default=99), max([], default=-1))

# First-class builtin values
fn_len = len
fn_max = max
fn_sum = sum
fn_iter = iter
print("fn_vals:", fn_len("hello"), fn_max([3, 1, 4]), fn_sum([1, 2, 3, 4]))
it = fn_iter([10, 20, 30])
print("fn_iter:", next(it), next(it), next(it))
print("sorted_len:", sorted(["bbb", "a", "cc"], key=len))
print("map_abs:", list(map(abs, [-3, 2, -1])))

# Bound builtin method values & Set.__contains__
scores = {"alice": 10, "bob": 25, "carol": 15}
print("best_key:", max(scores, key=scores.get))
xs = []
add = xs.append
add(1)
add(2)
print("bound_append:", xs)
s = frozenset(["a", "b"])
has = s.__contains__
print("set_contains:", has("a"), has("z"))

# Pure-Python stdlib unlocks: colorsys, heapq, keyword, bisect, stat
r, g, b = colorsys.hsv_to_rgb(0.5, 0.8, 0.9)
h, sv, v = colorsys.rgb_to_hsv(r, g, b)
print("colorsys_hsv:", round(r, 4), round(g, 4), round(b, 4), round(h, 4), round(sv, 4), round(v, 4))
h2, l2, s2_c = colorsys.rgb_to_hls(0.2, 0.5, 0.8)
r2, g2, b2 = colorsys.hls_to_rgb(h2, l2, s2_c)
print("colorsys_hls:", round(r2, 4), round(g2, 4), round(b2, 4))

data = [5, 1, 9, 3, 7, 2]
heapq.heapify(data)
heapq.heappush(data, 0)
popped = [heapq.heappop(data) for _ in range(len(data))]
print("heapq_pop:", popped)
print("heapq_nlargest:", heapq.nlargest(3, [5, 1, 9, 3, 7, 2]))
print("heapq_nsmallest:", heapq.nsmallest(3, [5, 1, 9, 3, 7, 2]))

print("keyword:", keyword.iskeyword("def"), keyword.iskeyword("hello"), keyword.issoftkeyword("match"))
arr = [1, 3, 5, 7]
print("bisect:", bisect.bisect_left(arr, 4), bisect.bisect_right(arr, 5))
print("stat:", stat.S_ISREG(stat.S_IFREG | 0o644), stat.S_ISDIR(stat.S_IFDIR | 0o755))
