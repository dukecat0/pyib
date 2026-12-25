/* `os` process-state calls whose answer is a tuple: `uname`, `times` and
 * `getloadavg`.
 *
 * They live here rather than as emitter builder calls because each fills a C
 * struct (`struct utsname`, `struct tms`) or a bare buffer whose shape the
 * emitter must not assume -- the same bar `stat` was held to. Each builds a
 * list id out of `pyib_list_new` / `pyib_list_append` (a tuple shares the list
 * row tables; the emitter tags the returned id `TAG_TUPLE`) and returns it.
 *
 * Failure is a trap rather than an error value, for the same reason the
 * emitter-side calls trap: pyib has no `OSError` to raise, and reporting a
 * made-up host name or timing is worse than refusing. None of the three fails
 * in any case a compiled program is likely to hit. */

#include "pyib_rt.h"

#include <dirent.h>
#include <errno.h>
#include <fcntl.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <sys/times.h>
#include <sys/utsname.h>
#include <sys/wait.h>
#include <unistd.h>

/* `os.uname()`: the five strings describing the running host, in CPython's
 * order -- sysname, nodename, release, version, machine. The struct's fields
 * are NUL-terminated fixed-size arrays, so `strlen` gives each one's length. */
double pyib_os_uname(void) {
    struct utsname info;
    if (uname(&info) != 0) {
        pyib_trap_math("os.uname() failed");
    }
    const char *fields[5] = {
        info.sysname, info.nodename, info.release, info.version, info.machine,
    };
    double tuple = pyib_list_new();
    for (int32_t i = 0; i < 5; i++) {
        pyib_list_append(tuple, pyib_str_new(fields[i], (int32_t)strlen(fields[i])),
                         PYIB_TAG_STRING);
    }
    return tuple;
}

/* `os.times()`: process times as seconds -- user, system, children's user and
 * system, and the elapsed real time since an arbitrary point in the past (the
 * system's uptime, on Linux). The first four come straight out of `struct
 * tms`, in clock ticks; the fifth is the `times()` return value itself, which
 * POSIX defines as elapsed ticks since a fixed point. All five divide by the
 * ticks-per-second that `sysconf(_SC_CLK_TCK)` reports, which is what CPython
 * does (it prefers the `CLK_TCK` constant on Linux, with the same value). */
double pyib_os_times(void) {
    struct tms t;
    clock_t c = times(&t);
    if (c == (clock_t)-1) {
        pyib_trap_math("os.times() failed");
    }
    const double ticks_per_second = (double)sysconf(_SC_CLK_TCK);
    const double fields[5] = {
        (double)t.tms_utime / ticks_per_second,
        (double)t.tms_stime / ticks_per_second,
        (double)t.tms_cutime / ticks_per_second,
        (double)t.tms_cstime / ticks_per_second,
        (double)c / ticks_per_second,
    };
    double tuple = pyib_list_new();
    for (int32_t i = 0; i < 5; i++) {
        pyib_list_append(tuple, fields[i], PYIB_TAG_FLOAT);
    }
    return tuple;
}

/* `os.getloadavg()`: the 1-, 5- and 15-minute load averages, in that order.
 * `getloadavg` fills the buffer and reports how many entries it wrote; asking
 * for three and getting fewer means the value is unobtainable, so it traps
 * rather than guessing. */
double pyib_os_getloadavg(void) {
    double loadavg[3];
    if (getloadavg(loadavg, 3) != 3) {
        pyib_trap_math("os.getloadavg() failed");
    }
    double tuple = pyib_list_new();
    for (int32_t i = 0; i < 3; i++) {
        pyib_list_append(tuple, loadavg[i], PYIB_TAG_FLOAT);
    }
    return tuple;
}

