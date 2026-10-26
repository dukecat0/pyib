#!/usr/bin/env bash
# Build Goose, then AOT-compile Pyib's Goose-written LLVM executor.
set -euo pipefail
pyib_root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
goose_prefix=${PYIB_GOOSE_PREFIX:-$pyib_root/target/goose}
goose_revision=a108677d300cb0e8bbb842c35a353abe67a20c6c
if [ "$(uname -s)" != Linux ] || [ "$(getconf LONG_BIT)" != 64 ]; then
  echo 'The optional Goose executor requires 64-bit Linux.' >&2
  exit 1
fi
mkdir -p "$goose_prefix"
goose_prefix=$(cd "$goose_prefix" && pwd)
if [ ! -d "$goose_prefix/goose/.git" ]; then
  git clone --depth 1 https://github.com/aardappel/goose.git "$goose_prefix/goose"
fi
if [ -n "$(git -C "$goose_prefix/goose" status --porcelain)" ]; then
  echo 'Goose checkout has local changes; choose another PYIB_GOOSE_PREFIX.' >&2
  exit 1
fi
if [ "$(git -C "$goose_prefix/goose" rev-parse HEAD)" != "$goose_revision" ]; then
  git -C "$goose_prefix/goose" fetch origin "$goose_revision"
  git -C "$goose_prefix/goose" checkout --detach "$goose_revision"
fi
# CMake >= 3.27, a C++20 compiler, make and git are prerequisites.
cmake -S "$goose_prefix/goose" -B "$goose_prefix/build" -DCMAKE_BUILD_TYPE=Release
cmake --build "$goose_prefix/build" -j "${PYIB_GOOSE_BUILD_JOBS:-4}"
mkdir -p "$goose_prefix/home"
llvm_config=${LLVM_SYS_221_PREFIX:+$LLVM_SYS_221_PREFIX/bin/llvm-config}
llvm_config=${llvm_config:-llvm-config}
if [ "$("$llvm_config" --version | cut -d. -f1)" != 22 ]; then
  echo 'The Goose executor requires Pyib LLVM 22.' >&2
  exit 1
fi
goose_cc=${PYIB_GOOSE_CC:-$("$llvm_config" --bindir)/clang}
mkdir -p "$goose_prefix/executor"
GOOSE_STDLIB="$goose_prefix/goose/stdlib" GOOSE_HOME="$goose_prefix/home" \
  "$goose_prefix/build/goose" -q --standalone --stack-reserve 64M \
  --header "$goose_prefix/executor/goose_executor.h" \
  -o "$goose_prefix/executor/goose_executor.c" "$pyib_root/executor/jit_executor.goose"
read -r -a llvm_cflags <<< "$("$llvm_config" --cflags)"
read -r -a llvm_ldflags <<< "$("$llvm_config" --link-shared --ldflags --libs --system-libs | tr '\n' ' ')"
"$goose_cc" -O2 -std=c11 -fPIC -shared "${llvm_cflags[@]}" \
  "$goose_prefix/executor/goose_executor.c" "$pyib_root/executor/llvm_bridge.c" \
  "${llvm_ldflags[@]}" -lm -ldl -pthread -Wl,-z,defs \
  "-Wl,-rpath,$("$llvm_config" --libdir)" \
  -o "$goose_prefix/executor/libpyib_goose_executor.so"
{
  printf 'export PYIB_GOOSE_PREFIX=%q\n' "$goose_prefix"
  printf 'export PYIB_GOOSE=%q\n' "$goose_prefix/build/goose"
  printf 'export GOOSE_STDLIB=%q\n' "$goose_prefix/goose/stdlib"
  printf 'export GOOSE_HOME=%q\n' "$goose_prefix/home"
  printf 'export PYIB_GOOSE_EXECUTOR=%q\n' "$goose_prefix/executor/libpyib_goose_executor.so"
} > "$goose_prefix/activate.sh"
"$goose_prefix/build/goose" version
printf 'Activate with: source %q\n' "$goose_prefix/activate.sh"
