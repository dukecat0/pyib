"""hash(): ints hash to themselves, a class's __hash__ (inherited too) keys
dicts and sets, lists/dicts/sets are unhashable."""
class Point:
    def __init__(self, x, y):
        self.x, self.y = x, y

    def __eq__(self, other):
        return isinstance(other, Point) and self.x == other.x and self.y == other.y

    def __hash__(self):
        return hash((self.x, self.y))


class Tagged(Point):
    pass


class Plain:
    pass


seen = {Point(1, 2): "a"}
seen[Point(1, 2)] = "b"
seen[Tagged(3, 4)] = "c"
print(len(seen), seen[Point(1, 2)], seen[Tagged(3, 4)], Point(3, 4) in seen)
print(hash(7), hash(True), hash(2.0), hash(-1) == hash(-1), hash("ab") == hash("ab"))
print(hash((1, 2)) == hash((1, 2)), hash(Point(5, 6)) == hash(Point(5, 6)))
p = Plain()
print(hash(p) == hash(p), len({p, p, Plain()}))
for bad in ([1], {"a": 1}, {1}):
    try:
        hash(bad)
    except TypeError as e:
        print("TypeError", e)
uniq = list(dict.fromkeys([Point(0, 0), Point(0, 0), Point(1, 1)]))
print(len(uniq))
