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

#ifndef _GNU_SOURCE
#define _GNU_SOURCE
#endif

#include "pyib_rt.h"

#include <dirent.h>
#include <errno.h>
#include <fcntl.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/file.h>
#include <sys/ioctl.h>
#include <sys/mman.h>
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

static char *dup_str_value(double str_id) {
    const char *buf = pyib_str_buffer(str_id);
    int32_t len = pyib_str_length(str_id);
    char *copy = (char *)malloc((size_t)len + 1);
    if (!copy) {
        fprintf(stderr, "pyib: out of memory in posix.exec\n");
        exit(1);
    }
    if (len > 0) {
        memcpy(copy, buf, (size_t)len);
    }
    copy[len] = '\0';
    return copy;
}

static void free_cstr_array(char **arr, int32_t count) {
    if (!arr) return;
    for (int32_t i = 0; i < count; i++) {
        free(arr[i]);
    }
    free(arr);
}

int32_t pyib_posix_execv(double path_id, double args_id, int32_t args_tag, int32_t use_path,
                         double env_id, int32_t has_env, int32_t *out_errno) {
    *out_errno = 0;
    if (args_tag != PYIB_TAG_LIST && args_tag != PYIB_TAG_TUPLE) {
        *out_errno = EINVAL;
        return -1;
    }
    int32_t aidx = pyib_list_index(args_id);
    int32_t argc = pyib_list_lengths[aidx];
    if (argc <= 0) {
        *out_errno = EINVAL;
        return -1;
    }
    char *path = dup_str_value(path_id);
    char **argv = (char **)calloc((size_t)argc + 1, sizeof(char *));
    if (!argv) {
        free(path);
        fprintf(stderr, "pyib: out of memory in posix.exec\n");
        exit(1);
    }
    for (int32_t i = 0; i < argc; i++) {
        if (pyib_list_tag_ptrs[aidx][i] != PYIB_TAG_STRING) {
            free_cstr_array(argv, i);
            free(path);
            *out_errno = EINVAL;
            return -1;
        }
        argv[i] = dup_str_value(pyib_list_value_ptrs[aidx][i]);
    }
    argv[argc] = NULL;

    char **envp = NULL;
    int32_t envc = 0;
    if (has_env) {
        double items = pyib_dict_items(env_id);
        int32_t eidx = pyib_list_index(items);
        envc = pyib_list_lengths[eidx];
        envp = (char **)calloc((size_t)envc + 1, sizeof(char *));
        if (!envp) {
            free_cstr_array(argv, argc);
            free(path);
            fprintf(stderr, "pyib: out of memory in posix.execve\n");
            exit(1);
        }
        for (int32_t i = 0; i < envc; i++) {
            double pair = pyib_list_value_ptrs[eidx][i];
            int32_t pidx = pyib_list_index(pair);
            if (pyib_list_lengths[pidx] != 2 ||
                pyib_list_tag_ptrs[pidx][0] != PYIB_TAG_STRING ||
                pyib_list_tag_ptrs[pidx][1] != PYIB_TAG_STRING) {
                free_cstr_array(envp, i);
                free_cstr_array(argv, argc);
                free(path);
                *out_errno = EINVAL;
                return -1;
            }
            double k_id = pyib_list_value_ptrs[pidx][0];
            double v_id = pyib_list_value_ptrs[pidx][1];
            int32_t klen = pyib_str_length(k_id);
            int32_t vlen = pyib_str_length(v_id);
            char *entry = (char *)malloc((size_t)klen + 1 + (size_t)vlen + 1);
            if (!entry) {
                free_cstr_array(envp, i);
                free_cstr_array(argv, argc);
                free(path);
                fprintf(stderr, "pyib: out of memory in posix.execve\n");
                exit(1);
            }
            if (klen > 0) memcpy(entry, pyib_str_buffer(k_id), (size_t)klen);
            entry[klen] = '=';
            if (vlen > 0) memcpy(entry + klen + 1, pyib_str_buffer(v_id), (size_t)vlen);
            entry[klen + 1 + vlen] = '\0';
            envp[i] = entry;
        }
        envp[envc] = NULL;
        execve(path, argv, envp);
    } else if (use_path) {
        execvp(path, argv);
    } else {
        execv(path, argv);
    }
    *out_errno = errno;
    free_cstr_array(envp, envc);
    free_cstr_array(argv, argc);
    free(path);
    return -1;
}

/* Returns a list of (name, full_path, dtype_kind, ino) tuples where dtype_kind is:
 * 0=unknown, 1=reg, 2=dir, 3=lnk, 4=other. */
