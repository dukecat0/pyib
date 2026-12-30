import errno
import os
import posix
import time


def main():
    print(errno.ENOENT > 0, errno.EACCES > 0, errno.EEXIST > 0)
    print(errno.errorcode[errno.ENOENT], errno.errorcode[errno.EINVAL], errno.errorcode[errno.EPIPE])

    print(os.O_RDONLY == posix.O_RDONLY, os.SEEK_SET == 0, os.SEEK_END == 2)

    d = f"/tmp/pyib_w2_posix_{os.getpid()}_{int(time.time() * 1000)}"
    os.mkdir(d)
    path = d + "/data.bin"
    link_path = d + "/data.lnk"

    fd = posix.open(path, posix.O_RDWR | posix.O_CREAT | posix.O_TRUNC, 0o644)
    print(posix.write(fd, b"hello "))
    print(posix.write(fd, bytearray(b"world")))
    print(posix.write(fd, memoryview(b"!")))
    posix.fsync(fd)
    print(posix.lseek(fd, 0, os.SEEK_SET))
    print(posix.read(fd, 12))
    print(posix.isatty(fd))

    st_fd = posix.fstat(fd)
    print(len(st_fd), st_fd[6])

    posix.ftruncate(fd, 5)
    print(posix.lseek(fd, 0, os.SEEK_END))
    fd2 = posix.dup(fd)
    print(posix.lseek(fd2, 0, os.SEEK_SET))
    print(posix.read(fd2, 10))
    posix.close(fd2)
    posix.close(fd)

    os.symlink(path, link_path)
    st_p = os.stat(path)
    st_l = posix.lstat(link_path)
    st_s = posix.stat(link_path)
    print(st_p[6], st_s[6], st_l[0] != st_s[0], st_p[8] > 0)

    r, w = posix.pipe()
    print(posix.write(w, b"pipe-ok"))
    print(posix.read(r, 16))
    print(posix.isatty(r))
    posix.close(w)
    posix.close(r)

    old_umask = posix.umask(0o027)
    restored = posix.umask(old_umask)
    print(restored == 0o027)
    print(posix.getpgrp() > 0)

    pid = posix.fork()
    if pid == 0:
        posix._exit(42)
    wpid, status = posix.waitpid(pid, 0)
    print(wpid == pid, posix.WIFEXITED(status), posix.WEXITSTATUS(status))

    missing_ok = False
    try:
        posix.open(d + "/nope.txt", posix.O_RDONLY)
    except OSError:
        missing_ok = True
    print(missing_ok)

    os.unlink(link_path)
    os.unlink(path)
    os.rmdir(d)


main()
