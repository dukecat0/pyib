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
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/times.h>
#include <sys/utsname.h>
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
