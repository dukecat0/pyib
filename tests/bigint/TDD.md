# BigInt backend TDD and verification

## Stage 1 (completed before arithmetic implementation)

1. Added direct C storage/decimal driver before backend existed. Observed RED:
   `clang-22: error: no such file or directory: 'runtime/bigint.c'` (exit 1).
2. Implemented storage/decimal/lifecycle; observed `stage1 storage OK`.
3. Added GC/release/reuse/stale tests. Observed RED: undefined references to
   `pyib_bigint_gc_begin`, `pyib_bigint_gc_mark`, `pyib_bigint_gc_sweep`,
   and `pyib_bigint_release` (link exit 1).
4. Implemented those APIs. Normal and ASan+UBSan runs passed 10,000 reuse cycles,
   stale access death test, lifecycle reset, and 606 CPython decimal/GC cases
   with values up to 32,768 bits. Only then began stage 2.

## Stage 2

- Addition test first: link RED for `pyib_int_binary`, then GREEN for exact
  `9007199254740991 + 2 == 9007199254740993`, mixed tags, and cancellation.
- Subtraction test first: RED exit 78 (test trap for unsupported operation), then
  GREEN after adding integer subtraction.
- Multiplication test first: RED exit 78, then GREEN after adding integer
  multiplication. Tests verify promotion, zero demotion, sign and immutability.
- Truth, comparison, and hash each had their own missing-symbol RED before
  implementation, followed by GREEN.

Normal and ASan+UBSan CPython differential tests passed:

| Category | Cases |
| --- | ---: |
| add/sub/mul | 4407 |
| exact integer/float comparisons | 19802 |
| numeric hash consistency | 1734 |
| truth | 500 |
| Stage 2 total | 26443 |

Every stage-2 run also repeats all 606 stage-1 decimal/GC cases. Cases include
positive/negative boundaries, huge cancellation, multiplication operands up to
32,768 bits, float significand/exponent boundaries, subnormals, signed zero,
NaN, infinities, DBL_MAX, same-value independent allocations, and finite-float
hash agreement. Each protocol operation sweeps unrooted native BigInts; tests
check zero retained limb bytes on teardown.

Additional final stage-1 coverage validates malformed handles and malformed
ASCII decimal/embedded NUL input, 2,049 simultaneously live rows, partial sweep
retaining 1,025, and teardown with live values.

## Repeatable commands (WSL/Linux)

```sh
export CC=clang-22
export TMPDIR=/mnt/c/Users/user/AppData/Local/hermes/cache/scratch/pyib-bigint
python3.12 tests/fuzz_bigint.py --stage 1
PYIB_SANITIZE=1 python3.12 tests/fuzz_bigint.py --stage 1
python3.12 tests/fuzz_bigint.py --stage 2 --linkage archive
PYIB_SANITIZE=1 python3.12 tests/fuzz_bigint.py --stage 2 --linkage archive
python3.12 tests/fuzz_bigint.py --stage 2 --linkage bitcode
```

All commands above completed successfully. Build uses `-Wall -Wextra -Werror`;
sanitizer runs use `-fsanitize=address,undefined -fno-sanitize-recover=all`.
The archive and linked-bitcode tests exercise the real backend and all 44
vendored dependency sources, not replacement arithmetic. Only string creation,
allocation accounting, and terminating runtime traps are test stubs.

Ignored `tests/.pyib_artifacts/bigint/stage*-*.json` reports record commands,
source/header hashes, binary hashes, output and differential case counts. Early
RED logs live under scratch `pyib-bigint/`. No compiler/AOT/JIT integration or
performance claim is made here; the parent owns those shared changes.

## Stage 3: exact integer floor division, modulo and divmod

- The preserved stage-2 compiler refused heap-integer `divmod`. The partial
  division integration subsequently failed compilation of caught errors because
  its runtime exception messages had not been interned. Adding those messages
  made the actual native zero/type-error fixture pass in both frontends.
- A report assertion exposed that stage 3 did not invoke its division corpus.
  Stage 3 now requires the division differential checks, plus all earlier
  storage/arithmetic checks, before writing `status=complete`.
- The nested discarded-pair regression was RED: increasing iterations from
  20,000 to 500,000 grew peak RSS by 77,380 KiB. The tuple was shallow-released
  but its two private BigInt elements were retained. Admitting numeric `divmod`
  to the existing deep-ownership proof made it GREEN (124 KiB growth in that
  run). Returned/stored elements disqualify deep release; unit tests and the
  native fixture retain independently returned outputs across collection.
- The old i64-minimum / -1 refusal test now observes an exact promoted result;
  it moved into positive CPython-parity coverage rather than being discarded.

Repeat the complete direct corpus with `--stage 3 --linkage archive`, with
`PYIB_SANITIZE=1`, and separately with `--stage 3 --linkage bitcode`. The stage-3
corpus contains 9,894 division checks (floor, modulo and paired results), tests
up to 32,768-bit operands and verifies canonical output tags. Its dependency
closure adds the upstream division implementation, bringing the subset to 45 C
files. Production AOT/JIT/frontends/GC coverage is separately recorded by
`tests/check_bigint.py --phase all`.