double pyib_os_listdir(double path_id) {
    const char *path = pyib_str_buffer(path_id);
    DIR *dir = opendir(path);
    if (!dir) {
        fprintf(stderr, "pyib: listdir failed for '%s'\n", path);
        exit(1);
    }
    double list = pyib_list_new();
    struct dirent *ent;
    while ((ent = readdir(dir)) != NULL) {
        if (strcmp(ent->d_name, ".") == 0 || strcmp(ent->d_name, "..") == 0)
            continue;
        pyib_list_append(list, pyib_str_new(ent->d_name, (int32_t)strlen(ent->d_name)),
                         PYIB_TAG_STRING);
    }
    closedir(dir);
    return list;
}

double pyib_os_get_exec_path(void) {
    const char *path = getenv("PATH");
    if (!path) {
        return pyib_list_new();
    }
    double list = pyib_list_new();
    const char *start = path;
    for (const char *p = path;; p++) {
        if (*p == ':' || *p == '\0') {
            size_t len = (size_t)(p - start);
            pyib_list_append(list, pyib_str_new(start, (int32_t)len), PYIB_TAG_STRING);
            if (*p == '\0')
                break;
            start = p + 1;
        }
    }
    return list;
}

double pyib_os_strerror(int32_t code) {
    const char *s = strerror(code);
    return pyib_str_new(s, (int32_t)strlen(s));
}

double pyib_os_getlogin(void) {
    const char *s = getlogin();
    if (!s) {
        fprintf(stderr, "pyib: getlogin failed\n");
        exit(1);
    }
    return pyib_str_new(s, (int32_t)strlen(s));
}

double pyib_os_cpu_count(void) {
    long n = sysconf(_SC_NPROCESSORS_ONLN);
    if (n < 1) n = 1;
    return (double)n;
}

typedef struct {
    const char *name;
    int32_t value;
} PyibNamedInt;

