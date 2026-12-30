def indent_lines(text, prefix, predicate=None):
    if predicate is None:
        def predicate(line):
            return line.strip()

    def prefixed_lines():
        for line in text.splitlines(True):
            yield (prefix + line if predicate(line) else line)

    return "".join(prefixed_lines())


def make_other_closure(x):
    def f():
        return x
    return f


def make_gen(base):
    def gen(n):
        for i in range(n):
            yield base + i
    return gen


print(repr(indent_lines("a\n\nb\n", "> ")))
g1 = make_gen(10)(3)
other = make_other_closure(999)
print(other())
print(list(g1))
