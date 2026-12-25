#!/usr/bin/env python3
"""End-to-end verification for `pyib --safe` (Wave 1 + Wave 2, Linux).

Checks:
1. Safe mode runs ordinary Python (print, file I/O, urllib.parse, sys.argv)
   across bytecode/source-only x AOT/JIT, plus `--jit --safe` flag ordering.
2. AOT builds without `--safe` do not reference `pyib_sandbox_enable`;
   builds with `--safe` bake the sandbox into generated `main`.
3. A linked C extension (`PYIB_CAPI_MODULES`) calling `socket()`, `socketpair()`,
   `execve()`, and `fork()` succeeds without safe flags, and:
   - `--safe` / `PYIB_SAFE=1` block `socket()` & `socketpair()` with `EPERM`.
   - `--no-exec` / `PYIB_SAFE_NO_EXEC=1` also block `execve()` & `fork()` with `EPERM`.
   - `--allow-read` / `--allow-write` (and `PYIB_ALLOW_READ`/`PYIB_ALLOW_WRITE`)
     enforce Linux Landlock filesystem isolation (allow listed paths, deny unlisted
     paths with `EACCES`, deny writing to a read-only path, deny creating sockets
     even inside a writable dir, and keep enforcement baked into AOT binaries
     with all sandbox env vars unset).
"""
from __future__ import annotations

import errno
import json
import os
import platform
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
PYIB = ROOT / "target/release/pyib"
PYIB_SAFE = ROOT / "target/release/pyib-safe"

SAFE_PROBE_C = r"""
#include <Python.h>
#include <errno.h>
#include <fcntl.h>
#include <sys/socket.h>
#include <sys/wait.h>
#include <unistd.h>

static PyObject *try_socket(PyObject *self, PyObject *unused) {
    (void)self;
    (void)unused;
    errno = 0;
    int fd = socket(AF_INET, SOCK_STREAM, 0);
    if (fd >= 0) {
        close(fd);
        return PyLong_FromLong(0);
    }
    return PyLong_FromLong(errno);
}

static PyObject *try_socketpair(PyObject *self, PyObject *unused) {
    (void)self;
    (void)unused;
    int fds[2] = {-1, -1};
    errno = 0;
    if (socketpair(AF_UNIX, SOCK_STREAM, 0, fds) == 0) {
        close(fds[0]);
        close(fds[1]);
        return PyLong_FromLong(0);
    }
    return PyLong_FromLong(errno);
}

static PyObject *try_exec(PyObject *self, PyObject *unused) {
    (void)self;
    (void)unused;
    /* Attempt execve on a nonexistent path: seccomp returns EPERM before lookup,
     * while an unsandboxed process returns ENOENT. */
    char *const argv[] = {"/nonexistent_pyib_probe", NULL};
    char *const envp[] = {NULL};
    errno = 0;
    execve("/nonexistent_pyib_probe", argv, envp);
    return PyLong_FromLong(errno);
}

static PyObject *try_fork(PyObject *self, PyObject *unused) {
    (void)self;
    (void)unused;
    errno = 0;
    pid_t pid = fork();
    if (pid == 0) {
        _exit(0);
    }
    if (pid > 0) {
        int status = 0;
        waitpid(pid, &status, 0);
        return PyLong_FromLong(0);
    }
    return PyLong_FromLong(errno);
}

static PyObject *try_open_read(PyObject *self, PyObject *arg) {
    (void)self;
    const char *path = PyUnicode_AsUTF8(arg);
    if (!path) return NULL;
    errno = 0;
    int fd = open(path, O_RDONLY);
    if (fd >= 0) {
        close(fd);
        return PyLong_FromLong(0);
    }
    return PyLong_FromLong(errno);
}

static PyObject *try_open_write(PyObject *self, PyObject *arg) {
    (void)self;
    const char *path = PyUnicode_AsUTF8(arg);
    if (!path) return NULL;
    errno = 0;
    int fd = open(path, O_WRONLY | O_CREAT | O_TRUNC, 0600);
    if (fd >= 0) {
        write(fd, "ok", 2);
        close(fd);
        return PyLong_FromLong(0);
    }
    return PyLong_FromLong(errno);
}

static PyMethodDef methods[] = {
    {"try_socket", try_socket, METH_NOARGS, NULL},
    {"try_socketpair", try_socketpair, METH_NOARGS, NULL},
    {"try_exec", try_exec, METH_NOARGS, NULL},
    {"try_fork", try_fork, METH_NOARGS, NULL},
    {"try_open_read", try_open_read, METH_O, NULL},
    {"try_open_write", try_open_write, METH_O, NULL},
    {NULL, NULL, 0, NULL},
};

static PyModuleDef module_def = {
    .m_base = PyModuleDef_HEAD_INIT,
    .m_name = "net_probe",
    .m_size = -1,
    .m_methods = methods,
};

PyMODINIT_FUNC PyInit_net_probe(void) {
    return PyModule_Create(&module_def);
}
"""