static const PyibNamedInt pyib_errno_table[] = {
#ifdef EPERM
    {"EPERM", EPERM},
#endif
#ifdef ENOENT
    {"ENOENT", ENOENT},
#endif
#ifdef ESRCH
    {"ESRCH", ESRCH},
#endif
#ifdef EINTR
    {"EINTR", EINTR},
#endif
#ifdef EIO
    {"EIO", EIO},
#endif
#ifdef ENXIO
    {"ENXIO", ENXIO},
#endif
#ifdef E2BIG
    {"E2BIG", E2BIG},
#endif
#ifdef ENOEXEC
    {"ENOEXEC", ENOEXEC},
#endif
#ifdef EBADF
    {"EBADF", EBADF},
#endif
#ifdef ECHILD
    {"ECHILD", ECHILD},
#endif
#ifdef EAGAIN
    {"EAGAIN", EAGAIN},
#endif
#ifdef ENOMEM
    {"ENOMEM", ENOMEM},
#endif
#ifdef EACCES
    {"EACCES", EACCES},
#endif
#ifdef EFAULT
    {"EFAULT", EFAULT},
#endif
#ifdef EBUSY
    {"EBUSY", EBUSY},
#endif
#ifdef EEXIST
    {"EEXIST", EEXIST},
#endif
#ifdef EXDEV
    {"EXDEV", EXDEV},
#endif
#ifdef ENODEV
    {"ENODEV", ENODEV},
#endif
#ifdef ENOTDIR
    {"ENOTDIR", ENOTDIR},
#endif
#ifdef EISDIR
    {"EISDIR", EISDIR},
#endif
#ifdef EINVAL
    {"EINVAL", EINVAL},
#endif
#ifdef ENFILE
    {"ENFILE", ENFILE},
#endif
#ifdef EMFILE
    {"EMFILE", EMFILE},
#endif
#ifdef ENOTTY
    {"ENOTTY", ENOTTY},
#endif
#ifdef ETXTBSY
    {"ETXTBSY", ETXTBSY},
#endif
#ifdef EFBIG
    {"EFBIG", EFBIG},
#endif
#ifdef ENOSPC
    {"ENOSPC", ENOSPC},
#endif
#ifdef ESPIPE
    {"ESPIPE", ESPIPE},
#endif
#ifdef EROFS
    {"EROFS", EROFS},
#endif
#ifdef EMLINK
    {"EMLINK", EMLINK},
#endif
#ifdef EPIPE
    {"EPIPE", EPIPE},
#endif
#ifdef EDOM
    {"EDOM", EDOM},
#endif
#ifdef ERANGE
    {"ERANGE", ERANGE},
#endif
#ifdef EDEADLK
    {"EDEADLK", EDEADLK},
#endif
#ifdef ENAMETOOLONG
    {"ENAMETOOLONG", ENAMETOOLONG},
#endif
#ifdef ENOLCK
    {"ENOLCK", ENOLCK},
#endif
#ifdef ENOSYS
    {"ENOSYS", ENOSYS},
#endif
#ifdef ENOTEMPTY
    {"ENOTEMPTY", ENOTEMPTY},
#endif
#ifdef ELOOP
    {"ELOOP", ELOOP},
#endif
#ifdef EWOULDBLOCK
    {"EWOULDBLOCK", EWOULDBLOCK},
#endif
#ifdef ENOMSG
    {"ENOMSG", ENOMSG},
#endif
#ifdef EBADMSG
    {"EBADMSG", EBADMSG},
#endif
#ifdef ECANCELED
    {"ECANCELED", ECANCELED},
#endif
#ifdef ENODATA
    {"ENODATA", ENODATA},
#endif
#ifdef ENOTSUP
    {"ENOTSUP", ENOTSUP},
#endif
#ifdef EOPNOTSUPP
    {"EOPNOTSUPP", EOPNOTSUPP},
#endif
#ifdef EOVERFLOW
    {"EOVERFLOW", EOVERFLOW},
#endif
#ifdef EPROTO
    {"EPROTO", EPROTO},
#endif
#ifdef EAFNOSUPPORT
    {"EAFNOSUPPORT", EAFNOSUPPORT},
#endif
#ifdef EPROTONOSUPPORT
    {"EPROTONOSUPPORT", EPROTONOSUPPORT},
#endif
#ifdef ENOBUFS
    {"ENOBUFS", ENOBUFS},
#endif
#ifdef EISCONN
    {"EISCONN", EISCONN},
#endif
#ifdef ENOTCONN
    {"ENOTCONN", ENOTCONN},
#endif
#ifdef ETIMEDOUT
    {"ETIMEDOUT", ETIMEDOUT},
#endif
#ifdef ECONNREFUSED
    {"ECONNREFUSED", ECONNREFUSED},
#endif
#ifdef ECONNRESET
    {"ECONNRESET", ECONNRESET},
#endif
#ifdef EHOSTUNREACH
    {"EHOSTUNREACH", EHOSTUNREACH},
#endif
#ifdef ENETUNREACH
    {"ENETUNREACH", ENETUNREACH},
#endif
#ifdef EADDRINUSE
    {"EADDRINUSE", EADDRINUSE},
#endif
#ifdef EADDRNOTAVAIL
    {"EADDRNOTAVAIL", EADDRNOTAVAIL},
#endif
#ifdef EALREADY
    {"EALREADY", EALREADY},
#endif
#ifdef EINPROGRESS
    {"EINPROGRESS", EINPROGRESS},
#endif
};

