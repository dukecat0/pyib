#!/usr/bin/env bash
# Reuse the pinned optional compiler prepared by setup_goose_snapshot.sh.
set -euo pipefail
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
prefix=${PYIB_GOOSE_PREFIX:-$root/target/goose}
prefix=$(cd "$prefix" && pwd)
: "${PYIB_GOOSE:?Run tools/setup_goose_snapshot.sh and source its activation file first}"
if [ "$(uname -s)" != Linux ] || [ "$(getconf LONG_BIT)" != 64 ]; then
  echo 'Goose owned batches require 64-bit Linux.' >&2; exit 1
fi
if [ "$(git -C "$prefix/goose" rev-parse HEAD)" != a108677d300cb0e8bbb842c35a353abe67a20c6c ] || [ -n "$(git -C "$prefix/goose" status --porcelain)" ]; then
  echo 'Goose must be at the clean pinned revision; rerun setup_goose_snapshot.sh.' >&2; exit 1
fi
mkdir -p "$prefix/batches"
"$PYIB_GOOSE" -q --standalone --stack-reserve 64M --header "$prefix/batches/owned_batches.h" \
  -o "$prefix/batches/owned_batches.c" "$root/runtime/goose/owned_batches.goose"
"${PYIB_GOOSE_CC:-clang}" -O2 -fPIC -shared "$prefix/batches/owned_batches.c" \
  "$root/runtime/goose/owned_batches_abi.c" -I "$prefix/batches" -lm -ldl -pthread -Wl,-z,defs \
  -o "$prefix/batches/libpyib_owned_batches.so"
printf 'export PYIB_GOOSE_BATCH_LIBRARY=%q\n' "$prefix/batches/libpyib_owned_batches.so" > "$prefix/batches/activate.sh"
printf 'Activate with: source %q\n' "$prefix/batches/activate.sh"