double pyib_posix_scandir_entries(double path_id, int32_t *out_errno) {
    *out_errno = 0;
    const char *dir_path = pyib_str_buffer(path_id);
    int32_t dir_len = pyib_str_length(path_id);
    DIR *dir = opendir(dir_path);
    if (!dir) {
        *out_errno = errno;
        return 0.0;
    }
    int need_slash = (dir_len > 0 && dir_path[dir_len - 1] != '/');
    double out = pyib_list_new();
    struct dirent *ent;
    while ((ent = readdir(dir)) != NULL) {
        if (strcmp(ent->d_name, ".") == 0 || strcmp(ent->d_name, "..") == 0) {
            continue;
        }
        size_t nlen = strlen(ent->d_name);
        char *joined = (char *)malloc((size_t)dir_len + (size_t)need_slash + nlen + 1);
        if (!joined) {
            closedir(dir);
            fprintf(stderr, "pyib: out of memory in posix.scandir\n");
            exit(1);
        }
        if (dir_len > 0) memcpy(joined, dir_path, (size_t)dir_len);
        size_t pos = (size_t)dir_len;
        if (need_slash) joined[pos++] = '/';
        memcpy(joined + pos, ent->d_name, nlen);
        joined[pos + nlen] = '\0';

        int32_t kind = 0;
#ifdef DT_UNKNOWN
        switch (ent->d_type) {
            case DT_UNKNOWN: kind = 0; break;
            case DT_REG: kind = 1; break;
            case DT_DIR: kind = 2; break;
            case DT_LNK: kind = 3; break;
            default: kind = 4; break;
        }
#endif
        double row = pyib_list_new();
        pyib_list_append(row, pyib_str_new(ent->d_name, (int32_t)nlen), PYIB_TAG_STRING);
        pyib_list_append(row, pyib_str_new(joined, (int32_t)(pos + nlen)), PYIB_TAG_STRING);
        pyib_list_append(row, (double)kind, PYIB_TAG_INT);
        pyib_list_append(row, (double)ent->d_ino, PYIB_TAG_INT);
        free(joined);
        pyib_list_append(out, row, PYIB_TAG_TUPLE);
    }
    closedir(dir);
    return out;
}

typedef struct {
    const char *name;
    int32_t value;
} NamedI32Const;

static const NamedI32Const pyib_fcntl_const_table[] = {
#ifdef FD_CLOEXEC
    {"FD_CLOEXEC", (int32_t)FD_CLOEXEC},
#endif
#ifdef F_DUPFD
    {"F_DUPFD", (int32_t)F_DUPFD},
#endif
#ifdef F_DUPFD_CLOEXEC
    {"F_DUPFD_CLOEXEC", (int32_t)F_DUPFD_CLOEXEC},
#endif
#ifdef F_GETFD
    {"F_GETFD", (int32_t)F_GETFD},
#endif
#ifdef F_SETFD
    {"F_SETFD", (int32_t)F_SETFD},
#endif
#ifdef F_GETFL
    {"F_GETFL", (int32_t)F_GETFL},
#endif
#ifdef F_SETFL
    {"F_SETFL", (int32_t)F_SETFL},
#endif
#ifdef F_GETLK
    {"F_GETLK", (int32_t)F_GETLK},
#endif
#ifdef F_SETLK
    {"F_SETLK", (int32_t)F_SETLK},
#endif
#ifdef F_SETLKW
    {"F_SETLKW", (int32_t)F_SETLKW},
#endif
#ifdef F_RDLCK
    {"F_RDLCK", (int32_t)F_RDLCK},
#endif
#ifdef F_WRLCK
    {"F_WRLCK", (int32_t)F_WRLCK},
#endif
#ifdef F_UNLCK
    {"F_UNLCK", (int32_t)F_UNLCK},
#endif
#ifdef F_GETOWN
    {"F_GETOWN", (int32_t)F_GETOWN},
#endif
#ifdef F_SETOWN
    {"F_SETOWN", (int32_t)F_SETOWN},
#endif
#ifdef LOCK_SH
    {"LOCK_SH", (int32_t)LOCK_SH},
#endif
#ifdef LOCK_EX
    {"LOCK_EX", (int32_t)LOCK_EX},
#endif
#ifdef LOCK_NB
    {"LOCK_NB", (int32_t)LOCK_NB},
#endif
#ifdef LOCK_UN
    {"LOCK_UN", (int32_t)LOCK_UN},
#endif
#ifdef FIONREAD
    {"FIONREAD", (int32_t)FIONREAD},
#endif
#ifdef FIONBIO
    {"FIONBIO", (int32_t)FIONBIO},
#endif
#ifdef TIOCGWINSZ
    {"TIOCGWINSZ", (int32_t)TIOCGWINSZ},
#endif
    {NULL, 0},
};

int32_t pyib_fcntl_const(const char *name, int32_t *found) {
    for (const NamedI32Const *p = pyib_fcntl_const_table; p->name != NULL; p++) {
        if (strcmp(p->name, name) == 0) {
            *found = 1;
            return p->value;
        }
    }
    *found = 0;
    return 0;
}

