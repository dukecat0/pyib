# `==` on containers is structural: two distinct lists with equal elements are
# equal, and the comparison recurses to any depth.
a = [1, 2, 3]
b = [1, 2, 3]
c = [1, 2, 4]
print(a == b)
print(a == c)
print(a != b)
print(a != c)
print(a == a)

# Length is checked first.
print([1, 2] == [1, 2, 3])
print([] == [])
print([] == [0])

# Elements follow the same rules as scalars: strings by content, None by tag,
# and numbers across the bool/number tags.
print(["x", "y"] == ["x", "y"])
print(["x"] == ["z"])
print([None] == [None])
print([None] == [0])
print([1] == [True])
print([0] == [False])

# Nesting.
print([[1, 2], [3]] == [[1, 2], [3]])
print([[1, 2], [3]] == [[1, 2], [4]])
print([[[1]]] == [[[1]]])
print([[1], 2] == [[1], 3])

# A list is never equal to a tuple, whatever its contents.
t = (1, 2, 3)
u = (1, 2, 3)
print(t == u)
print(t == (1, 2, 4))
print(t == [1, 2, 3])
print([1, 2, 3] == t)
print((1, (2, 3)) == (1, (2, 3)))
print((1, (2, 3)) == (1, (2, 4)))

# A list literal is compiled from a constant tuple by LIST_EXTEND, so this
# exercises nested tuple elements through the ordinary list-literal path.
pairs = [(0, "b0"), (1, "b1")]
print(pairs)

# Dicts compare key by key, regardless of insertion order.
d = {"a": 1, "b": 2}
e = {"b": 2, "a": 1}
f = {"a": 1, "b": 3}
g = {"a": 1}
print(d == e)
print(d == f)
print(d == g)
print(d == d)
print({} == {})

# Containers nested inside dicts, and dicts inside lists.
print({"k": [1, 2]} == {"k": [1, 2]})
print({"k": [1, 2]} == {"k": [1, 3]})
print([{"k": 1}] == [{"k": 1}])
print([{"k": 1}] == [{"k": 2}])
print({"k": {"j": [1]}} == {"k": {"j": [1]}})

# A missing key is a mismatch even when the lengths agree.
print({"a": 1, "b": 2} == {"a": 1, "c": 2})

# Tuple keys compare by content too.
keyed = {}
keyed[(1, 2)] = "p"
same_keyed = {}
same_keyed[(1, 2)] = "p"
other_keyed = {}
other_keyed[(1, 3)] = "p"
print(keyed == same_keyed)
print(keyed == other_keyed)

# `in`, `.count()`, `.index()` and `.remove()` share the equality helper, so
# they all see structural equality now.
pairs = [[1, 2], [3, 4], [1, 2]]
print([1, 2] in pairs)
print([9, 9] in pairs)
print(pairs.count([1, 2]))
print(pairs.index([3, 4]))
pairs.remove([1, 2])
print(pairs)

tuples = [(1, 2), (3, 4)]
print((3, 4) in tuples)
print((3, 5) in tuples)

# Dict lookup keyed by a tuple built at runtime.
grid = {}
grid[(0, 0)] = "origin"
grid[(1, 2)] = "corner"
x = 1
y = 2
print(grid[(x, y)])
print((0, 0) in grid)
print((5, 5) in grid)

# Comparison inside a function, where the tags are not known at compile time.
def same(left, right):
    return left == right


print(same([1, [2, 3]], [1, [2, 3]]))
print(same([1, [2, 3]], [1, [2, 4]]))
print(same({"a": [1]}, {"a": [1]}))
print(same("abc", "ab" + "c"))
print(same(3, 3.0))
print(same(None, None))
print(same(None, 0))

# Equality is not identity: `is` still compares objects.
p = [1, 2]
q = [1, 2]
print(p == q)
print(p is q)

# Sorting a list of lists, and equality after mutation.
h = [1, 2]
i = [1, 2]
print(h == i)
h.append(3)
print(h == i)
i.append(3)
print(h == i)

# Membership of a nested structure.
board = [[0, 0], [0, 1]]
print([0, 0] in board)
print([1, 0] in board)
