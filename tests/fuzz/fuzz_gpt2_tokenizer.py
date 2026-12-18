#!/usr/bin/env python3
"""Differential test for examples/gpt2/gpt2_tokenizer.py: pyib against CPython,
and CPython against transformers' GPT2TokenizerFast.

The vocabulary is make_synthetic.py's: GPT-2's 256 byte tokens, merges learned
from a sample, `<|endoftext|>`. Texts are random mixes of what GPT-2's split
pattern treats differently -- contractions, runs of spaces and newlines,
digits, punctuation, accented Latin, CJK, emoji, Unicode spaces -- so every
branch of the pattern (lookahead included) and of byte-level BPE is reached.
Each text is encoded, decoded, and the ids decoded with a byte cut off the
end, which exercises `errors="replace"`.

Two checks. The program runs under pyib and CPython and their output must
match line for line. When `transformers` is importable, CPython's ids and
decodes must also match GPT2TokenizerFast on the same files -- except for
texts where the stdlib spelling of the pattern ([^\\W\\d_], \\d) and GPT-2's
\\p{L}/\\p{N} split differently, which gpt2_tokenizer.py documents; those are
counted and left out (none occur unless the text holds characters such as
letter-like numerals).

Run directly; `run_compare.py` picks it up as a `fuzz_*` harness.
"""
from __future__ import annotations

import importlib.util
import random
import sys
import tempfile
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
from harness import ROOT, outputs, report

EXAMPLE = ROOT / "examples" / "gpt2"
PIECES = ["Hello", "hello", " world", "'s", "'t", "'re", "'ve", "'m", "'ll", "'d", "'x", " ", "  ", "   ",
          "\n", "\n\n", "\t", " \n ", "42", " 7", "2026", "٣", "５", ",", ".", "!?", " --", "_", "__init__",
          "café", " naïve", "años", "中文", " 中", "🙂", " 🙂🙂", " ", " ", "ß", "Ⅻ", "x²", "é"]


def load(name: str, path: Path):
    spec = importlib.util.spec_from_file_location(name, path)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def texts() -> list[str]:
    rng = random.Random(20261126)
    out = ["Hello, my dog is cute", "", " ", "It's 42 años   ok\n", "a  b\n\n  c   "]
    for _ in range(400):
        out.append("".join(rng.choices(PIECES, k=rng.randrange(1, 9))))
    return out


def program(checkpoint: Path, cases: list[str]) -> str:
    tokenizer = (EXAMPLE / "gpt2_tokenizer.py").read_text(encoding="utf-8")
    lines = [tokenizer, "", "from pathlib import Path", "",
             f"tok = GPT2Tokenizer(Path({str(checkpoint)!r}))", "cases = ["]
    lines += [f"    {case!r}," for case in cases]
    lines += [
        "]",
        "for text in cases:",
        "    ids = tok.encode(text)",
        "    print(ids)",
        "    print(repr(tok.decode(ids)))",
        "    raw = bytes([tok.byte_decoder[c] for c in ''.join([tok.decoder[i] for i in ids])])",
        "    print(repr(raw[:len(raw) - 1].decode('utf-8', errors='replace')))",
    ]
    return "\n".join(lines) + "\n"


def against_transformers(checkpoint: Path, cases: list[str], want: list[str]) -> int:
    try:
        from transformers import GPT2TokenizerFast
    except ImportError:
        print("transformers not installed; skipped the GPT2TokenizerFast comparison")
        return 0
    try:
        import regex
    except ImportError:
        regex = None
    ours = load("gpt2_tokenizer", EXAMPLE / "gpt2_tokenizer.py")
    hf = GPT2TokenizerFast.from_pretrained(str(checkpoint))
    gpt2_split = regex.compile(r"""'s|'t|'re|'ve|'m|'ll|'d| ?\p{L}+| ?\p{N}+| ?[^\s\p{L}\p{N}]+|\s+(?!\S)|\s+""") if regex else None
    skipped = bad = 0
    for i, text in enumerate(cases):
        if gpt2_split is not None and gpt2_split.findall(text) != ours.SPLIT.findall(text):
            skipped += 1
            continue
        ids = eval(want[3 * i])
        expected = hf(text)["input_ids"]
        decoded = hf.decode(expected, clean_up_tokenization_spaces=False)
        if ids != expected or eval(want[3 * i + 1]) != decoded:
            bad += 1
            if bad <= 5:
                print(f"transformers differs on {text!r}: ours {ids}, theirs {expected}")
    checked = len(cases) - skipped
    print(f"{checked - bad} of {checked} texts match GPT2TokenizerFast"
          + (f"; {skipped} left out where \\p{{L}}/\\p{{N}} split differently" if skipped else ""))
    return 1 if bad else 0


def main() -> int:
    make_synthetic = load("make_synthetic", EXAMPLE / "make_synthetic.py")
    with tempfile.TemporaryDirectory(prefix="pyib-gpt2-tok-") as directory:
        checkpoint = Path(directory)
        vocab, merges = make_synthetic.train_bpe(320)
        import json
        (checkpoint / "vocab.json").write_text(json.dumps(vocab, ensure_ascii=False), encoding="utf-8")
        (checkpoint / "merges.txt").write_text(merges, encoding="utf-8")
        (checkpoint / "config.json").write_text(json.dumps({"model_type": "gpt2", "vocab_size": 320}))
        cases = texts()
        got, want = outputs("fuzz_gpt2_tokenizer", program(checkpoint, cases))
        status = report(got, want, "tokenizer observations", limit=5)
        if status == 0:
            status = against_transformers(checkpoint, cases, want)
    return status


if __name__ == "__main__":
    sys.exit(main())
