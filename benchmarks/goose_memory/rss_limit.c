/* Linux RSS-budget monitor. Successful jobs must have final wait4 peak <= cap.
 * Polling may overshoot; report the actual peak and never call that a fit. */
#define _DEFAULT_SOURCE
#include <errno.h>
#include <inttypes.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <sys/resource.h>
#include <sys/wait.h>
#include <time.h>
#include <unistd.h>
static volatile sig_atomic_t target_pid;
static void stop(int sig) { if (target_pid > 0) { kill(-(pid_t)target_pid, SIGKILL); kill((pid_t)target_pid, SIGKILL); } _exit(128 + sig); }
static double now(void) {
    struct timespec t;
    clock_gettime(CLOCK_MONOTONIC, &t);
    return t.tv_sec * 1000.0 + t.tv_nsec / 1000000.0;
}
static long highwater(pid_t pid) {
    char path[80], line[256]; long kib = 0;
    snprintf(path, sizeof path, "/proc/%ld/status", (long)pid);
    FILE *file = fopen(path, "r");
    if (!file) return 0;
    while (fgets(line, sizeof line, file)) {
        if (sscanf(line, "VmHWM: %ld kB", &kib) == 1) break;
    }
    fclose(file);
    return kib;
}
int main(int argc, char **argv) {
    if (argc < 4) return 2;
    char *end;
    long limit = strtol(argv[1], &end, 10);
    if (*end || limit < 1) return 2;
    double timeout = strtod(argv[2], &end);
    if (*end || timeout <= 0) return 2;
    double start = now();
    pid_t child = fork();
    if (child < 0) { perror("fork"); return 2; }
    if (!child) {
        if (setpgid(0, 0)) { perror("setpgid"); _exit(126); }
        execvp(argv[3], &argv[3]);
        perror("execvp");
        _exit(127);
    }
    target_pid = child;
    signal(SIGINT, stop);
    signal(SIGTERM, stop);
    int status = 0, reason = 0;
    long observed = 0;
    struct rusage usage = {0};
    for (;;) {
        pid_t result = wait4(child, &status, WNOHANG, &usage);
        if (result == child) break;
        if (result < 0) { if (errno == EINTR) continue; perror("wait4"); return 2; }
        long rss = highwater(child);
        if (rss > observed) observed = rss;
        if (!reason && (rss > limit || now() - start > timeout * 1000.0)) {
            reason = rss > limit ? 1 : 2;
            if (kill(-child, SIGKILL)) kill(child, SIGKILL);
        }
        usleep(1000);
    }
    long peak = usage.ru_maxrss > observed ? usage.ru_maxrss : observed;
    if (!reason && peak > limit) reason = 1;
    int code = WIFEXITED(status) ? WEXITSTATUS(status) : -1;
    int sig = WIFSIGNALED(status) ? WTERMSIG(status) : 0;
    const char *outcome = reason == 1 ? "rss_budget" : reason == 2 ? "timeout" : (code || sig) ? "exit_error" : "ok";
    fprintf(stderr, "PYIB_RSS_RESULT {\"status\":\"%s\",\"wall_ms\":%.6f,\"peak_rss_kib\":%ld,\"limit_kib\":%ld,\"exit_code\":%d,\"signal\":%d,\"poll_us\":1000}\n", outcome, now()-start, peak, limit, code, sig);
    return 0;
}
