# Vendored LibTomMath subset

Primary upstream: https://github.com/libtom/libtommath
Release: v1.3.0
Pinned commit: `95d80fd8229d05dd6cb4ec88bc8d4f5377ff00ef`
License: Unlicense (verbatim `LICENSE` included).

`bn_*.c` and `tommath*.h` are byte-identical files copied from that commit,
not rewritten or synthesized. `MANIFEST.json` records their SHA-256 digests.
The 45 C files are the transitive dependency closure of parsing/printing,
integer construction, comparison and add/subtract/multiply/divide, including upstream
Karatsuba/Toom multiplication. Radix lookup data are explicitly selected because
the upstream dependency macros do not automatically select them. No primality,
random-number generator, modular-exponentiation, or file-I/O modules are kept.

`pyib_ltm_config.h` is the ONLY pyib-authored configuration file here. Force it
into every source with `-include third_party/libtommath/pyib_ltm_config.h`, plus
`-Ithird_party/libtommath`, for archive AND LLVM bitcode builds. It defines
`LTM_NOTHING`, `MP_FIXED_CUTOFFS`, and the root `BN_*_C` selectors. Do not enable
`LTM_ALL` against a source subset. Default upstream digit selection is preserved
(60-bit digits on x86_64, with upstream portable alternatives).

Reproduction (run in WSL/Linux, scratch clone outside the checkout):

```sh
git clone --branch v1.3.0 --depth 1 https://github.com/libtom/libtommath.git "$TMPDIR/libtommath"
test "$(git -C "$TMPDIR/libtommath" rev-parse HEAD)" = 95d80fd8229d05dd6cb4ec88bc8d4f5377ff00ef
python3.12 tests/bigint/vendor.py "$TMPDIR/libtommath"
```

The vendor script rejects any other commit and computes the dependency closure
using upstream's own preprocessor configuration. Original headers and license
are retained intact. Build flags and source hashes are emitted by the direct
native test runner under ignored `tests/.pyib_artifacts/bigint/`.
