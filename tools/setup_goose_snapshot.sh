#!/usr/bin/env bash
# Build the optional typed IR snapshot library from the already-installed Goose.
set -euo pipefail
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
prefix=${PYIB_GOOSE_PREFIX:-$root/target/goose}
: "${PYIB_GOOSE:?Source the Goose activation file first}"
python3 "$root/tools/generate_goose_snapshot.py" --check
mkdir -p "$prefix/snapshot"
"$PYIB_GOOSE" -q --standalone --stack-reserve 64M \
  --header "$prefix/snapshot/snapshot.h" -o "$prefix/snapshot/snapshot.c" "$root/executor/ir_snapshot.goose"
"${PYIB_GOOSE_CC:-clang}" -O3 -fPIC -shared \
  "$prefix/snapshot/snapshot.c" "$root/executor/snapshot_observe.c" -I "$prefix/snapshot" -lm -ldl -pthread -Wl,-z,defs \
  -o "$prefix/snapshot/libpyib_snapshot.so"
printf 'export PYIB_GOOSE_SNAPSHOT=%q\n' "$prefix/snapshot/libpyib_snapshot.so" > "$prefix/snapshot/activate.sh"
printf 'Activate with: source %q\n' "$prefix/snapshot/activate.sh"
