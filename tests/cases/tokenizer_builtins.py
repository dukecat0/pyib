# The builtins a byte-level BPE tokenizer needs, beside the ones it already
# had: `str.encode`, `bytes(...)`, `bytes.decode` (UTF-8, strict, replace and
# ignore), `dict(pairs)`, `min`/`max` with `key=`, `str.join` and
# `list.extend` of a generator, and `Path.read_text`. Each matches CPython,
# errors included.

from pathlib import Path

text = "héllo 中文🙂"
data = text.encode("utf-8")
print(data, len(data), list(data)[:4], text.encode() == data, text.encode(encoding="utf-8") == data)
print(data.decode(), bytes([104, 105]).decode("utf-8"), bytes(3), bytes(), bytes(b for b in [72, 73]))
for raw in [[0xe4, 0xb8], [0xc3, 0x41], [0xff], [0xed, 0xa0, 0x80], [0xf0, 0x9f, 0x99]]:
    broken = bytes(raw)
    print(repr(broken.decode("utf-8", errors="replace")), repr(broken.decode("utf-8", "ignore")))
    try:
        broken.decode()
    except ValueError as error:
        print("ValueError:", error)
for bad in [[256], ["a"], -1, "x"]:
    try:
        bytes(bad)
    except ValueError as error:
        print("ValueError:", error)
    except TypeError as error:
        print("TypeError:", error)

table = dict(zip([1, 2, 3], "abc"))
print(table, dict(table), dict([("x", 1), ["y", 2]]), dict(["ab"]), dict((k, k * k) for k in range(3)))
for bad in [[(1, 2, 3)], [5]]:
    try:
        dict(bad)
    except ValueError as error:
        print("ValueError:", error)
    except TypeError as error:
        print("TypeError:", error)

words = ["pear", "fig", "banana", "kiwi", "apple"]
print(min(words, key=lambda w: len(w)), max(words, key=lambda w: len(w)), min(words, key=lambda w: w[-1]), max(3, 7, 5, key=lambda v: -v))
ranks = {("a", "b"): 2, ("b", "c"): 1}
print(min({("a", "b"), ("b", "c"), ("c", "d")}, key=lambda pair: ranks.get(pair, float("inf"))))
try:
    min([], key=lambda w: len(w))
except ValueError as error:
    print("ValueError:", error)

print("".join(chr(b) for b in "abc".encode()), "-".join(str(i) for i in range(3)), ",".join(("x", "y")))
ids = [0]
ids.extend(i * 2 for i in range(3))
ids.extend((7, 8))
ids.extend("xy")
print(ids)

root = Path("/tmp/pyib_tokenizer_builtins")
root.mkdir(parents=True, exist_ok=True)
with open(root / "merges.txt", "w") as f:
    f.write("#version: 0.2\nĠ t\nh e\n")
lines = (root / "merges.txt").read_text(encoding="utf-8").splitlines()
print(lines, [tuple(line.split()) for line in lines[1:]])
