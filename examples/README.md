# Examples

Run commands from the repository root. Build the compiler first with
`cargo build --release` when using native execution.

- [LC-3 simulator and tools](lc3/README.md): VM, assembler, object-file runner,
  debugger and terminal adapter. Start with `python3.12 examples/lc3/main.py`
  or `./target/release/pyib --jit examples/lc3/main.py`.
- [Tiny GPT transformer](transformer/README.md): a decoder-only transformer
  forward pass that compiles to a native executable, checked against CPython
  and NumPy by `tests/transformer_compare.py`. Run
  `python3.12 examples/transformer/make_weights.py` first.
- [GPT-2 from a Hugging Face checkpoint](gpt2/README.md): OpenAI's 124M
  GPT-2, read straight from the Hub's safetensors file and run natively, matching
  transformers' `GPT2LMHeadModel`. `python3.12 tests/gpt2_compare.py` checks it
  on a synthetic checkpoint with no download.
- [minitorch: a PyTorch subset](torch_subset/README.md): `torch`, `nn` and
  `functional` in plain Python over NumPy, with an MLP and a small GPT written
  against it, compiled natively and checked against CPython by
  `tests/torch_subset_compare.py`.
- [A GPT trained in pure Python](autograd_gpt/README.md): a one-layer GPT with
  its own scalar autograd, no NumPy, trained with Adam and sampled. CPython and
  both compiled builds print identical output;
  `python3.12 tests/autograd_gpt_compare.py` checks it.
- `tk_hello.py`: small Tk example, requiring a working desktop display and
  native Tcl/Tk support in the compiler build.
- `tk_widgets_window.py`: interactive widget window with the same prerequisites.
- `tk_bridge_probe.c`: low-level C bridge probe, not a Python input program.

GUI examples are not evidence of headless GUI correctness. The distinct
[Tk verification modes](../DESIGN.md#gui-verification-scope) explain the
reference interpreter, display and runtime requirements.
