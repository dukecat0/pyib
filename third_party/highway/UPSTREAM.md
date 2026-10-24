# Vendored Highway subset

Source: Google Highway, commit `59a0d2707f82c45fac7920d3d8a27fcd159a0581`.
This is the same pinned revision evaluated by `benchmarks/sort/`.

The 31 upstream files (headers, `hwy/os_rng.cc`, and `LICENSE`) were copied
without modification. Original copyright/SPDX notices and the upstream license
are retained. No download occurs during a pyib build.

Only the x86-64 floating-point VQSort dependency closure is included, with the
shared CPU/OS detector. This is not a complete Highway installation or a public
Highway development interface. pyib's adapter is `runtime/sort_simd.cpp`; native
per-target code is deliberately excluded from runtime bitcode.

When updating, pin a new immutable revision, recalculate the header dependency
closure for all generated x86 targets, retain license notices, verify that no
C++ runtime dependency appears, and rerun native dispatch, older-CPU fallback,
sanitizer, AOT/JIT/linkage and held-out sorting measurements. Do not edit vendored
headers to alter dispatch or sorting behavior.
