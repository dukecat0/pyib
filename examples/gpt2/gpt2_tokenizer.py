"""GPT-2's byte-level BPE tokenizer, from a checkpoint's vocab.json and merges.txt.

The same algorithm transformers' GPT2Tokenizer runs, in plain Python that pyib
compiles: the text is split into pieces by GPT-2's pattern, each piece's UTF-8
bytes are mapped to printable characters (`bytes_to_unicode`), and adjacent
pairs are merged in rank order until no ranked pair is left. Decoding reverses
the byte mapping and decodes UTF-8 with errors="replace", as transformers does.

The split pattern is GPT-2's with the stdlib spelling of its classes: the
original uses \\p{L} and \\p{N}, which need the third-party `regex` module.
[^\\W\\d_] is "a word character that is not a digit or underscore" and \\d is a
decimal digit; both are Unicode-aware in CPython and in pyib. They agree with
\\p{L}/\\p{N} on ordinary text and can differ on rare categories -- a letter-like
numeral such as Ⅻ is \\p{N} but neither of these.
"""

import json
import re

SPLIT = re.compile(r"""'s|'t|'re|'ve|'m|'ll|'d| ?[^\W\d_]+| ?\d+| ?(?:[^\s\w]|_)+|\s+(?!\S)|\s+""")


def bytes_to_unicode():
    """GPT-2's byte -> character table: printable Latin-1 bytes stand for
    themselves, the rest are shifted up past 255 so no byte maps to a space or
    a control character."""
    printable = (list(range(ord("!"), ord("~") + 1)) + list(range(ord("\xa1"), ord("\xac") + 1))
                 + list(range(ord("\xae"), ord("\xff") + 1)))
    chars = printable[:]
    extra = 0
    for b in range(256):
        if b not in printable:
            printable.append(b)
            chars.append(256 + extra)
            extra += 1
    return dict(zip(printable, [chr(c) for c in chars]))


class GPT2Tokenizer:
    def __init__(self, checkpoint):
        self.encoder = json.loads((checkpoint / "vocab.json").read_text(encoding="utf-8"))
        self.decoder = {}
        for token in self.encoder:
            self.decoder[self.encoder[token]] = token
        self.ranks = {}
        rank = 0
        for line in (checkpoint / "merges.txt").read_text(encoding="utf-8").splitlines():
            if line and not line.startswith("#version"):
                parts = line.split()
                self.ranks[(parts[0], parts[1])] = rank
                rank += 1
        self.byte_encoder = bytes_to_unicode()
        self.byte_decoder = {}
        for b in self.byte_encoder:
            self.byte_decoder[self.byte_encoder[b]] = b
        self.cache = {}

    def bpe(self, token):
        if token in self.cache:
            return self.cache[token]
        word = tuple(token)
        while len(word) > 1:
            pairs = {(word[i], word[i + 1]) for i in range(len(word) - 1)}
            best = min(pairs, key=lambda pair: self.ranks.get(pair, float("inf")))
            if best not in self.ranks:
                break
            merged = []
            i = 0
            while i < len(word):
                if i < len(word) - 1 and (word[i], word[i + 1]) == best:
                    merged.append(word[i] + word[i + 1])
                    i += 2
                else:
                    merged.append(word[i])
                    i += 1
            word = tuple(merged)
        self.cache[token] = word
        return word

    # List comprehensions rather than generator expressions below: a genexp
    # in a method is a closure over `self`, which pyib does not compile
    # reliably yet (see examples/gpt2/README.md); a comprehension is inlined.
    def encode(self, text):
        ids = []
        for piece in SPLIT.findall(text):
            mapped = "".join([self.byte_encoder[b] for b in piece.encode("utf-8")])
            ids.extend([self.encoder[part] for part in self.bpe(mapped)])
        return ids

    def decode(self, ids):
        text = "".join([self.decoder[i] for i in ids])
        return bytes([self.byte_decoder[c] for c in text]).decode("utf-8", errors="replace")