int32_t pyib_fcntl_int(int32_t fd, int32_t cmd, int32_t arg, int32_t *out_errno) {
    *out_errno = 0;
    int r = fcntl(fd, cmd, arg);
    if (r == -1) {
        *out_errno = errno;
        return -1;
    }
    return (int32_t)r;
}

int32_t pyib_ioctl_int(int32_t fd, double req, int32_t arg, int32_t *out_errno) {
    *out_errno = 0;
    unsigned long code = (unsigned long)(int64_t)req;
    int r = ioctl(fd, code, arg);
    if (r == -1) {
        *out_errno = errno;
        return -1;
    }
    return (int32_t)r;
}

double pyib_fcntl_buf(int32_t fd, double req, double buf_id, int32_t buf_tag,
                      int32_t is_ioctl, int32_t mutate_flag,
                      int32_t *out_errno, int32_t *out_tag) {
    *out_errno = 0;
    if (buf_tag == PYIB_TAG_INT || buf_tag == PYIB_TAG_BOOL || buf_tag == PYIB_TAG_FLOAT) {
        int32_t rc = is_ioctl ? pyib_ioctl_int(fd, req, (int32_t)buf_id, out_errno)
                              : pyib_fcntl_int(fd, (int32_t)req, (int32_t)buf_id, out_errno);
        *out_tag = PYIB_TAG_INT;
        return (double)rc;
    }
    *out_tag = PYIB_TAG_BYTES;
    double src = buf_id;
    if (buf_tag == PYIB_TAG_MEMORYVIEW) {
        int32_t status = 0;
        double msg = 0.0;
        src = pyib_mv_copy_list(buf_id, &status, &msg);
        if (status != 0) {
            *out_errno = EINVAL;
            return 0.0;
        }
    } else if (buf_tag != PYIB_TAG_BYTES && buf_tag != PYIB_TAG_BYTEARRAY) {
        *out_errno = EINVAL;
        return 0.0;
    }
    int32_t idx = pyib_list_index(src);
    int32_t len = pyib_list_lengths[idx];
    unsigned char *raw = (unsigned char *)malloc((size_t)(len > 0 ? len : 1));
    if (!raw) {
        fprintf(stderr, "pyib: out of memory in fcntl\n");
        exit(1);
    }
    for (int32_t i = 0; i < len; i++) {
        raw[i] = (unsigned char)((int64_t)pyib_list_value_ptrs[idx][i] & 0xFF);
    }
    int rc;
    if (is_ioctl) {
        unsigned long code = (unsigned long)(int64_t)req;
        rc = ioctl(fd, code, raw);
    } else {
        rc = fcntl(fd, (int)req, raw);
    }
    if (rc == -1) {
        *out_errno = errno;
        free(raw);
        return 0.0;
    }
    if (is_ioctl && mutate_flag && buf_tag == PYIB_TAG_BYTEARRAY) {
        for (int32_t i = 0; i < len; i++) {
            pyib_list_value_ptrs[idx][i] = (double)raw[i];
            pyib_list_tag_ptrs[idx][i] = PYIB_TAG_INT;
        }
        free(raw);
        *out_tag = PYIB_TAG_INT;
        return (double)rc;
    }
    double out = pyib_list_new_reserved(len);
    for (int32_t i = 0; i < len; i++) {
        pyib_list_append(out, (double)raw[i], PYIB_TAG_INT);
    }
    free(raw);
    *out_tag = PYIB_TAG_BYTES;
    return out;
}

int32_t pyib_fcntl_flock(int32_t fd, int32_t op, int32_t *out_errno) {
    *out_errno = 0;
    if (flock(fd, op) == -1) {
        *out_errno = errno;
        return -1;
    }
    return 0;
}

int32_t pyib_fcntl_lockf(int32_t fd, int32_t cmd, double length, double start,
                         int32_t whence, int32_t *out_errno) {
    *out_errno = 0;
    struct flock fl;
    memset(&fl, 0, sizeof(fl));
    if (cmd == LOCK_UN) {
        fl.l_type = F_UNLCK;
    } else if (cmd & LOCK_SH) {
        fl.l_type = F_RDLCK;
    } else if (cmd & LOCK_EX) {
        fl.l_type = F_WRLCK;
    } else {
        *out_errno = EINVAL;
        return -1;
    }
    fl.l_len = (off_t)length;
    fl.l_start = (off_t)start;
    fl.l_whence = (short)whence;
    int fcmd = (cmd & LOCK_NB) ? F_SETLK : F_SETLKW;
    if (fcntl(fd, fcmd, &fl) == -1) {
        *out_errno = errno;
        return -1;
    }
    return 0;
}

