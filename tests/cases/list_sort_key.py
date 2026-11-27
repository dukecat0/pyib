"""`list.sort(key=..., reverse=...)`: sorted in place, the same list
object, stable."""
xs = ["bb", "a", "ccc", "dd"]
xs.sort(key=len, reverse=True)
print(xs)
xs.sort(key=lambda s: s[-1])
print(xs)
xs.sort(reverse=True)
print(xs)
alias = xs
alias.sort(key=len)
print(xs, alias is xs)


def by_score(pairs):
    pairs.sort(key=lambda p: (-p[1], p[0]))
    return pairs


print(by_score([("a", 2), ("b", 3), ("c", 2)]))
rows = [{"n": 3}, {"n": 1}, {"n": 2}]
rows.sort(key=lambda r: r["n"])
print(rows)
