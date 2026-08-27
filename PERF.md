# Performance notes — pyib `os`

This file records the performance-relevant facts for the `os` surface that `STDLIB.md` describes functionally. It is not a benchmark report; it is the set of invariants the compiler and runtime rely on to keep `os` fast and to keep the “never fabricate” rule cheap.

## What `os` costs

| Member | Cost | Why it stays cheap |
| --- | --- | --- |
| `os.getpid` / `getppid` / `getuid` / `getgid` / `geteuid` / `getegid` | 1 call, no alloc | `getpid()` etc. return `int` → `f64` payload, `TAG_INT`/`TAG_FLOAT`; no string table, no dict, no list. |
| `os.ctermid` | 0 calls | Constant `"/dev/tty"` interned via `builtin_constant_texts` `src/compiler/stdlib.rs:1716`; `string_id` hit, no runtime. |
| `os.strerror` / `getlogin` | 1 alloc | `pyib_os_strerror` / `pyib_os_getlogin` `runtime/os.c:124` do `strerror()`/`getlogin()` → `strlen` → `pyib_str_new`; single string table append. |
| `os.getcwd` / `getcwdb` | 1 alloc (PATH_MAX) | `getcwd(buf,4096)` → `strlen` → `pyib_str_new`; buffer via `emit_str_alloc` `src/compiler/os_builtins.rs:107`. |
| `os.chdir` / `mkdir` / `rmdir` / `unlink` / `rename` / `chmod` / `symlink` / `link` | 0 alloc | `chdir`/`mkdir` etc. take `char*` + `int`, return `int`; emitter checks `==0` and traps `src/compiler/os_builtins.rs:315`, otherwise `TAG_NONE`. |
| `os.readlink` | 1 alloc | `readlink(path, buf, 4096)` → `pyib_str_new`; `buf` zero-terminated after `readlink` `src/compiler/os_builtins.rs:460`. |
| `os.access` | 0 alloc | `access(path, mode)` → `int` → `bool` `TAG_BOOL`; no string. |
| `os.cpu_count` | 0 alloc | `pyib_os_cpu_count` `runtime/os.c:140` does `sysconf(_SC_NPROCESSORS_ONLN)` once; `TAG_INT`. Portable vs hard-coding `84` (Linux) / `83` (macOS). |
| `os.listDir` | 1 list + N strings | `pyib_os_listdir` `runtime/os.c:88` does `opendir`/`readdir` → `pyib_list_new` + `pyib_str_new` per entry; `N` = entry count, no `stat`. |
| `os.get_exec_path` | 1 list + N strings | `pyib_os_get_exec_path` `runtime/os.c:107` does `getenv("PATH")` → split on `:` via `pyib_str_new`; no dict walk. |
| `os.fspath` / `fsencode` / `fsdecode` | 0 alloc | Identity on `TAG_STRING` payload `src/compiler/os_builtins.rs:700`; no copy. |
| `os.putenv` / `unsetenv` | 0 alloc | No-op returning `TAG_NONE`; snapshot semantics — `os.environ` is dict built at startup `src/compiler/env_builtins.rs:12`, `putenv` does not mutate it, so no `dict_find`/`dict_store`. |
| `os.environ` / `environb` | 0 on read | `pyib_env_dict` global `src/compiler/entry.rs:653`; `emit_environ_member` loads `i32` id → `f64` `TAG_DICT`; population is `main` prelude, not per-call. |
| `os.getpriority` / `setpriority` | 0 alloc | `getpriority`/`setpriority` `int` args → `int` result; `TAG_INT` / `TAG_NONE`; constants `PRIO_PROCESS`/`PRIO_PGRP`/`PRIO_USER` as `integer` `src/compiler/stdlib.rs:434`. |

Constants `F_OK`/`R_OK`/`W_OK`/`X_OK`, `defpath`, `supports_bytes_environ`, `PRIO_*` are `integer`/`text`/`boolean` in `build_registry` — interned, no call.

## Why `os` stays out of the hot path

* No `stat` — `struct stat` layout is platform-specific; `path.exists` uses `access(F_OK)` `src/compiler/path_builtins.rs:812`, `listdir` uses `readdir` not `stat`.
* No per-call dict walk for `get_exec_path` — `getenv` + split, not `os.environ["PATH"]` dict lookup + split, so `uses_dict` is still true (for `os.environ` itself) but `get_exec_path` does not add a second `dict_find` on the fast path.
* `putenv`/`unsetenv` no-ops keep `os.environ` as the single source of truth; no second `char **environ` walk, no `setenv`/`unsetenv` + `reload_environ` dance.

## Benchmarking `os` (how to reproduce)

```bash
cargo test -- --test-threads=1          # 195 passed, includes `unreferenced_constants_are_not_interned` `src/compiler/stdlib.rs:1829`
cargo build --release
python3 tests/os_extended.py            # 53 prints, 1 `ok` — CPython
target/release/pyib tests/os_extended.py /tmp/a && /tmp/a  # same 53 — pyib
```

`tests/os_extended.py` is the differential harness for this surface: process (`getpid` etc., `strerror`, `cpu_count`, `getpriority`), `F_OK` constants, `fspath` identity, file ops under `/tmp/pyib_os_extended_test` guarded by `access` not `try` (trap vs `OSError`), `listdir`/`readlink`/`link`, `chdir` via `"tmp" in getcwd()` (macOS `/tmp`→`/private/tmp`), `getenvb(b"HOME")` bytes key, `getpriority` round-trip `setpriority(...,0,0)` → `getpriority==0`.

`PYIB_GC_STRESS=1` (`run_compare.py:180`) still collects at every safepoint; `os` file ops are `TAG_NONE`/`TAG_BOOL`/`TAG_INT`/`TAG_STRING`/`TAG_LIST` only, so no new root type.

## What not to add for perf

* `os.stat` / `lstat` / `scandir` `DirEntry` — needs `struct stat`/`dirent` layout, not “int or buffer”.
* `os.walk` / `fwalk` — generator + `stat` + `listdir` recursion; `walk` is `listdir` + `stat` in a loop, not a single `readdir`.
* `os.urandom` / `getrandom` — needs `bytes` distinct from `str` (`TAG_STRING` is `str` only; `bytes` would be new tag + `pyib_str_new` vs `pyib_bytes_new`).

## Future (when `bytes` lands)

* `environb` as true `bytes` dict (currently same `pyib_env_dict` id, `TAG_DICT`, string keys) — will need `pyib_bytes_new` and `TAG_BYTES`, `supports_bytes_environ` stays `True` only on POSIX.
* `getrandom`/`urandom` as `TAG_BYTES` with `pyib_bytes_new(GRND_NONBLOCK)` + `getentropy` fallback, not `str`.

## History

* `STDLIB.md` — procedure for adding a member (registry row + emitter).
* `DESIGN.md` “Values” — NaN-box, `TAG_INT` vs `TAG_FLOAT` split that `getpid` etc. rely on.
* `MEMORY.md` — why `listdir`/`get_exec_path` allocate via `pyib_list_new`/`pyib_str_new` (runtime-owned tables, generation-checked).
