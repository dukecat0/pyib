.PHONY: test-compact-ir test test-tools bench bench-jit bench-numpy compare compare-all compare-mem compare-mem-all bench-runtime cpython-fetch cpython-gate cpython-audit stdlib-pack python-compat

# Override with e.g. make python-compat PYTHON=python3.14.
PYTHON ?= python3.15

# Where `bench` collects hyperfine's JSON exports for the summary table.
BENCH_EXPORTS := tests/.bench/hyperfine

# `bench_compare.py` skips the loop above entirely: it drives hyperfine itself,
# so that CPython, pyib, Codon and Nuitka are timed in one invocation per program.
COMPARE_EXPORTS := tests/.bench_compare

python-compat:
	cargo build --release
	$(PYTHON) tests/bytecode_versions.py

test:
	$(PYTHON) tests/run_compare.py

# Fast checks for corpus discovery and shared benchmark infrastructure.
test-tools:
	$(PYTHON) -m unittest discover -s tests -p 'test_*.py'

# Downloads and verifies the checksummed CPython 3.12.3 upstream corpus into the local cache.
cpython-fetch:
	python3.12 tests/checks/cpython_compat.py fetch

# Installs the pinned CPython 3.12.3 pure-Python Lib/ into the user's offline stdlib pack cache
# for zero-Python PYIB_FRONTEND=source-only builds.
stdlib-pack: cpython-fetch
	@dest="$${XDG_CACHE_HOME:-$$HOME/.cache}/pyib/stdlib-3.12.3/Lib"; \
	mkdir -p "$$(dirname "$$dest")"; \
	rm -rf "$$dest"; \
	cp -R tests/.pyib_artifacts/Python-3.12.3/Lib "$$dest"; \
	echo "Installed offline stdlib pack at $$dest"

# Offline ratcheting regression gate against checked-in bytecode and source-only baselines.
cpython-gate:
	cargo build --release
	python3.12 tests/checks/cpython_compat.py gate

# Full 4-configuration compatibility audit (whole-module + probes + framework readiness).
cpython-audit: cpython-fetch
	cargo build --release
	python3.12 -m unittest discover -s tests/cpython_audit -v
	python3.12 tests/checks/cpython_compat.py audit
	python3.12 tests/cpython_audit/reproduce.py

bench: test
	@rm -rf $(BENCH_EXPORTS)
	@mkdir -p $(BENCH_EXPORTS)
	@$(PYTHON) tests/lib/suite_selection.py --records | \
	while IFS="$$(printf '	')" read -r name test key; do \
		binary="tests/.pyib_artifacts/$$key"; \
		if [ ! -x "$$binary" ]; then \
			echo "==> $$name (skipped: no compiled artifact)"; \
			continue; \
		fi; \
		echo; \
		echo "==> $$name"; \
		hyperfine --warmup 3 --runs 20 \
			--export-json "$(BENCH_EXPORTS)/$$key.json" \
			--command-name CPython "$(PYTHON) '$$test'" \
			--command-name pyib "$$binary"; \
	done
	@python3.12 benchmarks/bench_summary.py $(BENCH_EXPORTS)

# Four-way: CPython vs pyib vs Codon vs Nuitka, over the programs written to be
# timed. Codon comes from $$CODON, else ~/.codon/bin/codon, else PATH; Nuitka
# comes from $$NUITKA, else `<--python> -m nuitka`, else PATH. Without either,
# this still runs and omits unavailable columns. See benchmarks/bench_compare.py.
compare:
	@python3.12 benchmarks/bench_compare.py --json $(COMPARE_EXPORTS)

# The same, over every test program rather than the benchmark corpus. Most of
# them run in microseconds, so the timings are startup and the interesting
# column is which programs each compiler refused.
compare-all:
	@python3.12 benchmarks/bench_compare.py --all --runs 5 --json $(COMPARE_EXPORTS)

# Four-way *memory*: peak RSS of CPython vs pyib vs Codon vs Nuitka, one number
# per program. `compare` times them; this weighs them.
compare-mem:
	@python3.12 benchmarks/bench_memory.py

compare-mem-all:
	@python3.12 benchmarks/bench_memory.py --all

# One runtime primitive per row against CPython's version of it. `bench` and
# `compare` time whole programs, where the answer is mostly the interpreter
# loop; this one is narrow enough that a row pyib does not win is a defect.
# It builds its own C driver and needs no compiled artifacts, so it runs
# without `cargo build`. See benchmarks/bench_runtime.py.
bench-runtime:
	@python3.12 benchmarks/bench_runtime.py

bench-jit:
	cargo build --release
	python3.12 benchmarks/bench_jit.py

bench-numpy:
	$(PYTHON) benchmarks/bench_numpy_matmul.py

# Optional compact IR storage/analysis (`--features compact-ir`).
test-compact-ir:
	cargo build --locked --release --features compact-ir
	$(PYTHON) tests/checks/run_compact_ir.py
	cargo test --locked --release ir_snapshot::tests -- --test-threads=1
