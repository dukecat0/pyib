"""A method call on a value of unknown type whose name is also an instance
attribute somewhere (`self.lower = True` beside `text.lower()`, a callable
stored in `self.split`): an instance calls through the attribute, a str
takes its own method."""
def my_split(text):
    return text.split("-")


class Pre:
    def __init__(self, fn, lower):
        self.split = fn
        self.lower = lower
        self.strip = None

    def run(self, text):
        parts = self.split(text)
        return [p.lower() if self.lower else p for p in parts]


def apply(obj, text):
    return obj.split(text)


p = Pre(my_split, True)
print(p.run("A-B-c"), apply(p, "x-y"), apply("a b c", " ") if False else "a b".split(), " Hi ".strip().lower())
items = [p, "q r"]
print([type(i).__name__ for i in items], "Z".lower(), [w.upper() for w in "a b".split()])

class LowerTokenizer:
    def __init__(self, lower):
        self.lower = lower

    def encode(self, text):
        return text.lower() if self.lower else text


def first(xs):
    return xs[0]


t = LowerTokenizer(True)
print(t.encode(first(["HeLLo", 3])))