def run(cmd: list[str], env: dict[str, str] | None = None) -> subprocess.CompletedProcess[str]:
    return subprocess.run(cmd, cwd=ROOT, env=env, capture_output=True, text=True, timeout=120)


def clean_env(extra: dict[str, str] | None = None) -> dict[str, str]:
    env = dict(os.environ)
    for k in ("PYIB_SAFE", "PYIB_SAFE_NO_EXEC", "PYIB_ALLOW_READ", "PYIB_ALLOW_WRITE"):
        env.pop(k, None)
    if extra:
        env.update(extra)
    return env


def main() -> int:
    if not PYIB.exists():
        print(f"compiler not built: {PYIB}", file=sys.stderr)
        return 2
    if platform.system() != "Linux" or platform.machine() not in ("x86_64", "aarch64"):
        print("skip: safe-mode test requires Linux x86_64/aarch64")
        return 0

    help_res = run([str(PYIB), "--help"])
    for needle in ("--safe", "--no-exec", "--allow-read", "--allow-write", "PYIB_SAFE=1", "PYIB_SAFE_NO_EXEC=1"):
        assert help_res.returncode == 0 and needle in help_res.stdout, (
            f"--help missing {needle}: {help_res.stdout!r}"
        )

    with tempfile.TemporaryDirectory(prefix="pyib-safe-") as td:
        work = Path(td)
        data_file = work / "note.txt"
        script = work / "normal.py"
        script.write_text(
            "import sys\n"
            "import urllib.parse\n"
            f"with open({str(data_file)!r}, 'w') as f:\n"
            "    f.write('hello safe')\n"
            f"with open({str(data_file)!r}, 'r') as f:\n"
            "    print(f.read())\n"
            "print(urllib.parse.quote('a b/c'))\n"
            "print(sys.argv[1:])\n",
            encoding="utf-8",
        )
        expected = "hello safe\na%20b/c\n['x', 'y']\n"

        # 1. Normal script across bytecode/source-only x AOT/JIT
        for frontend in ("bytecode", "source-only"):
            base_env = clean_env({"PYIB_FRONTEND": frontend})

            jit_res = run([str(PYIB), "--safe", "--jit", str(script), "x", "y"], env=base_env)
            assert jit_res.returncode == 0 and jit_res.stdout == expected, (
                f"JIT --safe failed ({frontend}): rc={jit_res.returncode}\n{jit_res.stdout}\n{jit_res.stderr}"
            )
            print(f"PASS normal [--safe --jit, {frontend}]")

            if frontend == "bytecode":
                jit_rev = run([str(PYIB), "--jit", "--safe", str(script), "x", "y"], env=base_env)
                assert jit_rev.returncode == 0 and jit_rev.stdout == expected, (
                    f"JIT --jit --safe failed: rc={jit_rev.returncode}\n{jit_rev.stdout}\n{jit_rev.stderr}"
                )
                print("PASS normal [--jit --safe, bytecode]")

            safe_bin = work / f"normal_safe_{frontend}"
            comp_safe = run([str(PYIB), "--safe", str(script), str(safe_bin)], env=base_env)
            assert comp_safe.returncode == 0, f"AOT --safe compile failed ({frontend}): {comp_safe.stderr}"
            safe_ir = safe_bin.with_suffix(".ll").read_text(encoding="utf-8")
            assert "pyib_sandbox_enable" in safe_ir, f"--safe IR missing sandbox call ({frontend})"
            run_safe = run([str(safe_bin), "x", "y"], env=base_env)
            assert run_safe.returncode == 0 and run_safe.stdout == expected, (
                f"AOT --safe run failed ({frontend}): rc={run_safe.returncode}\n{run_safe.stdout}\n{run_safe.stderr}"
            )
            print(f"PASS normal [--safe AOT, {frontend}]")

        # 2. Non-safe IR must not call the sandbox.
        plain_env = clean_env()
        plain_bin = work / "normal_plain"
        comp_plain = run([str(PYIB), str(script), str(plain_bin)], env=plain_env)
        assert comp_plain.returncode == 0, comp_plain.stderr
        plain_ir = plain_bin.with_suffix(".ll").read_text(encoding="utf-8")
        assert "pyib_sandbox_enable" not in plain_ir, "non-safe IR unexpectedly calls pyib_sandbox_enable"
        print("PASS non-safe IR excludes sandbox call")

        # 3. Kernel enforcement checks via a linked C extension.
        ro_dir = work / "ro"
        rw_dir = work / "rw"
        secret_dir = work / "secret"
        for d in (ro_dir, rw_dir, secret_dir):
            d.mkdir()
        ro_file = ro_dir / "allowed.txt"
        ro_file.write_text("read ok", encoding="utf-8")
        rw_file = rw_dir / "out.txt"
        secret_file = secret_dir / "denied.txt"
        secret_file.write_text("top secret", encoding="utf-8")

        probe_c = work / "net_probe.c"
        probe_c.write_text(SAFE_PROBE_C, encoding="utf-8")
        probe_py = work / "probe.py"
        probe_py.write_text(
            "from pyib_capi import call\n"
            "print(call('net_probe', 'try_socket', ()),\n"
            "      call('net_probe', 'try_socketpair', ()),\n"
            "      call('net_probe', 'try_exec', ()),\n"
            "      call('net_probe', 'try_fork', ()),\n"
            f"      call('net_probe', 'try_open_read', ({str(ro_file)!r},)),\n"
            f"      call('net_probe', 'try_open_write', ({str(ro_dir / 'bad.txt')!r},)),\n"
            f"      call('net_probe', 'try_open_write', ({str(rw_file)!r},)),\n"
            f"      call('net_probe', 'try_open_read', ({str(secret_file)!r},)),\n"
            f"      call('net_probe', 'try_open_write', ({str(secret_dir / 'x.txt')!r},)))\n",
            encoding="utf-8",
        )
        capi_env = clean_env({"PYIB_CAPI_MODULES": json.dumps({"net_probe": str(probe_c)})})

        # Baseline (no sandbox): sockets/fork/fs all allowed; execve hits ENOENT.
        unsafed = work / "probe_unsafe"
        comp_unsafe = run([str(PYIB), str(probe_py), str(unsafed)], env=capi_env)
        assert comp_unsafe.returncode == 0, f"unsafe probe compile failed:\n{comp_unsafe.stderr}"
        res_unsafe = run([str(unsafed)], env=plain_env)
        want_unsafe = f"0 0 {errno.ENOENT} 0 0 0 0 0 0"
        assert res_unsafe.returncode == 0 and res_unsafe.stdout.strip() == want_unsafe, (
            f"unsafe probe expected '{want_unsafe}': rc={res_unsafe.returncode} out={res_unsafe.stdout!r} err={res_unsafe.stderr!r}"
        )
        print("PASS C-extension probe allowed without sandbox")

        # --safe (network-only)
        safed = work / "probe_safe"
        comp_safe_probe = run([str(PYIB), "--safe", str(probe_py), str(safed)], env=capi_env)
        assert comp_safe_probe.returncode == 0, f"safe probe compile failed:\n{comp_safe_probe.stderr}"
        res_safe = run([str(safed)], env=plain_env)
        want_safe = f"{errno.EPERM} {errno.EPERM} {errno.ENOENT} 0 0 0 0 0 0"
        assert res_safe.returncode == 0 and res_safe.stdout.strip() == want_safe, (
            f"safe probe expected '{want_safe}': rc={res_safe.returncode} out={res_safe.stdout!r} err={res_safe.stderr!r}"
        )
        print("PASS --safe blocks network syscalls with EPERM")

        # --no-exec (implies --safe)
        noexec_bin = work / "probe_noexec"
        comp_noexec = run([str(PYIB), "--no-exec", str(probe_py), str(noexec_bin)], env=capi_env)
        assert comp_noexec.returncode == 0, f"no-exec probe compile failed:\n{comp_noexec.stderr}"
        res_noexec = run([str(noexec_bin)], env=plain_env)
        want_noexec = f"{errno.EPERM} {errno.EPERM} {errno.EPERM} {errno.EPERM} 0 0 0 0 0"
        assert res_noexec.returncode == 0 and res_noexec.stdout.strip() == want_noexec, (
            f"no-exec probe expected '{want_noexec}': rc={res_noexec.returncode} out={res_noexec.stdout!r} err={res_noexec.stderr!r}"
        )
        print("PASS --no-exec blocks network + execve + fork with EPERM")

        # --no-exec + --allow-read + --allow-write (baked into AOT binary)
        full_bin = work / "probe_full"
        comp_full = run(
            [
                str(PYIB),
                "--no-exec",
                "--allow-read",
                str(ro_dir),
                f"--allow-write={rw_dir}",
                str(probe_py),
                str(full_bin),
            ],
            env=capi_env,
        )
        assert comp_full.returncode == 0, f"full sandbox compile failed:\n{comp_full.stderr}"
        res_full = run([str(full_bin)], env=plain_env)
        want_full = (
            f"{errno.EPERM} {errno.EPERM} {errno.EPERM} {errno.EPERM} "
            f"0 {errno.EACCES} 0 {errno.EACCES} {errno.EACCES}"
        )
        assert res_full.returncode == 0 and res_full.stdout.strip() == want_full, (
            f"full sandbox probe expected '{want_full}': rc={res_full.returncode} out={res_full.stdout!r} err={res_full.stderr!r}"
        )
        print("PASS --no-exec + --allow-read + --allow-write enforces seccomp + Landlock")

        # Env-var equivalents
        env_full_bin = work / "probe_env_full"
        env_capi = clean_env({
            "PYIB_CAPI_MODULES": json.dumps({"net_probe": str(probe_c)}),
            "PYIB_SAFE_NO_EXEC": "1",
            "PYIB_ALLOW_READ": str(ro_dir),
            "PYIB_ALLOW_WRITE": str(rw_dir),
        })
        comp_env = run([str(PYIB), str(probe_py), str(env_full_bin)], env=env_capi)
        assert comp_env.returncode == 0, f"env full compile failed:\n{comp_env.stderr}"
        res_env = run([str(env_full_bin)], env=plain_env)
        assert res_env.returncode == 0 and res_env.stdout.strip() == want_full, (
            f"env full probe expected '{want_full}': rc={res_env.returncode} out={res_env.stdout!r} err={res_env.stderr!r}"
        )
        print("PASS PYIB_SAFE_NO_EXEC + PYIB_ALLOW_READ + PYIB_ALLOW_WRITE enforced")

        # JIT with --no-exec + --allow-read (regular file) + --allow-write (dir)
        jit_fs = work / "jit_fs.py"
        jit_out = rw_dir / "jit_out.txt"
        jit_fs.write_text(
            f"with open({str(ro_file)!r}, 'r') as f:\n"
            "    data = f.read()\n"
            f"with open({str(jit_out)!r}, 'w') as f:\n"
            "    f.write(data + '!')\n"
            "print(data)\n",
            encoding="utf-8",
        )
        jit_fs_res = run(
            [
                str(PYIB),
                "--no-exec",
                "--allow-read",
                str(ro_file),
                "--allow-write",
                str(rw_dir),
                "--jit",
                str(jit_fs),
            ],
            env=plain_env,
        )
        assert jit_fs_res.returncode == 0 and jit_fs_res.stdout.strip() == "read ok", (
            f"JIT Landlock allow failed: rc={jit_fs_res.returncode} out={jit_fs_res.stdout!r} err={jit_fs_res.stderr!r}"
        )
        assert jit_out.read_text(encoding="utf-8") == "read ok!"

        jit_deny = work / "jit_deny.py"
        jit_deny.write_text(
            f"with open({str(secret_file)!r}, 'r') as f:\n"
            "    print(f.read())\n",
            encoding="utf-8",
        )
        jit_deny_res = run(
            [
                str(PYIB),
                "--no-exec",
                "--allow-read",
                str(ro_file),
                "--allow-write",
                str(rw_dir),
                "--jit",
                str(jit_deny),
            ],
            env=plain_env,
        )
        assert jit_deny_res.returncode != 0 and jit_deny_res.stdout == "", (
            f"JIT Landlock deny unexpectedly succeeded: rc={jit_deny_res.returncode} out={jit_deny_res.stdout!r}"
        )
        print("PASS JIT --no-exec + --allow-read (file) + --allow-write (dir) enforced")

        # 4. pyib-safe wrapper binary
        assert PYIB_SAFE.exists(), f"pyib-safe wrapper not built: {PYIB_SAFE}"
        wrap_help = run([str(PYIB_SAFE), "--help"])
        assert wrap_help.returncode == 0 and "pyib-safe" in wrap_help.stdout, (
            f"pyib-safe --help failed: rc={wrap_help.returncode} out={wrap_help.stdout!r}"
        )
        wrap_jit = run([str(PYIB_SAFE), "--jit", str(script), "x", "y"], env=plain_env)
        assert wrap_jit.returncode == 0 and wrap_jit.stdout == expected, (
            f"pyib-safe --jit failed: rc={wrap_jit.returncode} out={wrap_jit.stdout!r} err={wrap_jit.stderr!r}"
        )
        wrap_bin = work / "probe_wrapper_safe"
        comp_wrap = run([str(PYIB_SAFE), str(probe_py), str(wrap_bin)], env=capi_env)
        assert comp_wrap.returncode == 0, f"pyib-safe compile failed:\n{comp_wrap.stderr}"
        res_wrap = run([str(wrap_bin)], env=plain_env)
        assert res_wrap.returncode == 0 and res_wrap.stdout.strip() == want_safe, (
            f"pyib-safe probe expected '{want_safe}': rc={res_wrap.returncode} out={res_wrap.stdout!r} err={res_wrap.stderr!r}"
        )
        print("PASS pyib-safe wrapper (--help, --jit, and AOT socket EPERM)")

    print("check_safe_mode: ALL CHECKS PASSED")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
