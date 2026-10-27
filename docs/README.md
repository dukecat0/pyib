# Documentation

Start with the repository [README](../README.md) for build/run commands.

| Reference | Owns |
| --- | --- |
| [Design and roadmap](../DESIGN.md) | Architecture, IR contracts, runtime ownership, native library APIs, contributor procedures, open work and dated performance records |
| [Python support](python-support.md) | Supported language surface, exact numeric/text limits, package prerequisites and the remaining Rich compatibility work |
| [NumPy benchmarks](numpy-benchmarks.md) | Separate WSL/Ryzen matmul measurements, methodology, historical source hashes and reproduction |
| [Goose/Rust RSS-budget comparison](goose-memory.md) | Peak RSS, completion and confirmed capacity at 64/128 MiB |
| [Goose runtime components](goose-runtime.md) | Actual C runtime comparison, owned batches, reference/GC costs, string/CSV operations and alignment reproducer |
| [Owned string batches](owned-batches.md) | Opt-in source-compiler integration, unchanged collector, C/Goose byte kernels and full-program measurements |
| [Packed lowered-body snapshots](goose-snapshot.md) | Opt-in compact IR CLI, shared schema, validation and load measurements |
| [Goose strengths and layout study](goose-strengths.md) | Local mixed-record/tree measurements, verified loader and index contracts, Pyib fit |
| [Visual overview](how-it-works.html) | Illustrated introduction; the design reference owns current implementation contracts |
| [Test guide](../tests/README.md) | Native cases versus Python harnesses, discovery, artifacts and verification commands |
| [Benchmark guide](../benchmarks/README.md) | Timing tools, workload selection and generated results |
| [Examples](../examples/README.md) | LC-3, Tk examples and their prerequisites |

## Maintenance boundaries

Keep installation and quick-start instructions in the root README, detailed
language/package support in `python-support.md`, and compiler/runtime contracts
in `DESIGN.md`. Link to those sections instead of repeating their inventories.
Benchmark tables remain attached to their recorded machine, compiler, workload
and timing boundary; similar-looking results from different setups are not
interchangeable.

Run shell commands from the repository root unless a guide says otherwise.
Paths under `tests/.pyib_artifacts`, `tests/.bench`, `tests/.bench_compare` and
`tests/.bench_artifacts` are generated/local caches, not files guaranteed to
exist in a fresh checkout.
