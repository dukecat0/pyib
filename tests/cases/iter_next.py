# iter() as a real iterator: next(), StopIteration, a default, partial
# consumption, __iter__ through iter(), and the chunking idiom.
def attempt(name, thunk):
    try:
        print(name, thunk())
    except TypeError as error:
        print(name, "TypeError", error)
    except StopIteration:
        print(name, "StopIteration")

xs = [3, 1, 2]
it = iter(xs)
print(next(it), next(it), list(it))
print(next(iter("abc")), next(iter({"k": 1})), next(iter(range(5, 9))), next(iter((7,))))
empty = iter([])
attempt("exhausted", lambda: next(empty))
print(next(iter([]), "default"))
attempt("not iterable", lambda: iter(3))

class Bag:
    def __init__(self):
        self.items = [10, 20]
    def __iter__(self):
        return iter(self.items)
    def first(self):
        return next(iter(self))

b = Bag()
print(b.first(), [x for x in b], sum(b), list(iter(b)))
pairs = iter([("a", 1), ("b", 2)])
key, value = next(pairs)
print(key, value, dict(pairs))
def batches(seq, n):
    source = iter(seq)
    while True:
        chunk = []
        for _ in range(n):
            try:
                chunk.append(next(source))
            except StopIteration:
                break
        if not chunk:
            return
        yield chunk
print(list(batches(range(7), 3)))
