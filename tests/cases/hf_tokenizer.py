# A PreTrainedTokenizer-style tokenizer: special tokens through setattr and
# properties, Optional/Union arguments, padding/truncation/return_tensors
# branches, a BatchEncoding(dict) with __getattr__, decode(skip_special_tokens).
from typing import Dict, List, Optional, Union

import numpy as np


class BatchEncoding(dict):
    def __init__(self, data=None, tensor_type=None):
        super().__init__(data or {})
        if tensor_type == "np":
            for key in list(self.keys()):
                self[key] = np.array(self[key])

    def __getattr__(self, item):
        try:
            return self[item]
        except KeyError:
            raise AttributeError(item)


class PreTrainedTokenizer:
    SPECIAL_TOKENS_ATTRIBUTES = ["bos_token", "eos_token", "unk_token", "pad_token"]

    def __init__(self, vocab: Dict[str, int], **kwargs):
        self.vocab = dict(vocab)
        self.ids_to_tokens = {i: t for t, i in self.vocab.items()}
        self.model_max_length = kwargs.pop("model_max_length", 16)
        self.padding_side = kwargs.pop("padding_side", "right")
        for name in self.SPECIAL_TOKENS_ATTRIBUTES:
            setattr(self, name, kwargs.pop(name, None))

    @property
    def pad_token_id(self) -> Optional[int]:
        return None if self.pad_token is None else self.vocab[self.pad_token]

    @property
    def all_special_tokens(self) -> List[str]:
        return [getattr(self, name) for name in self.SPECIAL_TOKENS_ATTRIBUTES if getattr(self, name) is not None]

    @property
    def all_special_ids(self) -> List[int]:
        return [self.vocab[token] for token in self.all_special_tokens]

    def __len__(self):
        return len(self.vocab)

    def tokenize(self, text: str) -> List[str]:
        return text.lower().split()

    def convert_tokens_to_ids(self, tokens: Union[str, List[str]]):
        if isinstance(tokens, str):
            return self.vocab.get(tokens, self.vocab[self.unk_token])
        return [self.convert_tokens_to_ids(token) for token in tokens]

    def encode(self, text: str, add_special_tokens: bool = True, max_length: Optional[int] = None,
               truncation: bool = False) -> List[int]:
        ids = self.convert_tokens_to_ids(self.tokenize(text))
        if add_special_tokens:
            ids = [self.vocab[self.bos_token]] + ids + [self.vocab[self.eos_token]]
        if truncation:
            limit = max_length if max_length is not None else self.model_max_length
            ids = ids[:limit]
        return ids

    def decode(self, ids, skip_special_tokens: bool = False) -> str:
        if isinstance(ids, np.ndarray):
            ids = ids.tolist()
        special = set(self.all_special_ids)
        tokens = [self.ids_to_tokens[i] for i in ids if not (skip_special_tokens and i in special)]
        return " ".join(tokens)

    def __call__(self, text: Union[str, List[str]], padding: Union[bool, str] = False,
                 truncation: bool = False, max_length: Optional[int] = None,
                 return_tensors: Optional[str] = None, return_attention_mask: bool = True) -> BatchEncoding:
        batch = [text] if isinstance(text, str) else list(text)
        encoded = [self.encode(t, truncation=truncation, max_length=max_length) for t in batch]
        if padding:
            target = max(len(ids) for ids in encoded) if padding in (True, "longest") else max_length
            masks = []
            for i, ids in enumerate(encoded):
                gap = target - len(ids)
                pad = [self.pad_token_id] * gap
                masks.append([1] * len(ids) + [0] * gap if self.padding_side == "right" else [0] * gap + [1] * len(ids))
                encoded[i] = ids + pad if self.padding_side == "right" else pad + ids
        else:
            masks = [[1] * len(ids) for ids in encoded]
        data = {"input_ids": encoded if not isinstance(text, str) else encoded[0]}
        if return_attention_mask:
            data["attention_mask"] = masks if not isinstance(text, str) else masks[0]
        return BatchEncoding(data, tensor_type=return_tensors)


vocab = {"<s>": 0, "</s>": 1, "<unk>": 2, "<pad>": 3, "hello": 4, "world": 5, "the": 6, "cat": 7}
tok = PreTrainedTokenizer(vocab, bos_token="<s>", eos_token="</s>", unk_token="<unk>", pad_token="<pad>",
                          model_max_length=6)
print(len(tok), tok.pad_token_id, tok.all_special_tokens, tok.all_special_ids)
print(tok.encode("Hello world"), tok.encode("the cat dog", add_special_tokens=False))
enc = tok("Hello world")
print(enc["input_ids"], enc.attention_mask, sorted(enc.keys()), isinstance(enc, dict))
batch = tok(["hello", "the cat sat on the world"], padding=True, truncation=True, return_tensors="np")
print(batch.input_ids.shape, batch["attention_mask"].tolist())
print(tok.decode(batch.input_ids[1]), "|", tok.decode(batch.input_ids[0], skip_special_tokens=True))
left = PreTrainedTokenizer(vocab, bos_token="<s>", eos_token="</s>", unk_token="<unk>", pad_token="<pad>",
                           padding_side="left")
print(left(["hello", "hello world"], padding="longest")["input_ids"])
try:
    enc.missing
except AttributeError as error:
    print("AttributeError", error)
