# The `json` module's decoding half: `json.loads` and `json.load`.
#
# The shape that matters is a Hugging Face `config.json`: an object of mixed
# ints, floats, strings, bools, nulls, lists and nested objects, read from a
# file and then used as plain Python values -- arithmetic on the ints, string
# methods on the strings, iteration over the lists. Malformed documents raise
# ValueError with JSONDecodeError's message, line, column and offset.
#
# Idempotent and self-creating: `"w"` truncates, so a second run starts over.

import json
from pathlib import Path

root = Path("/tmp/pyib_json_test")
root.mkdir(parents=True, exist_ok=True)
target = root / "config.json"
with open(target, "w") as f:
    f.write("""{
  "activation_function": "gelu_new",
  "architectures": [
    "GPT2LMHeadModel"
  ],
  "attn_pdrop": 0.1,
  "bos_token_id": 50256,
  "eos_token_id": 50256,
  "initializer_range": 0.02,
  "layer_norm_epsilon": 1e-05,
  "model_type": "gpt2",
  "n_ctx": 1024,
  "n_embd": 768,
  "n_head": 12,
  "n_layer": 12,
  "n_positions": 1024,
  "scale_attn_weights": true,
  "summary_first_dropout": 0.1,
  "task_specific_params": {
    "text-generation": {
      "do_sample": true,
      "max_length": 50
    }
  },
  "torch_dtype": null,
  "vocab_size": 50257
}
""")

with open(target) as f:
    config = json.load(f)

print(config)
print(len(config), list(config)[:3])
n_embd = config["n_embd"]
n_head = config["n_head"]
print("head size", n_embd // n_head, n_embd / n_head)
print("eps", config["layer_norm_epsilon"], config["layer_norm_epsilon"] * 10)
print("arch", config["architectures"][0].lower(), len(config["architectures"]))
print("sampling", config["task_specific_params"]["text-generation"]["do_sample"])
print("dtype is None:", config["torch_dtype"] is None)
print("vocab + bos", config["vocab_size"] + config["bos_token_id"])
total = 0
for key in config:
    if key.startswith("n_"):
        total += config[key]
print("sum of n_*", total)
print(config.get("missing", "default"), "n_layer" in config)

# Every kind at top level, and the numbers that need care.
for text in ['null', 'true', 'false', '0', '-0', '-0.0', '1.5e3', '9007199254740991',
             '9007199254740993', '-123456789012345678901234567890', '1E400', 'NaN',
             '-Infinity', '"caf\\u00e9 \\ud83d\\ude00"', '"tab\\tnew\\nline"', '[]', '{}',
             ' [1, [2, [3, {"k": [true, null]}]]] ', '{"a": 1, "a": 2}']:
    value = json.loads(text)
    print(repr(value))

# Malformed documents, caught as ValueError.
for text in ['', '{"a": 1,', '[1 2]', '{"a" 1}', '"abc', '01', 'tru', '{\n  "a": 1\n  "b": 2\n}',
             '"\\q"', '[1, 2] 3', '\ufeff{}']:
    try:
        json.loads(text)
        print("no error for", repr(text))
    except ValueError as error:
        print("ValueError:", error)