static const NamedI32Const pyib_signal_const_table[] = {
    {"SIG_DFL", 0},
    {"SIG_IGN", 1},
#ifdef NSIG
    {"NSIG", (int32_t)NSIG},
#endif
#ifdef SIGHUP
    {"SIGHUP", (int32_t)SIGHUP},
#endif
#ifdef SIGINT
    {"SIGINT", (int32_t)SIGINT},
#endif
#ifdef SIGQUIT
    {"SIGQUIT", (int32_t)SIGQUIT},
#endif
#ifdef SIGILL
    {"SIGILL", (int32_t)SIGILL},
#endif
#ifdef SIGTRAP
    {"SIGTRAP", (int32_t)SIGTRAP},
#endif
#ifdef SIGABRT
    {"SIGABRT", (int32_t)SIGABRT},
#endif
#ifdef SIGBUS
    {"SIGBUS", (int32_t)SIGBUS},
#endif
#ifdef SIGFPE
    {"SIGFPE", (int32_t)SIGFPE},
#endif
#ifdef SIGKILL
    {"SIGKILL", (int32_t)SIGKILL},
#endif
#ifdef SIGUSR1
    {"SIGUSR1", (int32_t)SIGUSR1},
#endif
#ifdef SIGSEGV
    {"SIGSEGV", (int32_t)SIGSEGV},
#endif
#ifdef SIGUSR2
    {"SIGUSR2", (int32_t)SIGUSR2},
#endif
#ifdef SIGPIPE
    {"SIGPIPE", (int32_t)SIGPIPE},
#endif
#ifdef SIGALRM
    {"SIGALRM", (int32_t)SIGALRM},
#endif
#ifdef SIGTERM
    {"SIGTERM", (int32_t)SIGTERM},
#endif
#ifdef SIGCHLD
    {"SIGCHLD", (int32_t)SIGCHLD},
#endif
#ifdef SIGCONT
    {"SIGCONT", (int32_t)SIGCONT},
#endif
#ifdef SIGSTOP
    {"SIGSTOP", (int32_t)SIGSTOP},
#endif
#ifdef SIGTSTP
    {"SIGTSTP", (int32_t)SIGTSTP},
#endif
#ifdef SIGTTIN
    {"SIGTTIN", (int32_t)SIGTTIN},
#endif
#ifdef SIGTTOU
    {"SIGTTOU", (int32_t)SIGTTOU},
#endif
#ifdef SIGURG
    {"SIGURG", (int32_t)SIGURG},
#endif
#ifdef SIGXCPU
    {"SIGXCPU", (int32_t)SIGXCPU},
#endif
#ifdef SIGXFSZ
    {"SIGXFSZ", (int32_t)SIGXFSZ},
#endif
#ifdef SIGVTALRM
    {"SIGVTALRM", (int32_t)SIGVTALRM},
#endif
#ifdef SIGPROF
    {"SIGPROF", (int32_t)SIGPROF},
#endif
#ifdef SIGWINCH
    {"SIGWINCH", (int32_t)SIGWINCH},
#endif
#ifdef SIGIO
    {"SIGIO", (int32_t)SIGIO},
#endif
#ifdef SIGSYS
    {"SIGSYS", (int32_t)SIGSYS},
#endif
#ifdef SIGPWR
    {"SIGPWR", (int32_t)SIGPWR},
#endif
    {NULL, 0},
};

int32_t pyib_signal_const(const char *name, int32_t *found) {
    for (const NamedI32Const *p = pyib_signal_const_table; p->name != NULL; p++) {
        if (strcmp(p->name, name) == 0) {
            *found = 1;
            return p->value;
        }
    }
    *found = 0;
    return 0;
}

static int32_t sig_handler_kind(void (*handler)(int)) {
    if (handler == SIG_DFL) return 0;
    if (handler == SIG_IGN) return 1;
    return 2;
}

int32_t pyib_signal_getsignal(int32_t sig, int32_t *out_errno, int32_t *out_kind) {
    *out_errno = 0;
    *out_kind = 2;
    struct sigaction sa;
    if (sigaction(sig, NULL, &sa) != 0) {
        *out_errno = errno;
        return -1;
    }
    *out_kind = sig_handler_kind(sa.sa_handler);
    return 0;
}

int32_t pyib_signal_set_simple(int32_t sig, int32_t handler_code,
                               int32_t *out_errno, int32_t *out_prev_kind) {
    *out_errno = 0;
    *out_prev_kind = 2;
    if (handler_code != 0 && handler_code != 1) {
        *out_errno = EINVAL;
        return -1;
    }
    struct sigaction sa, old;
    memset(&sa, 0, sizeof(sa));
    sa.sa_handler = (handler_code == 0) ? SIG_DFL : SIG_IGN;
    sigemptyset(&sa.sa_mask);
    if (sigaction(sig, &sa, &old) != 0) {
        *out_errno = errno;
        return -1;
    }
    *out_prev_kind = sig_handler_kind(old.sa_handler);
    return 0;
}

