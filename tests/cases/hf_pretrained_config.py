"""A PretrainedConfig-style class: **kwargs with pop defaults, setattr for
the rest, __dict__ to_dict/json, from_dict with a merged mapping, a Counter
subclass vocabulary, a defaultdict annotated with typing, os.path and re."""
import json
import os
import re
from collections import Counter, defaultdict
from typing import Dict, List, Optional


class Vocab(Counter):
    def top(self, n):
        return [w for w, _ in self.most_common(n)]


class PretrainedConfig:
    model_type = "base"

    def __init__(self, **kwargs):
        self.hidden_size = kwargs.pop("hidden_size", 768)
        self.num_layers = kwargs.pop("num_layers", 12)
        for key, value in kwargs.items():
            setattr(self, key, value)

    def to_dict(self) -> Dict[str, object]:
        out = dict(self.__dict__)
        out["model_type"] = self.model_type
        return out

    def to_json_string(self) -> str:
        return json.dumps(self.to_dict(), indent=2, sort_keys=True)

    @classmethod
    def from_dict(cls, config: dict, **kwargs):
        merged = {**config, **kwargs}
        return cls(**merged)


class BertConfig(PretrainedConfig):
    model_type = "bert"


cfg = BertConfig.from_dict({"hidden_size": 128, "vocab_size": 100}, dropout=0.1)
print(cfg.to_json_string())
print(type(cfg).__name__, cfg.model_type, getattr(cfg, "dropout", None), hasattr(cfg, "foo"))
v = Vocab("the cat the dog the end".split())
print(v.top(2), v["the"], len(v))
groups: Dict[int, List[str]] = defaultdict(list)
for w in sorted(v):
    groups[len(w)].append(w)
print(dict(groups))
path = os.path.join("models", "bert", "config.json")
print(path, os.path.basename(path), os.path.splitext(path)[1])
print(re.findall(r"[A-Z][a-z]+", "BertForMaskedLM"), "_".join(s.lower() for s in re.findall(r"[A-Z][a-z]+", "BertModel")))
