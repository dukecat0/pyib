.PHONY: test bench bench-jit bench-numpy compare compare-all compare-mem compare-mem-all bench-runtime cpython-audit python-compat

# Override with e.g. make python-compat PYTHON=python3.14.
PYTHON ?= python3.12

# Where `bench` collects hyperfine's JSON exports for the summary table.
BENCH_EXPORTS := tests/.bench

# `bench_compare.py` skips the loop above entirely: it drives hyperfine itself,
# so that CPython, pyib and Codon are timed in one invocation per program.
COMPARE_EXPORTS := tests/.bench_compare

python-compat:
	cargo build --release
	$(PYTHON) tests/bytecode_versions.py

test:
	$(PYTHON) tests/run_compare.py

# Downloads a checksummed CPython 3.12.3 corpus and reports native coverage.
# Gaps are expected; add --fail-on-gaps to use the audit as a parity gate.
cpython-audit:
	cargo build --release
	python3.12 -m unittest discover -s tests/cpython_audit
	python3.12 tests/cpython_compat.py
	python3.12 tests/cpython_audit/reproduce.py

bench: test
	@rm -rf $(BENCH_EXPORTS)
	@mkdir -p $(BENCH_EXPORTS)
	@for test in tests/*.py; do \
		name="$$(basename "$$test" .py)"; \
		case "$$name" in \
			run_compare|run_jit|bench_jit|bench_summary) continue;; \
			fuzz_*) continue;; \
		esac; \
		binary="tests/.pyib_artifacts/$$name"; \
		if [ ! -x "$$binary" ]; then \
			echo "==> $$name (skipped: no compiled artifact)"; \
			continue; \
		fi; \
		echo; \
		echo "==> $$name"; \
		hyperfine --warmup 3 --runs 20 \
			--export-json "$(BENCH_EXPORTS)/$$name.json" \
			"python3.12 $$test" \
			"$$binary"; \
	done
	@python3.12 tests/bench_summary.py $(BENCH_EXPORTS)

# Three-way: CPython vs pyib vs Codon, over the programs written to be timed.
# Codon comes from $$CODON, else ~/.codon/bin/codon, else PATH; without it this
# still runs and reports two columns. See tests/bench_compare.py.
compare:
	@python3.12 tests/bench_compare.py --json $(COMPARE_EXPORTS)

# The same, over every test program rather than the benchmark corpus. Most of
# them run in microseconds, so the timings are startup and the interesting
# column is which programs each compiler refused.
compare-all:
	@python3.12 tests/bench_compare.py --all --runs 5 --json $(COMPARE_EXPORTS)

# Three-way *memory*: peak RSS of CPython vs pyib vs Codon, one number per
# program. `compare` times them; this weighs them.
compare-mem:
	@python3.12 tests/bench_memory.py

compare-mem-all:
	@python3.12 tests/bench_memory.py --all

# One runtime primitive per row against CPython's version of it. `bench` and
# `compare` time whole programs, where the answer is mostly the interpreter
# loop; this one is narrow enough that a row pyib does not win is a defect.
# It builds its own C driver and needs no compiled artifacts, so it runs
# without `cargo build`. See tests/bench_runtime.py.
bench-runtime:
	@python3.12 tests/bench_runtime.py

bench-jit:
	cargo build --release
	python3.12 tests/bench_jit.py

bench-numpy:
	$(PYTHON) tests/bench_numpy_matmul.py