static const PyibNamedInt pyib_posix_const_table[] = {
#ifdef O_RDONLY
    {"O_RDONLY", O_RDONLY},
#endif
#ifdef O_WRONLY
    {"O_WRONLY", O_WRONLY},
#endif
#ifdef O_RDWR
    {"O_RDWR", O_RDWR},
#endif
#ifdef O_CREAT
    {"O_CREAT", O_CREAT},
#endif
#ifdef O_EXCL
    {"O_EXCL", O_EXCL},
#endif
#ifdef O_TRUNC
    {"O_TRUNC", O_TRUNC},
#endif
#ifdef O_APPEND
    {"O_APPEND", O_APPEND},
#endif
#ifdef O_NONBLOCK
    {"O_NONBLOCK", O_NONBLOCK},
#endif
#ifdef O_CLOEXEC
    {"O_CLOEXEC", O_CLOEXEC},
#endif
#ifdef O_NOCTTY
    {"O_NOCTTY", O_NOCTTY},
#endif
#ifdef O_DIRECTORY
    {"O_DIRECTORY", O_DIRECTORY},
#endif
#ifdef O_NOFOLLOW
    {"O_NOFOLLOW", O_NOFOLLOW},
#endif
#ifdef O_SYNC
    {"O_SYNC", O_SYNC},
#endif
    {"SEEK_SET", SEEK_SET},
    {"SEEK_CUR", SEEK_CUR},
    {"SEEK_END", SEEK_END},
    {"F_OK", F_OK},
    {"R_OK", R_OK},
    {"W_OK", W_OK},
    {"X_OK", X_OK},
#ifdef WNOHANG
    {"WNOHANG", WNOHANG},
#endif
#ifdef WUNTRACED
    {"WUNTRACED", WUNTRACED},
#endif
};

double pyib_errno_errorcode(void) {
    double dict = pyib_dict_new();
    size_t count = sizeof(pyib_errno_table) / sizeof(pyib_errno_table[0]);
    for (size_t i = 0; i < count; i++) {
        const char *name = pyib_errno_table[i].name;
        double key = (double)pyib_errno_table[i].value;
        /* Keep first alias when EAGAIN == EWOULDBLOCK or ENOTSUP == EOPNOTSUPP. */
        if (pyib_dict_find(dict, key, PYIB_TAG_INT) < 0) {
            pyib_dict_store(dict, key, PYIB_TAG_INT,
                            pyib_str_new(name, (int32_t)strlen(name)),
                            PYIB_TAG_STRING);
        }
    }
    return dict;
}

int32_t pyib_errno_value(const char *name, int32_t *found) {
    size_t count = sizeof(pyib_errno_table) / sizeof(pyib_errno_table[0]);
    for (size_t i = 0; i < count; i++) {
        if (strcmp(pyib_errno_table[i].name, name) == 0) {
            if (found) *found = 1;
            return pyib_errno_table[i].value;
        }
    }
    if (found) *found = 0;
    return 0;
}

int32_t pyib_posix_const(const char *name, int32_t *found) {
    size_t count = sizeof(pyib_posix_const_table) / sizeof(pyib_posix_const_table[0]);
    for (size_t i = 0; i < count; i++) {
        if (strcmp(pyib_posix_const_table[i].name, name) == 0) {
            if (found) *found = 1;
            return pyib_posix_const_table[i].value;
        }
    }
    if (found) *found = 0;
    return 0;
}

int32_t pyib_posix_open(double path_id, int32_t flags, int32_t mode, int32_t *out_errno) {
    *out_errno = 0;
    const char *path = pyib_str_buffer(path_id);
    int fd = open(path, flags, (mode_t)mode);
    if (fd < 0) {
        *out_errno = errno;
        return -1;
    }
    return (int32_t)fd;
}

double pyib_posix_read(int32_t fd, int32_t n, int32_t *out_errno) {
    *out_errno = 0;
    if (n < 0) {
        *out_errno = EINVAL;
        return 0.0;
    }
    if (n == 0) {
        return pyib_list_new();
    }
    unsigned char *buf = (unsigned char *)malloc((size_t)n);
    if (!buf) {
        fprintf(stderr, "pyib: out of memory in posix.read\n");
        exit(1);
    }
    ssize_t got = read(fd, buf, (size_t)n);
    if (got < 0) {
        *out_errno = errno;
        free(buf);
        return 0.0;
    }
    double list = pyib_list_new();
    for (ssize_t i = 0; i < got; i++) {
        pyib_list_append(list, (double)buf[i], PYIB_TAG_INT);
    }
    free(buf);
    return list;
}

