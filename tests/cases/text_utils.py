"""Text utilities: a counter closure with nonlocal and a default, setdefault
grouping, sorted with tuple keys, any/all, max(key=len)."""


def counter():
    count = 0

    def inc(step=1):
        nonlocal count
        count += step
        return count
    return inc


c = counter()
c()
print(c(5))
words = "The quick brown fox jumps over the lazy dog".split()
by_len = {}
for w in words:
    by_len.setdefault(len(w), []).append(w.lower())
print(sorted(by_len.items()), any(w.isupper() for w in words), all(w.isalpha() for w in words))
pairs = sorted(zip(words, range(len(words))), key=lambda p: (-len(p[0]), p[0]))
print(pairs[:3], sum(len(w) for w in words))
print(max(words, key=len), "".join(w[0] for w in words).upper())
