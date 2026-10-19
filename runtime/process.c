/* The process itself: `time.time()` and `sys.argv`.
 *
 * Both answer with a fact about the process's own start: the wall clock, and
 * the argument vector. The runtime keeps them, so the emitter never has to name
 * a `char **` -- `main` stores the real `argc`/`argv` into the two globals the
 * header declares and the generated module reads as externs, and these two
 * functions are the only thing that touches them.
 *
 * `pyib_sys_argv` rebuilds the list on every read rather than caching one, so
 * the collector never has to be told about it as a root. That diverges from
 * CPython only for a program that mutates `sys.argv` and reads it again, which
 * no benchmark does.
 */

#include "pyib_rt.h"

#include <string.h>
#include <stdio.h>
#include <stdlib.h>
#include <time.h>

int32_t pyib_argc = 0;
char **pyib_argv = NULL;

double pyib_time_time(void) {
    struct timespec ts;
    clock_gettime(CLOCK_REALTIME, &ts);
    return (double)ts.tv_sec + (double)ts.tv_nsec * 1e-9;
}

double pyib_time_monotonic(void) {
    struct timespec ts;
    if (clock_gettime(CLOCK_MONOTONIC, &ts) != 0) {
        fprintf(stderr, "pyib: cannot read the monotonic clock\n");
        exit(1);
    }
    return (double)ts.tv_sec + (double)ts.tv_nsec * 1e-9;
}

double pyib_sys_argv(void) {
    double list = pyib_list_new();
    for (int32_t i = 0; i < pyib_argc; i++) {
        pyib_list_append(list, pyib_str_new(pyib_argv[i], (int32_t)strlen(pyib_argv[i])),
                         PYIB_TAG_STRING);
    }
    return list;
}
