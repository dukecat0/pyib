.PHONY: test bench

# Where `bench` collects hyperfine's JSON exports for the summary table.
BENCH_EXPORTS := tests/.bench

test:
	python3.12 tests/run_compare.py

bench: test
	@rm -rf $(BENCH_EXPORTS)
	@mkdir -p $(BENCH_EXPORTS)
	@for test in tests/*.py; do \
		name="$$(basename "$$test" .py)"; \
		case "$$name" in \
			run_compare|bench_summary) continue;; \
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