int32_t pyib_signal_raise(int32_t sig, int32_t *out_errno) {
    *out_errno = 0;
    if (raise(sig) != 0) {
        *out_errno = errno;
        return -1;
    }
    return 0;
}

int32_t pyib_signal_alarm(int32_t seconds) {
    return (int32_t)alarm((unsigned int)(seconds > 0 ? seconds : 0));
}

int32_t pyib_signal_pause(void) {
    return (int32_t)pause();
}

double pyib_signal_strsignal(int32_t sig, int32_t *found) {
    const char *text = strsignal(sig);
    if (!text) {
        *found = 0;
        return 0.0;
    }
    *found = 1;
    return pyib_str_new(text, (int32_t)strlen(text));
}

double pyib_signal_valid_signals(void) {
    double set_id = pyib_set_new();
    for (const NamedI32Const *p = pyib_signal_const_table; p->name != NULL; p++) {
        if (strcmp(p->name, "SIG_DFL") == 0 ||
            strcmp(p->name, "SIG_IGN") == 0 ||
            strcmp(p->name, "NSIG") == 0) {
            continue;
        }
        pyib_set_add(set_id, (double)p->value, PYIB_TAG_INT);
    }
    return set_id;
}

typedef struct {
    unsigned char *ptr;
    size_t len;
    int32_t prot;
    int32_t flags;
    int32_t fd;
    int32_t closed;
} MmapSlot;

static MmapSlot *pyib_mmap_slots = NULL;
static int32_t pyib_mmap_slot_count = 0;
static int32_t pyib_mmap_slot_cap = 0;

static MmapSlot *mmap_get_open(int32_t id, int32_t *out_errno) {
    if (id < 0 || id >= pyib_mmap_slot_count || pyib_mmap_slots[id].closed || !pyib_mmap_slots[id].ptr) {
        *out_errno = EBADF;
        return NULL;
    }
    return &pyib_mmap_slots[id];
}

static unsigned char *mmap_copy_input_bytes(double data_id, int32_t data_tag,
                                            int32_t *out_len, int32_t *out_errno) {
    double src = data_id;
    if (data_tag == PYIB_TAG_MEMORYVIEW) {
        int32_t status = 0;
        double msg = 0.0;
        src = pyib_mv_copy_list(data_id, &status, &msg);
        if (status != 0) {
            *out_errno = EINVAL;
            return NULL;
        }
    } else if (data_tag != PYIB_TAG_BYTES && data_tag != PYIB_TAG_BYTEARRAY) {
        *out_errno = EINVAL;
        return NULL;
    }
    int32_t idx = pyib_list_index(src);
    int32_t len = pyib_list_lengths[idx];
    *out_len = len;
    if (len == 0) {
        return NULL;
    }
    unsigned char *buf = (unsigned char *)malloc((size_t)len);
    if (!buf) {
        fprintf(stderr, "pyib: out of memory in mmap\n");
        exit(1);
    }
    for (int32_t i = 0; i < len; i++) {
        buf[i] = (unsigned char)((int64_t)pyib_list_value_ptrs[idx][i] & 0xFF);
    }
    return buf;
}

int32_t pyib_mmap_const(const char *name, int32_t *found) {
    long pg = sysconf(_SC_PAGESIZE);
    int32_t pagesize = (pg > 0) ? (int32_t)pg : 4096;
    static const struct {
        const char *name;
        int32_t value;
    } table[] = {
#ifdef PROT_READ
        {"PROT_READ", (int32_t)PROT_READ},
#endif
#ifdef PROT_WRITE
        {"PROT_WRITE", (int32_t)PROT_WRITE},
#endif
#ifdef PROT_EXEC
        {"PROT_EXEC", (int32_t)PROT_EXEC},
#endif
#ifdef PROT_NONE
        {"PROT_NONE", (int32_t)PROT_NONE},
#endif
#ifdef MAP_SHARED
        {"MAP_SHARED", (int32_t)MAP_SHARED},
#endif
#ifdef MAP_PRIVATE
        {"MAP_PRIVATE", (int32_t)MAP_PRIVATE},
#endif
#ifdef MAP_ANONYMOUS
        {"MAP_ANONYMOUS", (int32_t)MAP_ANONYMOUS},
#elif defined(MAP_ANON)
        {"MAP_ANONYMOUS", (int32_t)MAP_ANON},
#endif
#ifdef MAP_ANON
        {"MAP_ANON", (int32_t)MAP_ANON},
#elif defined(MAP_ANONYMOUS)
        {"MAP_ANON", (int32_t)MAP_ANONYMOUS},
#endif
#ifdef MAP_POPULATE
        {"MAP_POPULATE", (int32_t)MAP_POPULATE},
#endif
        {"ACCESS_DEFAULT", 0},
        {"ACCESS_READ", 1},
        {"ACCESS_WRITE", 2},
        {"ACCESS_COPY", 3},
        {NULL, 0},
    };
    if (strcmp(name, "PAGESIZE") == 0 || strcmp(name, "ALLOCATIONGRANULARITY") == 0) {
        *found = 1;
        return pagesize;
    }
    for (int i = 0; table[i].name != NULL; i++) {
        if (strcmp(table[i].name, name) == 0) {
            *found = 1;
            return table[i].value;
        }
    }
    *found = 0;
    return 0;
}