int32_t pyib_posix_write(int32_t fd, double data_id, int32_t data_tag, int32_t *out_errno) {
    *out_errno = 0;
    double src = data_id;
    if (data_tag == PYIB_TAG_MEMORYVIEW) {
        int32_t status = 0;
        double msg = 0.0;
        src = pyib_mv_copy_list(data_id, &status, &msg);
        if (status != 0) {
            *out_errno = EINVAL;
            return -1;
        }
    } else if (data_tag != PYIB_TAG_BYTES && data_tag != PYIB_TAG_BYTEARRAY) {
        *out_errno = EINVAL;
        return -1;
    }
    int32_t idx = pyib_list_index(src);
    int32_t len = pyib_list_lengths[idx];
    if (len == 0) {
        return 0;
    }
    unsigned char *buf = (unsigned char *)malloc((size_t)len);
    if (!buf) {
        fprintf(stderr, "pyib: out of memory in posix.write\n");
        exit(1);
    }
    for (int32_t i = 0; i < len; i++) {
        buf[i] = (unsigned char)((int64_t)pyib_list_value_ptrs[idx][i] & 0xFF);
    }
    ssize_t wrote = write(fd, buf, (size_t)len);
    if (wrote < 0) {
        *out_errno = errno;
        free(buf);
        return -1;
    }
    free(buf);
    return (int32_t)wrote;
}

int32_t pyib_posix_close(int32_t fd, int32_t *out_errno) {
    *out_errno = 0;
    if (close(fd) != 0) {
        *out_errno = errno;
        return -1;
    }
    return 0;
}

double pyib_posix_lseek(int32_t fd, double offset, int32_t whence, int32_t *out_errno) {
    *out_errno = 0;
    off_t pos = lseek(fd, (off_t)offset, whence);
    if (pos == (off_t)-1) {
        *out_errno = errno;
        return -1.0;
    }
    return (double)pos;
}

int32_t pyib_posix_dup(int32_t fd, int32_t *out_errno) {
    *out_errno = 0;
    int r = dup(fd);
    if (r < 0) {
        *out_errno = errno;
        return -1;
    }
    return (int32_t)r;
}

int32_t pyib_posix_dup2(int32_t fd, int32_t fd2, int32_t *out_errno) {
    *out_errno = 0;
    int r = dup2(fd, fd2);
    if (r < 0) {
        *out_errno = errno;
        return -1;
    }
    return (int32_t)r;
}

double pyib_posix_pipe(int32_t *out_errno) {
    *out_errno = 0;
    int fds[2];
    if (pipe(fds) != 0) {
        *out_errno = errno;
        return 0.0;
    }
    double tuple = pyib_list_new();
    pyib_list_append(tuple, (double)fds[0], PYIB_TAG_INT);
    pyib_list_append(tuple, (double)fds[1], PYIB_TAG_INT);
    return tuple;
}

int32_t pyib_posix_isatty(int32_t fd) {
    return isatty(fd) ? 1 : 0;
}

int32_t pyib_posix_ftruncate(int32_t fd, double length, int32_t *out_errno) {
    *out_errno = 0;
    if (ftruncate(fd, (off_t)length) != 0) {
        *out_errno = errno;
        return -1;
    }
    return 0;
}

int32_t pyib_posix_fsync(int32_t fd, int32_t *out_errno) {
    *out_errno = 0;
    if (fsync(fd) != 0) {
        *out_errno = errno;
        return -1;
    }
    return 0;
}

int32_t pyib_posix_umask(int32_t mask) {
    return (int32_t)umask((mode_t)mask);
}

int32_t pyib_posix_fork(int32_t *out_errno) {
    *out_errno = 0;
    pid_t pid = fork();
    if (pid < 0) {
        *out_errno = errno;
        return -1;
    }
    return (int32_t)pid;
}

double pyib_posix_waitpid(int32_t pid, int32_t options, int32_t *out_errno) {
    *out_errno = 0;
    int status = 0;
    pid_t r = waitpid((pid_t)pid, &status, options);
    if (r < 0) {
        *out_errno = errno;
        return 0.0;
    }
    double tuple = pyib_list_new();
    pyib_list_append(tuple, (double)r, PYIB_TAG_INT);
    pyib_list_append(tuple, (double)status, PYIB_TAG_INT);
    return tuple;
}

