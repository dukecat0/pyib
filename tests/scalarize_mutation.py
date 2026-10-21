# Virtual list writes must preserve snapshots, aliases, tags, and failures.


def snapshots(n):
    xs = [n, n + 1, n + 2]
    alias = xs
    before = xs[0]
    xs[0] = xs[-1]
    alias[-1] = before
    xs[1] = alias[0]
    xs[0] = xs[1]
    return before, xs[0], xs[1], xs[-1], len(alias)


def mixed_values(n):
    xs = [n, "old"]
    before = xs[0]
    xs[0] = "new"
    xs[1] = n + 0.5
    return before, xs[0], xs[1], len(xs)


def loop_updates(n):
    total = 0
    for i in range(n):
        xs = [i, i + 1]
        before = xs[0]
        xs[0] = xs[1]
        xs[-1] = before + 3
        total += xs[0] + xs[-1] + len(xs)
    return total


def escaped(n):
    xs = [n]
    xs[0] = n + 1
    return xs


def observe(xs):
    return xs[0]


def call_barrier(n):
    xs = [n]
    xs[0] = n + 1
    return observe(xs)


def resized(n):
    xs = [n]
    xs.append(n + 1)
    xs[0] = xs[1]
    return xs[0], len(xs)


def across_blocks(n):
    xs = [n]
    if n > 0:
        xs[0] = n + 1
    return xs[0]


def self_reference():
    xs = [None]
    alias = xs
    xs[0] = alias  # type: ignore[assignment]
    return xs[0] is xs


def nested_alias(n):
    xs = [n]
    outer = [xs]
    alias = outer[0]
    alias[0] = n + 4
    return xs[0]


def handler_observes(n):
    xs = [n]
    try:
        xs[0] = n + 2
        raise ValueError("observe")
    except ValueError:
        return xs[0]


def invalid_write(index):
    xs = [1]
    try:
        xs[index] = 9
    except IndexError:
        return xs[0], "index error"
    return xs[0], "ok"


print(snapshots(5))
print(mixed_values(7))
print(loop_updates(100))
print(escaped(3))
print(call_barrier(4))
print(resized(5))
print(across_blocks(0), across_blocks(6))
print(self_reference())
print(nested_alias(7))
print(handler_observes(8))
print(invalid_write(0), invalid_write(1), invalid_write(-2))