int32_t pyib_mmap_open(int32_t fileno, double length, int32_t flags, int32_t prot,
                       int32_t access, double offset, int32_t *out_errno) {
    *out_errno = 0;
    if (length < 0.0 || offset < 0.0) {
        *out_errno = EINVAL;
        return -1;
    }
    if (access == 1) {
        flags = MAP_SHARED;
        prot = PROT_READ;
    } else if (access == 2) {
        flags = MAP_SHARED;
        prot = PROT_READ | PROT_WRITE;
    } else if (access == 3) {
        flags = MAP_PRIVATE;
        prot = PROT_READ | PROT_WRITE;
    } else if (access != 0) {
        *out_errno = EINVAL;
        return -1;
    }
    int fd = (fileno == -1) ? -1 : fileno;
    off_t off = (off_t)offset;
    size_t len = (size_t)length;
    if (fd == -1) {
#ifdef MAP_ANONYMOUS
        flags |= MAP_ANONYMOUS;
#else
        flags |= MAP_ANON;
#endif
        if (len == 0) {
            *out_errno = EINVAL;
            return -1;
        }
    } else if (len == 0) {
        struct stat st;
        if (fstat(fd, &st) != 0) {
            *out_errno = errno;
            return -1;
        }
        if (st.st_size <= off) {
            *out_errno = EINVAL;
            return -1;
        }
        len = (size_t)(st.st_size - off);
    }
    void *ptr = mmap(NULL, len, prot, flags, fd, off);
    if (ptr == MAP_FAILED) {
        *out_errno = errno;
        return -1;
    }
    int32_t slot = -1;
    for (int32_t i = 0; i < pyib_mmap_slot_count; i++) {
        if (pyib_mmap_slots[i].closed) {
            slot = i;
            break;
        }
    }
    if (slot < 0) {
        if (pyib_mmap_slot_count == pyib_mmap_slot_cap) {
            int32_t next_cap = pyib_mmap_slot_cap ? pyib_mmap_slot_cap * 2 : 16;
            MmapSlot *grown = (MmapSlot *)realloc(pyib_mmap_slots, (size_t)next_cap * sizeof(MmapSlot));
            if (!grown) {
                munmap(ptr, len);
                fprintf(stderr, "pyib: out of memory in mmap\n");
                exit(1);
            }
            pyib_mmap_slots = grown;
            pyib_mmap_slot_cap = next_cap;
        }
        slot = pyib_mmap_slot_count++;
    }
    pyib_mmap_slots[slot].ptr = (unsigned char *)ptr;
    pyib_mmap_slots[slot].len = len;
    pyib_mmap_slots[slot].prot = prot;
    pyib_mmap_slots[slot].flags = flags;
    pyib_mmap_slots[slot].fd = fd;
    pyib_mmap_slots[slot].closed = 0;
    return slot;
}

int32_t pyib_mmap_close(int32_t id, int32_t *out_errno) {
    *out_errno = 0;
    if (id < 0 || id >= pyib_mmap_slot_count) {
        *out_errno = EBADF;
        return -1;
    }
    MmapSlot *s = &pyib_mmap_slots[id];
    if (s->closed) {
        return 0;
    }
    int rc = 0;
    if (s->ptr && munmap(s->ptr, s->len) != 0) {
        *out_errno = errno;
        rc = -1;
    }
    s->ptr = NULL;
    s->len = 0;
    s->fd = -1;
    s->closed = 1;
    return rc;
}

int32_t pyib_mmap_is_closed(int32_t id) {
    if (id < 0 || id >= pyib_mmap_slot_count || pyib_mmap_slots[id].closed) {
        return 1;
    }
    return 0;
}

double pyib_mmap_len(int32_t id) {
    if (id < 0 || id >= pyib_mmap_slot_count || pyib_mmap_slots[id].closed) {
        return -1.0;
    }
    return (double)pyib_mmap_slots[id].len;
}

double pyib_mmap_size(int32_t id, int32_t *out_errno) {
    *out_errno = 0;
    MmapSlot *s = mmap_get_open(id, out_errno);
    if (!s) return -1.0;
    if (s->fd >= 0) {
        struct stat st;
        if (fstat(s->fd, &st) != 0) {
            *out_errno = errno;
            return -1.0;
        }
        return (double)st.st_size;
    }
    return (double)s->len;
}

