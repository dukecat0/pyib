"""enumerate(xs, start) with a constant, a negative constant or a name."""
for i, w in enumerate(["x", "y"], 1):
    print(i, w)
base = 10
print(list(enumerate("ab", start=base)), dict(enumerate(["p", "q"], start=-1)))


def numbered(lines):
    return [f"{n}: {line}" for n, line in enumerate(lines, start=1)]


print(numbered(["a", "b"]))
print([i for i, _ in enumerate(range(3), 5)])
