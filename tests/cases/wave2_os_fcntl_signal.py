import fcntl
import os
import signal
import sys


def main():
    # --- posix.execv / execvp / execve ---
    rfd, wfd = os.pipe()
    pid = os.fork()
    if pid == 0:
        os.close(rfd)
        os.dup2(wfd, 1)
        os.close(wfd)
        os.execv("/bin/sh", ["sh", "-c", "printf 'execv-ok'"])
    os.close(wfd)
    out = os.read(rfd, 64)
    os.close(rfd)
    _, st = os.waitpid(pid, 0)
    print("execv:", out, os.WIFEXITED(st), os.WEXITSTATUS(st))

    rfd, wfd = os.pipe()
    pid = os.fork()
    if pid == 0:
        os.close(rfd)
        os.dup2(wfd, 1)
        os.close(wfd)
        os.execvp("sh", ["sh", "-c", "printf 'execvp-ok'"])
    os.close(wfd)
    out = os.read(rfd, 64)
    os.close(rfd)
    _, st = os.waitpid(pid, 0)
    print("execvp:", out, os.WIFEXITED(st), os.WEXITSTATUS(st))

    rfd, wfd = os.pipe()
    pid = os.fork()
    if pid == 0:
        os.close(rfd)
        os.dup2(wfd, 1)
        os.close(wfd)
        os.execve("/bin/sh", ["sh", "-c", "printf '%s' \"$WAVE2_KEY\""], {"WAVE2_KEY": "execve-ok"})
    os.close(wfd)
    out = os.read(rfd, 64)
    os.close(rfd)
    _, st = os.waitpid(pid, 0)
    print("execve:", out, os.WIFEXITED(st), os.WEXITSTATUS(st))

    try:
        os.execv("/nonexistent/pyib-missing-bin", ["x"])
    except OSError:
        print("execv_err: OSError")

    # --- fcntl ---
    rfd, wfd = os.pipe()
    fd_flags = fcntl.fcntl(rfd, fcntl.F_GETFD)
    fcntl.fcntl(rfd, fcntl.F_SETFD, fd_flags | fcntl.FD_CLOEXEC)
    new_fd_flags = fcntl.fcntl(rfd, fcntl.F_GETFD)
    print("cloexec:", (new_fd_flags & fcntl.FD_CLOEXEC) != 0)

    fl = fcntl.fcntl(rfd, fcntl.F_GETFL)
    fcntl.fcntl(rfd, fcntl.F_SETFL, fl | os.O_NONBLOCK)
    new_fl = fcntl.fcntl(rfd, fcntl.F_GETFL)
    print("nonblock:", (new_fl & os.O_NONBLOCK) != 0)

    os.write(wfd, b"hello")
    if sys.platform == "linux":
        buf = bytearray(4)
        rc = fcntl.ioctl(rfd, 0x541B, buf, True)
        avail = buf[0] | (buf[1] << 8) | (buf[2] << 16) | (buf[3] << 24)
        print("fionread:", rc == 0, avail)
    os.close(rfd)
    os.close(wfd)

    td = "/tmp/pyib_wave2_ofs_" + str(os.getpid())
    os.mkdir(td)
    fpath = os.path.join(td, "lock.txt")
    fd = os.open(fpath, os.O_RDWR | os.O_CREAT | os.O_TRUNC, 0o600)
    os.write(fd, b"data")
    fcntl.flock(fd, fcntl.LOCK_EX | fcntl.LOCK_NB)
    fcntl.flock(fd, fcntl.LOCK_UN)
    fcntl.lockf(fd, fcntl.LOCK_EX | fcntl.LOCK_NB, 4, 0, os.SEEK_SET)
    fcntl.lockf(fd, fcntl.LOCK_UN, 4, 0, os.SEEK_SET)
    os.close(fd)
    print("locks: ok")

    # --- signal ---
    print("sig_consts:", signal.SIG_DFL == 0, signal.SIG_IGN == 1, signal.SIGTERM > 0, signal.SIGUSR1 > 0)
    prev = signal.signal(signal.SIGUSR1, signal.SIG_IGN)
    print("sig_prev_dfl:", prev == signal.SIG_DFL)
    print("sig_get_ign:", signal.getsignal(signal.SIGUSR1) == signal.SIG_IGN)
    signal.raise_signal(signal.SIGUSR1)
    restored = signal.signal(signal.SIGUSR1, signal.SIG_DFL)
    print("sig_restored:", restored == signal.SIG_IGN, signal.getsignal(signal.SIGUSR1) == signal.SIG_DFL)
    print("strsignal:", len(signal.strsignal(signal.SIGTERM)) > 0)
    valid = signal.valid_signals()
    print("valid_signals:", signal.SIGTERM in valid, signal.SIGUSR1 in valid)
    old_alarm = signal.alarm(0)
    print("alarm:", old_alarm == 0)

    # Cleanup
    os.unlink(fpath)
    os.rmdir(td)


main()