double pyib_mmap_read(int32_t id, double offset, double n, int32_t *out_errno) {
    *out_errno = 0;
    MmapSlot *s = mmap_get_open(id, out_errno);
    if (!s) return 0.0;
    int64_t off = (int64_t)offset;
    if (off < 0) off = 0;
    if ((size_t)off >= s->len) {
        return pyib_list_new();
    }
    size_t avail = s->len - (size_t)off;
    size_t take = (n < 0.0 || (size_t)n > avail) ? avail : (size_t)n;
    double out = pyib_list_new_reserved((int32_t)take);
    for (size_t i = 0; i < take; i++) {
        pyib_list_append(out, (double)s->ptr[(size_t)off + i], PYIB_TAG_INT);
    }
    return out;
}

int32_t pyib_mmap_write(int32_t id, double offset, double data_id, int32_t data_tag,
                        int32_t *out_errno) {
    *out_errno = 0;
    MmapSlot *s = mmap_get_open(id, out_errno);
    if (!s) return -1;
    if (!(s->prot & PROT_WRITE)) {
        *out_errno = EACCES;
        return -1;
    }
    int32_t len = 0;
    unsigned char *buf = mmap_copy_input_bytes(data_id, data_tag, &len, out_errno);
    if (*out_errno != 0) {
        free(buf);
        return -1;
    }
    int64_t off = (int64_t)offset;
    if (off < 0 || (size_t)off + (size_t)len > s->len) {
        free(buf);
        *out_errno = EINVAL;
        return -1;
    }
    if (len > 0) {
        memcpy(s->ptr + (size_t)off, buf, (size_t)len);
    }
    free(buf);
    return len;
}

int32_t pyib_mmap_get_byte(int32_t id, double index, int32_t *out_errno) {
    *out_errno = 0;
    MmapSlot *s = mmap_get_open(id, out_errno);
    if (!s) return -1;
    int64_t idx = (int64_t)index;
    if (idx < 0) idx += (int64_t)s->len;
    if (idx < 0 || (size_t)idx >= s->len) {
        *out_errno = ERANGE;
        return -1;
    }
    return (int32_t)s->ptr[idx];
}

int32_t pyib_mmap_set_byte(int32_t id, double index, int32_t value, int32_t *out_errno) {
    *out_errno = 0;
    MmapSlot *s = mmap_get_open(id, out_errno);
    if (!s) return -1;
    if (!(s->prot & PROT_WRITE)) {
        *out_errno = EACCES;
        return -1;
    }
    int64_t idx = (int64_t)index;
    if (idx < 0) idx += (int64_t)s->len;
    if (idx < 0 || (size_t)idx >= s->len || value < 0 || value > 255) {
        *out_errno = ERANGE;
        return -1;
    }
    s->ptr[idx] = (unsigned char)value;
    return 0;
}

int32_t pyib_mmap_move(int32_t id, double dest, double src, double count, int32_t *out_errno) {
    *out_errno = 0;
    MmapSlot *s = mmap_get_open(id, out_errno);
    if (!s) return -1;
    if (!(s->prot & PROT_WRITE)) {
        *out_errno = EACCES;
        return -1;
    }
    int64_t d = (int64_t)dest;
    int64_t p = (int64_t)src;
    int64_t n = (int64_t)count;
    if (d < 0 || p < 0 || n < 0 || (size_t)d + (size_t)n > s->len || (size_t)p + (size_t)n > s->len) {
        *out_errno = EINVAL;
        return -1;
    }
    if (n > 0) {
        memmove(s->ptr + (size_t)d, s->ptr + (size_t)p, (size_t)n);
    }
    return 0;
}

double pyib_mmap_find(int32_t id, double needle_id, int32_t needle_tag,
                      double start, double end, int32_t reverse, int32_t *out_errno) {
    *out_errno = 0;
    MmapSlot *s = mmap_get_open(id, out_errno);
    if (!s) return -1.0;
    int32_t nlen = 0;
    unsigned char *needle = mmap_copy_input_bytes(needle_id, needle_tag, &nlen, out_errno);
    if (*out_errno != 0) {
        free(needle);
        return -1.0;
    }
    int64_t lo = (int64_t)start;
    int64_t hi = (end < 0.0) ? (int64_t)s->len : (int64_t)end;
    if (lo < 0) lo += (int64_t)s->len;
    if (lo < 0) lo = 0;
    if (hi < 0) hi += (int64_t)s->len;
    if (hi > (int64_t)s->len) hi = (int64_t)s->len;
    if (hi < lo) {
        free(needle);
        return -1.0;
    }
    if (nlen == 0) {
        free(needle);
        return reverse ? (double)hi : (double)lo;
    }
    if (hi - lo < (int64_t)nlen) {
        free(needle);
        return -1.0;
    }
    int64_t last = hi - (int64_t)nlen;
    if (!reverse) {
        for (int64_t i = lo; i <= last; i++) {
            if (memcmp(s->ptr + i, needle, (size_t)nlen) == 0) {
                free(needle);
                return (double)i;
            }
        }
    } else {
        for (int64_t i = last; i >= lo; i--) {
            if (memcmp(s->ptr + i, needle, (size_t)nlen) == 0) {
                free(needle);
                return (double)i;
            }
        }
    }
    free(needle);
    return -1.0;
}

