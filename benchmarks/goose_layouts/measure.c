/* Isolate the target's peak RSS from the Python orchestrator's address space.
 * A small native parent forks/execs the target and reports wait4 accounting. */
#define _DEFAULT_SOURCE
#include <stdio.h>
#include <stdlib.h>
#include <sys/resource.h>
#include <sys/wait.h>
#include <time.h>
#include <unistd.h>
static double now(void) {
    struct timespec t;
    clock_gettime(CLOCK_MONOTONIC, &t);
    return t.tv_sec * 1000.0 + t.tv_nsec / 1000000.0;
}
int main(int argc, char **argv) {
    if (argc != 2) return 2;
    double start = now();
    pid_t child = fork();
    if (child < 0) { perror("fork"); return 2; }
    if (!child) { execl(argv[1], argv[1], (char *)NULL); perror("exec"); _exit(127); }
    int status;
    struct rusage usage;
    if (wait4(child, &status, 0, &usage) < 0) { perror("wait4"); return 2; }
    fprintf(stderr, "{\"wall_ms\":%.6f,\"peak_rss_kib\":%ld}\n", now() - start, usage.ru_maxrss);
    return WIFEXITED(status) ? WEXITSTATUS(status) : 128 + WTERMSIG(status);
}
