.PHONY: test bench

test:
	python3.12 tests/run_compare.py

bench: test
	@for test in tests/*.py; do \
		if [ "$$(basename "$$test")" = "run_compare.py" ]; then \
			continue; \
		fi; \
		name="$$(basename "$$test" .py)"; \
		echo; \
		echo "==> $$name"; \
		hyperfine --warmup 3 --runs 20 \
			"python3.12 $$test" \
			"tests/.pyib_artifacts/$$name"; \
	done