void pyib_posix_exit(int32_t status) {
    _exit(status);
}

int32_t pyib_posix_kill(int32_t pid, int32_t sig, int32_t *out_errno) {
    *out_errno = 0;
    if (kill((pid_t)pid, sig) != 0) {
        *out_errno = errno;
        return -1;
    }
    return 0;
}

int32_t pyib_posix_getpgrp(void) {
    return (int32_t)getpgrp();
}

int32_t pyib_posix_setsid(int32_t *out_errno) {
    *out_errno = 0;
    pid_t r = setsid();
    if (r < 0) {
        *out_errno = errno;
        return -1;
    }
    return (int32_t)r;
}

int32_t pyib_posix_wifexited(int32_t status) {
    return WIFEXITED(status) ? 1 : 0;
}

int32_t pyib_posix_wexitstatus(int32_t status) {
    return (int32_t)WEXITSTATUS(status);
}

int32_t pyib_posix_wifsignaled(int32_t status) {
    return WIFSIGNALED(status) ? 1 : 0;
}

int32_t pyib_posix_wtermsig(int32_t status) {
    return (int32_t)WTERMSIG(status);
}

double pyib_posix_stat_tuple(double path_id, int32_t follow_symlinks, int32_t fd, int32_t is_fd, int32_t *out_errno) {
    *out_errno = 0;
    struct stat st;
    int rc;
    if (is_fd) {
        rc = fstat(fd, &st);
    } else {
        const char *path = pyib_str_buffer(path_id);
        rc = follow_symlinks ? stat(path, &st) : lstat(path, &st);
    }
    if (rc != 0) {
        *out_errno = errno;
        return 0.0;
    }
#ifdef __APPLE__
    double atime = (double)st.st_atimespec.tv_sec + (double)st.st_atimespec.tv_nsec * 1e-9;
    double mtime = (double)st.st_mtimespec.tv_sec + (double)st.st_mtimespec.tv_nsec * 1e-9;
    double ctime = (double)st.st_ctimespec.tv_sec + (double)st.st_ctimespec.tv_nsec * 1e-9;
#else
    double atime = (double)st.st_atim.tv_sec + (double)st.st_atim.tv_nsec * 1e-9;
    double mtime = (double)st.st_mtim.tv_sec + (double)st.st_mtim.tv_nsec * 1e-9;
    double ctime = (double)st.st_ctim.tv_sec + (double)st.st_ctim.tv_nsec * 1e-9;
#endif
    double tuple = pyib_list_new();
    pyib_list_append(tuple, (double)st.st_mode, PYIB_TAG_INT);
    pyib_list_append(tuple, (double)st.st_ino, PYIB_TAG_INT);
    pyib_list_append(tuple, (double)st.st_dev, PYIB_TAG_INT);
    pyib_list_append(tuple, (double)st.st_nlink, PYIB_TAG_INT);
    pyib_list_append(tuple, (double)st.st_uid, PYIB_TAG_INT);
    pyib_list_append(tuple, (double)st.st_gid, PYIB_TAG_INT);
    pyib_list_append(tuple, (double)st.st_size, PYIB_TAG_INT);
    pyib_list_append(tuple, atime, PYIB_TAG_FLOAT);
    pyib_list_append(tuple, mtime, PYIB_TAG_FLOAT);
    pyib_list_append(tuple, ctime, PYIB_TAG_FLOAT);
    return tuple;
}

int32_t pyib_posix_putenv(double key_id, double val_id, int32_t *out_errno) {
    *out_errno = 0;
    if (setenv(pyib_str_buffer(key_id), pyib_str_buffer(val_id), 1) != 0) {
        *out_errno = errno;
        return -1;
    }
    return 0;
}

int32_t pyib_posix_unsetenv(double key_id, int32_t *out_errno) {
    *out_errno = 0;
    if (unsetenv(pyib_str_buffer(key_id)) != 0) {
        *out_errno = errno;
        return -1;
    }
    return 0;
}