int32_t pyib_mmap_flush(int32_t id, double offset, double size, int32_t *out_errno) {
    *out_errno = 0;
    MmapSlot *s = mmap_get_open(id, out_errno);
    if (!s) return -1;
    size_t off = (offset < 0.0) ? 0 : (size_t)offset;
    size_t len = (size < 0.0) ? (off <= s->len ? s->len - off : 0) : (size_t)size;
    if (off + len > s->len) {
        *out_errno = EINVAL;
        return -1;
    }
    if (len == 0) {
        return 0;
    }
    long pg = sysconf(_SC_PAGESIZE);
    size_t pagesize = (pg > 0) ? (size_t)pg : 4096;
    size_t aligned = off & ~(pagesize - 1);
    size_t adj_len = len + (off - aligned);
    if (msync(s->ptr + aligned, adj_len, MS_SYNC) != 0) {
        *out_errno = errno;
        return -1;
    }
    return 0;
}

int32_t pyib_mmap_resize(int32_t id, double newsize, int32_t *out_errno) {
    *out_errno = 0;
    MmapSlot *s = mmap_get_open(id, out_errno);
    if (!s) return -1;
    if (!(s->prot & PROT_WRITE)) {
        *out_errno = EACCES;
        return -1;
    }
    if (newsize <= 0.0) {
        *out_errno = EINVAL;
        return -1;
    }
#ifdef __linux__
    size_t nsz = (size_t)newsize;
    if (s->fd >= 0 && ftruncate(s->fd, (off_t)nsz) != 0) {
        *out_errno = errno;
        return -1;
    }
    void *moved = mremap(s->ptr, s->len, nsz, MREMAP_MAYMOVE);
    if (moved == MAP_FAILED) {
        *out_errno = errno;
        return -1;
    }
    s->ptr = (unsigned char *)moved;
    s->len = nsz;
    return 0;
#else
    (void)newsize;
    *out_errno = ENOSYS;
    return -1;
#endif
}

double pyib_posix_urandom(double n_f) {
    int64_t n = (int64_t)n_f;
    double tup = pyib_list_new_reserved(2);
    if (n < 0) {
        const char *msg = "negative argument not allowed";
        pyib_list_append(tup, 0.0, PYIB_TAG_NONE);
        pyib_list_append(tup, pyib_str_new(msg, (int32_t)strlen(msg)), PYIB_TAG_STRING);
        return tup;
    }
    double out = pyib_list_new_reserved((int32_t)(n > 0x7fffffffLL ? 0 : n));
    if (n == 0) {
        pyib_list_append(tup, out, PYIB_TAG_BYTES);
        pyib_list_append(tup, 0.0, PYIB_TAG_NONE);
        return tup;
    }
    unsigned char *buf = (unsigned char *)malloc((size_t)n);
    if (!buf) {
        const char *msg = "out of memory";
        pyib_list_append(tup, 0.0, PYIB_TAG_NONE);
        pyib_list_append(tup, pyib_str_new(msg, (int32_t)strlen(msg)), PYIB_TAG_STRING);
        return tup;
    }
    int fd = open("/dev/urandom", O_RDONLY);
    if (fd < 0) {
        const char *msg = strerror(errno);
        free(buf);
        pyib_list_append(tup, 0.0, PYIB_TAG_NONE);
        pyib_list_append(tup, pyib_str_new(msg, (int32_t)strlen(msg)), PYIB_TAG_STRING);
        return tup;
    }
    size_t got = 0;
    while (got < (size_t)n) {
        ssize_t r = read(fd, buf + got, (size_t)n - got);
        if (r < 0) {
            if (errno == EINTR) continue;
            const char *msg = strerror(errno);
            close(fd);
            free(buf);
            pyib_list_append(tup, 0.0, PYIB_TAG_NONE);
            pyib_list_append(tup, pyib_str_new(msg, (int32_t)strlen(msg)), PYIB_TAG_STRING);
            return tup;
        }
        if (r == 0) break;
        got += (size_t)r;
    }
    close(fd);
    for (size_t i = 0; i < got; i++) {
        pyib_list_append(out, (double)buf[i], PYIB_TAG_INT);
    }
    free(buf);
    pyib_list_append(tup, out, PYIB_TAG_BYTES);
    pyib_list_append(tup, 0.0, PYIB_TAG_NONE);
    return tup;
}

