"""A Hugging Face style ModelOutput (an OrderedDict subclass indexing by key
or position through super().__getitem__), a vocabulary with __len__ and
__contains__, padding and masks."""
import math
from collections import OrderedDict


class ModelOutput(OrderedDict):
    def __getitem__(self, k):
        if isinstance(k, str):
            return super().__getitem__(k)
        return list(self.values())[k]

    def to_tuple(self):
        return tuple(self[k] for k in self.keys())


class Vocab:
    def __init__(self, tokens):
        self.stoi = {t: i for i, t in enumerate(tokens)}
        self.itos = list(tokens)

    def __len__(self):
        return len(self.itos)

    def __contains__(self, t):
        return t in self.stoi

    def encode(self, text, max_len=None, pad="<pad>"):
        ids = [self.stoi.get(w, self.stoi["<unk>"]) for w in text.split()]
        if max_len is not None:
            ids = ids[:max_len] + [self.stoi[pad]] * max(0, max_len - len(ids))
        return ids


v = Vocab(["<pad>", "<unk>", "hello", "world"])
print(len(v), "hello" in v, "x" in v, v.encode("hello there world", max_len=5))
out = ModelOutput(logits=[0.1, 0.9], loss=0.5)
print(out["loss"], out[0], out.to_tuple(), list(out.keys()))
scores = {w: math.log(i + 1) for i, w in enumerate(v.itos)}
best = max(scores, key=lambda w: scores[w])
print(best, scores[best])
batch = [v.encode(s, max_len=4) for s in ["hello world", "world"]]
mask = [[int(t != 0) for t in row] for row in batch]
print(batch, mask, sum(map(sum, mask)))
print(sorted(scores.items(), key=lambda kv: kv[1], reverse=True)[:2])
