# A PretrainedConfig-style class hierarchy: **kwargs construction, setattr of
# unknown keys, getattr/hasattr, __dict__, json.dumps and from_dict.
import json


class PretrainedConfig:
    model_type = ""

    def __init__(self, **kwargs):
        self.vocab_size = kwargs.pop("vocab_size", 50257)
        self.hidden_size = kwargs.pop("hidden_size", 768)
        self.num_layers = kwargs.pop("num_layers", 12)
        self.dropout = kwargs.pop("dropout", 0.1)
        self.use_cache = kwargs.pop("use_cache", True)
        self.name = kwargs.pop("name", None)
        for key, value in kwargs.items():
            setattr(self, key, value)

    def to_dict(self):
        out = dict(self.__dict__)
        out["model_type"] = self.model_type
        return out

    def to_json_string(self):
        return json.dumps(self.to_dict(), indent=2, sort_keys=True)

    @classmethod
    def from_dict(cls, config_dict, **kwargs):
        merged = dict(config_dict)
        merged.update(kwargs)
        return cls(**merged)

    def __repr__(self):
        return f"{self.__class__.__name__} {self.to_json_string()}"


class GPT2Config(PretrainedConfig):
    model_type = "gpt2"

    def __init__(self, n_head=12, activation="gelu_new", **kwargs):
        self.n_head = n_head
        self.activation = activation
        super().__init__(**kwargs)

    @property
    def head_dim(self):
        return self.hidden_size // self.n_head


config = GPT2Config(hidden_size=64, n_head=4, num_layers=2, extra_flag=True)
print(config.hidden_size, config.n_head, config.head_dim, config.use_cache, config.extra_flag)
print(getattr(config, "dropout"), getattr(config, "missing", "default"), hasattr(config, "n_head"))
d = config.to_dict()
print(sorted(d.keys()))
print(config.to_json_string())
again = GPT2Config.from_dict(d, dropout=0.0)
print(again.dropout, again.hidden_size, again.model_type, type(again).__name__)
print(repr(again)[:40])
