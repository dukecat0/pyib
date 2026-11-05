#!/usr/bin/env bash
# Build the pinned Goose compiler and optional compact IR analysis library.
set -euo pipefail
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
prefix=${PYIB_GOOSE_PREFIX:-$root/target/goose}
revision=a108677d300cb0e8bbb842c35a353abe67a20c6c
if [ "$(uname -s)" != Linux ] || [ "$(getconf LONG_BIT)" != 64 ]; then
  echo 'The optional compact IR backend requires 64-bit Linux.' >&2
  exit 1
fi
mkdir -p "$prefix"
prefix=$(cd "$prefix" && pwd)
if [ ! -d "$prefix/goose/.git" ]; then
  git clone --depth 1 https://github.com/aardappel/goose.git "$prefix/goose"
fi
if [ -n "$(git -C "$prefix/goose" status --porcelain)" ]; then
  echo 'Goose checkout has local changes; choose another PYIB_GOOSE_PREFIX.' >&2
  exit 1
fi
if [ "$(git -C "$prefix/goose" rev-parse HEAD)" != "$revision" ]; then
  git -C "$prefix/goose" fetch origin "$revision"
  git -C "$prefix/goose" checkout --detach "$revision"
fi
cmake -S "$prefix/goose" -B "$prefix/build" -DCMAKE_BUILD_TYPE=Release
cmake --build "$prefix/build" -j "${PYIB_GOOSE_BUILD_JOBS:-4}"
python3 "$root/tools/generate_goose_snapshot.py" --check
mkdir -p "$prefix/home" "$prefix/snapshot"
GOOSE_STDLIB="$prefix/goose/stdlib" GOOSE_HOME="$prefix/home" \
  "$prefix/build/goose" -q --standalone --stack-reserve 256M \
  --header "$prefix/snapshot/snapshot.h" -o "$prefix/snapshot/snapshot.c" "$root/executor/ir_snapshot.goose"
"${PYIB_GOOSE_CC:-clang}" -O3 -fPIC -shared \
  "$prefix/snapshot/snapshot.c" "$root/executor/snapshot_observe.c" -I "$prefix/snapshot" -lm -ldl -pthread -Wl,-z,defs \
  -o "$prefix/snapshot/libpyib_snapshot.so"
{
  printf 'export PYIB_GOOSE_PREFIX=%q\n' "$prefix"
  printf 'export PYIB_GOOSE=%q\n' "$prefix/build/goose"
  printf 'export GOOSE_STDLIB=%q\n' "$prefix/goose/stdlib"
  printf 'export GOOSE_HOME=%q\n' "$prefix/home"
  printf 'export PYIB_GOOSE_SNAPSHOT=%q\n' "$prefix/snapshot/libpyib_snapshot.so"
} > "$prefix/activate.sh"
printf 'export PYIB_GOOSE_SNAPSHOT=%q\n' "$prefix/snapshot/libpyib_snapshot.so" > "$prefix/snapshot/activate.sh"
"$prefix/build/goose" version
printf 'Activate with: source %q\n' "$prefix/activate.sh"
