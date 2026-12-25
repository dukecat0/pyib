/* OS-level sandbox for `pyib --safe` / `PYIB_SAFE=1`.
 *
 * Wave 1: Linux seccomp-bpf no-network mode (x86_64 and aarch64).
 * Wave 2: Optional `--no-exec` (blocks execve/execveat/fork/vfork/clone/clone3)
 *         and optional Linux Landlock filesystem allowlist (`--allow-read` /
 *         `--allow-write`).
 *
 * Installed in generated `main` after runtime initialization and immediately
 * before any Python module body executes. Because the filters are enforced by
 * the kernel, neither user code nor linked C extensions (`PYIB_CAPI_MODULES`)
 * can bypass them once enabled.
 *
 * Fail-closed: unsupported platforms, unsupported architectures, missing kernel
 * support, nonexistent allowlisted paths, or kernel errors print a diagnostic
 * to stderr and terminate with exit status 1.
 */

#if defined(__linux__) && !defined(_GNU_SOURCE)
#define _GNU_SOURCE
#endif

#include "pyib_rt.h"

#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

#if defined(__linux__) && (defined(__x86_64__) || defined(__aarch64__))

#include <errno.h>
#include <fcntl.h>
#include <linux/audit.h>
#include <linux/filter.h>
#include <linux/seccomp.h>
#include <stddef.h>
#include <string.h>
#include <sys/prctl.h>
#include <sys/stat.h>
#include <sys/syscall.h>
#include <unistd.h>

#if defined(__x86_64__)
#define PYIB_AUDIT_ARCH AUDIT_ARCH_X86_64
#elif defined(__aarch64__)
#define PYIB_AUDIT_ARCH AUDIT_ARCH_AARCH64
#endif

#ifndef __X32_SYSCALL_BIT
#define __X32_SYSCALL_BIT 0x40000000u
#endif

/* Minimal Landlock UAPI definitions so compilation works cleanly even with
 * older Linux header packages while dynamically probing the running kernel ABI. */
#ifndef SYS_landlock_create_ruleset
#define SYS_landlock_create_ruleset 444
#endif
#ifndef SYS_landlock_add_rule
#define SYS_landlock_add_rule 445
#endif
#ifndef SYS_landlock_restrict_self
#define SYS_landlock_restrict_self 446
#endif

#define PYIB_LANDLOCK_CREATE_RULESET_VERSION (1U << 0)
#define PYIB_LANDLOCK_RULE_PATH_BENEATH 1

#define PYIB_LL_EXECUTE     (1ULL << 0)
#define PYIB_LL_WRITE_FILE  (1ULL << 1)
#define PYIB_LL_READ_FILE   (1ULL << 2)
#define PYIB_LL_READ_DIR    (1ULL << 3)
#define PYIB_LL_REMOVE_DIR  (1ULL << 4)
#define PYIB_LL_REMOVE_FILE (1ULL << 5)
#define PYIB_LL_MAKE_CHAR   (1ULL << 6)
#define PYIB_LL_MAKE_DIR    (1ULL << 7)
#define PYIB_LL_MAKE_REG    (1ULL << 8)
#define PYIB_LL_MAKE_SOCK   (1ULL << 9)
#define PYIB_LL_MAKE_FIFO   (1ULL << 10)
#define PYIB_LL_MAKE_BLOCK  (1ULL << 11)
#define PYIB_LL_MAKE_SYM    (1ULL << 12)
#define PYIB_LL_REFER       (1ULL << 13) /* ABI v2+ */
#define PYIB_LL_TRUNCATE    (1ULL << 14) /* ABI v3+ */

struct pyib_landlock_ruleset_attr {
    uint64_t handled_access_fs;
};

struct pyib_landlock_path_beneath_attr {
    uint64_t allowed_access;
    int32_t parent_fd;
} __attribute__((packed));

static void add_landlock_path(int ruleset_fd, const char *path,
                              uint64_t dir_rights, uint64_t file_rights) {
    if (!path || path[0] == '\0') {
        fprintf(stderr, "pyib: safe mode failed: empty Landlock allowlist path\n");
        exit(1);
    }
    int fd = open(path, O_PATH | O_CLOEXEC);
    if (fd < 0) {
        fprintf(stderr, "pyib: safe mode failed: open(%s) for Landlock: %s\n",
                path, strerror(errno));
        exit(1);
    }
    struct stat st;
    if (fstat(fd, &st) != 0) {
        int saved = errno;
        close(fd);
        fprintf(stderr, "pyib: safe mode failed: fstat(%s) for Landlock: %s\n",
                path, strerror(saved));
        exit(1);
    }
    struct pyib_landlock_path_beneath_attr rule = {
        .allowed_access = S_ISDIR(st.st_mode) ? dir_rights : file_rights,
        .parent_fd = fd,
    };
    if (syscall(SYS_landlock_add_rule, ruleset_fd, PYIB_LANDLOCK_RULE_PATH_BENEATH,
                &rule, 0) != 0) {
        int saved = errno;
        close(fd);
        fprintf(stderr, "pyib: safe mode failed: landlock_add_rule(%s): %s\n",
                path, strerror(saved));
        exit(1);
    }
    close(fd);
}

static void install_landlock(const char *const *allow_read, int32_t allow_read_count,
                             const char *const *allow_write, int32_t allow_write_count) {
    long abi = syscall(SYS_landlock_create_ruleset, NULL, 0,
                       PYIB_LANDLOCK_CREATE_RULESET_VERSION);
    if (abi < 1) {
        fprintf(stderr, "pyib: safe mode failed: Landlock is unavailable on this kernel: %s\n",
                strerror(errno));
        exit(1);
    }

    uint64_t read_file_rights = PYIB_LL_READ_FILE;
    uint64_t read_dir_rights = PYIB_LL_READ_FILE | PYIB_LL_READ_DIR;

    uint64_t write_file_rights = PYIB_LL_WRITE_FILE;
    uint64_t write_dir_rights = PYIB_LL_WRITE_FILE | PYIB_LL_REMOVE_DIR |
                                PYIB_LL_REMOVE_FILE | PYIB_LL_MAKE_CHAR |
                                PYIB_LL_MAKE_DIR | PYIB_LL_MAKE_REG |
                                PYIB_LL_MAKE_FIFO | PYIB_LL_MAKE_BLOCK |
                                PYIB_LL_MAKE_SYM;
    if (abi >= 2) {
        write_dir_rights |= PYIB_LL_REFER;
    }
    if (abi >= 3) {
        write_file_rights |= PYIB_LL_TRUNCATE;
        write_dir_rights |= PYIB_LL_TRUNCATE;
    }

    /* Handle all filesystem rights including EXECUTE and MAKE_SOCK so neither
     * executing unapproved binaries nor creating Unix sockets slips through. */
    uint64_t handled = read_dir_rights | write_dir_rights |
                       PYIB_LL_EXECUTE | PYIB_LL_MAKE_SOCK;

    struct pyib_landlock_ruleset_attr attr = {
        .handled_access_fs = handled,
    };
    int ruleset_fd = (int)syscall(SYS_landlock_create_ruleset, &attr, sizeof(attr), 0);
    if (ruleset_fd < 0) {
        fprintf(stderr, "pyib: safe mode failed: landlock_create_ruleset: %s\n",
                strerror(errno));
        exit(1);
    }

    for (int32_t i = 0; i < allow_read_count; i++) {
        add_landlock_path(ruleset_fd, allow_read[i], read_dir_rights, read_file_rights);
    }
    for (int32_t i = 0; i < allow_write_count; i++) {
        add_landlock_path(ruleset_fd, allow_write[i], write_dir_rights, write_file_rights);
    }

    if (syscall(SYS_landlock_restrict_self, ruleset_fd, 0) != 0) {
        int saved = errno;
        close(ruleset_fd);
        fprintf(stderr, "pyib: safe mode failed: landlock_restrict_self: %s\n",
                strerror(saved));
        exit(1);
    }
    close(ruleset_fd);
}

static void emit_deny_syscall(struct sock_filter *out, size_t *len, size_t cap,
                              uint32_t nr) {
    if (*len + 2 >= cap) {
        fprintf(stderr, "pyib: safe mode failed: seccomp filter overflow\n");
        exit(1);
    }
    struct sock_filter jump = BPF_JUMP(BPF_JMP | BPF_JEQ | BPF_K, nr, 0, 1);
    struct sock_filter ret = BPF_STMT(
        BPF_RET | BPF_K, SECCOMP_RET_ERRNO | ((uint32_t)EPERM & SECCOMP_RET_DATA));
    out[(*len)++] = jump;
    out[(*len)++] = ret;
}

static void install_seccomp(int32_t no_exec) {
    struct sock_filter filter[80];
    size_t n = 0;
    const size_t cap = sizeof(filter) / sizeof(filter[0]);

    /* Reject unexpected architectures (e.g., 32-bit compat syscalls). */
    filter[n++] = (struct sock_filter)BPF_STMT(
        BPF_LD | BPF_W | BPF_ABS, (uint32_t)offsetof(struct seccomp_data, arch));
    filter[n++] = (struct sock_filter)BPF_JUMP(
        BPF_JMP | BPF_JEQ | BPF_K, PYIB_AUDIT_ARCH, 1, 0);
    filter[n++] = (struct sock_filter)BPF_STMT(BPF_RET | BPF_K, SECCOMP_RET_KILL);

    /* Load syscall number. */
    filter[n++] = (struct sock_filter)BPF_STMT(
        BPF_LD | BPF_W | BPF_ABS, (uint32_t)offsetof(struct seccomp_data, nr));

#if defined(__x86_64__)
    /* Reject x32 ABI syscalls to prevent number-space bypasses. */
    filter[n++] = (struct sock_filter)BPF_JUMP(
        BPF_JMP | BPF_JGE | BPF_K, __X32_SYSCALL_BIT, 0, 1);
    filter[n++] = (struct sock_filter)BPF_STMT(
        BPF_RET | BPF_K, SECCOMP_RET_ERRNO | ((uint32_t)EPERM & SECCOMP_RET_DATA));
#endif

    /* Network syscalls (and io_uring_setup, which can bypass socket hooks). */
#ifdef __NR_socket
    emit_deny_syscall(filter, &n, cap, (uint32_t)__NR_socket);
#endif
#ifdef __NR_socketpair
    emit_deny_syscall(filter, &n, cap, (uint32_t)__NR_socketpair);
#endif
#ifdef __NR_connect
    emit_deny_syscall(filter, &n, cap, (uint32_t)__NR_connect);
#endif
#ifdef __NR_bind
    emit_deny_syscall(filter, &n, cap, (uint32_t)__NR_bind);
#endif
#ifdef __NR_listen
    emit_deny_syscall(filter, &n, cap, (uint32_t)__NR_listen);
#endif
#ifdef __NR_accept
    emit_deny_syscall(filter, &n, cap, (uint32_t)__NR_accept);
#endif
#ifdef __NR_accept4
    emit_deny_syscall(filter, &n, cap, (uint32_t)__NR_accept4);
#endif
#ifdef __NR_sendto
    emit_deny_syscall(filter, &n, cap, (uint32_t)__NR_sendto);
#endif
#ifdef __NR_recvfrom
    emit_deny_syscall(filter, &n, cap, (uint32_t)__NR_recvfrom);
#endif
#ifdef __NR_sendmsg
    emit_deny_syscall(filter, &n, cap, (uint32_t)__NR_sendmsg);
#endif
#ifdef __NR_recvmsg
    emit_deny_syscall(filter, &n, cap, (uint32_t)__NR_recvmsg);
#endif
#ifdef __NR_sendmmsg
    emit_deny_syscall(filter, &n, cap, (uint32_t)__NR_sendmmsg);
#endif
#ifdef __NR_recvmmsg
    emit_deny_syscall(filter, &n, cap, (uint32_t)__NR_recvmmsg);
#endif
#ifdef __NR_shutdown
    emit_deny_syscall(filter, &n, cap, (uint32_t)__NR_shutdown);
#endif
#ifdef __NR_setsockopt
    emit_deny_syscall(filter, &n, cap, (uint32_t)__NR_setsockopt);
#endif
#ifdef __NR_getsockopt
    emit_deny_syscall(filter, &n, cap, (uint32_t)__NR_getsockopt);
#endif
#ifdef __NR_getsockname
    emit_deny_syscall(filter, &n, cap, (uint32_t)__NR_getsockname);
#endif
#ifdef __NR_getpeername
    emit_deny_syscall(filter, &n, cap, (uint32_t)__NR_getpeername);
#endif
#ifdef __NR_socketcall
    emit_deny_syscall(filter, &n, cap, (uint32_t)__NR_socketcall);
#endif
#ifdef __NR_io_uring_setup
    emit_deny_syscall(filter, &n, cap, (uint32_t)__NR_io_uring_setup);
#endif

    if (no_exec) {
#ifdef __NR_execve
        emit_deny_syscall(filter, &n, cap, (uint32_t)__NR_execve);
#endif
#ifdef __NR_execveat
        emit_deny_syscall(filter, &n, cap, (uint32_t)__NR_execveat);
#endif
#ifdef __NR_fork
        emit_deny_syscall(filter, &n, cap, (uint32_t)__NR_fork);
#endif
#ifdef __NR_vfork
        emit_deny_syscall(filter, &n, cap, (uint32_t)__NR_vfork);
#endif
#ifdef __NR_clone
        emit_deny_syscall(filter, &n, cap, (uint32_t)__NR_clone);
#endif
#ifdef __NR_clone3
        emit_deny_syscall(filter, &n, cap, (uint32_t)__NR_clone3);
#endif
    }

    filter[n++] = (struct sock_filter)BPF_STMT(BPF_RET | BPF_K, SECCOMP_RET_ALLOW);

    struct sock_fprog prog = {
        .len = (unsigned short)n,
        .filter = filter,
    };

    if (prctl(PR_SET_SECCOMP, SECCOMP_MODE_FILTER, &prog) != 0) {
        fprintf(stderr, "pyib: safe mode failed: prctl(PR_SET_SECCOMP): %s\n",
                strerror(errno));
        exit(1);
    }
}

void pyib_sandbox_enable(int32_t no_exec,
                         const char *const *allow_read, int32_t allow_read_count,
                         const char *const *allow_write, int32_t allow_write_count) {
    if (allow_read_count < 0 || allow_write_count < 0) {
        fprintf(stderr, "pyib: safe mode failed: invalid allowlist count\n");
        exit(1);
    }
    if (prctl(PR_SET_NO_NEW_PRIVS, 1, 0, 0, 0) != 0) {
        fprintf(stderr, "pyib: safe mode failed: prctl(PR_SET_NO_NEW_PRIVS): %s\n",
                strerror(errno));
        exit(1);
    }
    if (allow_read_count > 0 || allow_write_count > 0) {
        install_landlock(allow_read, allow_read_count, allow_write, allow_write_count);
    }
    install_seccomp(no_exec);
}

void pyib_sandbox_enable_no_network(void) {
    pyib_sandbox_enable(0, NULL, 0, NULL, 0);
}

#elif defined(__APPLE__)

#include <errno.h>
#include <limits.h>
#include <sandbox.h>
#include <stddef.h>
#include <string.h>
#include <sys/stat.h>

struct pyib_sbpl_buf {
    char *data;
    size_t len;
    size_t cap;
};

static void sbpl_append_n(struct pyib_sbpl_buf *buf, const char *text, size_t n) {
    if (buf->len + n + 1 > buf->cap) {
        size_t new_cap = buf->cap == 0 ? 512 : buf->cap * 2;
        while (new_cap < buf->len + n + 1) {
            new_cap *= 2;
        }
        char *next = realloc(buf->data, new_cap);
        if (!next) {
            free(buf->data);
            fprintf(stderr, "pyib: safe mode failed: out of memory building Seatbelt profile\n");
            exit(1);
        }
        buf->data = next;
        buf->cap = new_cap;
    }
    memcpy(buf->data + buf->len, text, n);
    buf->len += n;
    buf->data[buf->len] = '\0';
}

static void sbpl_append(struct pyib_sbpl_buf *buf, const char *text) {
    sbpl_append_n(buf, text, strlen(text));
}

static void sbpl_append_path_filter(struct pyib_sbpl_buf *buf, const char *path) {
    if (!path || path[0] == '\0') {
        free(buf->data);
        fprintf(stderr, "pyib: safe mode failed: empty Seatbelt allowlist path\n");
        exit(1);
    }
    char resolved[PATH_MAX];
    if (!realpath(path, resolved)) {
        int saved = errno;
        free(buf->data);
        fprintf(stderr, "pyib: safe mode failed: realpath(%s) for Seatbelt: %s\n",
                path, strerror(saved));
        exit(1);
    }
    struct stat st;
    if (stat(resolved, &st) != 0) {
        int saved = errno;
        free(buf->data);
        fprintf(stderr, "pyib: safe mode failed: stat(%s) for Seatbelt: %s\n",
                resolved, strerror(saved));
        exit(1);
    }
    sbpl_append(buf, S_ISDIR(st.st_mode) ? " (subpath \"" : " (literal \"");
    for (const char *p = resolved; *p != '\0'; p++) {
        if (*p == '\\' || *p == '"') {
            sbpl_append_n(buf, "\\", 1);
        }
        sbpl_append_n(buf, p, 1);
    }
    sbpl_append(buf, "\")");
}

void pyib_sandbox_enable(int32_t no_exec,
                         const char *const *allow_read, int32_t allow_read_count,
                         const char *const *allow_write, int32_t allow_write_count) {
    if (allow_read_count < 0 || allow_write_count < 0) {
        fprintf(stderr, "pyib: safe mode failed: invalid allowlist count\n");
        exit(1);
    }

    struct pyib_sbpl_buf buf = {0};
    sbpl_append(&buf, "(version 1)\n(allow default)\n(deny network*)\n");
    if (no_exec) {
        sbpl_append(&buf, "(deny process-exec*)\n(deny process-fork)\n");
    }
    if (allow_read_count > 0 || allow_write_count > 0) {
        sbpl_append(&buf, "(deny file-read-data file-write*)\n");
        for (int32_t i = 0; i < allow_read_count; i++) {
            sbpl_append(&buf, "(allow file-read-data");
            sbpl_append_path_filter(&buf, allow_read[i]);
            sbpl_append(&buf, ")\n");
        }
        for (int32_t i = 0; i < allow_write_count; i++) {
            sbpl_append(&buf,
                        "(allow file-write-data file-write-create file-write-unlink "
                        "file-write-mode file-write-times");
            sbpl_append_path_filter(&buf, allow_write[i]);
            sbpl_append(&buf, ")\n");
        }
    }

    char *errbuf = NULL;
#if defined(__clang__)
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
#elif defined(__GNUC__)
#pragma GCC diagnostic push
#pragma GCC diagnostic ignored "-Wdeprecated-declarations"
#endif
    int rc = sandbox_init(buf.data, 0, &errbuf);
    free(buf.data);
    if (rc != 0) {
        fprintf(stderr, "pyib: safe mode failed: sandbox_init: %s\n",
                errbuf ? errbuf : "unknown error");
        if (errbuf) {
            sandbox_free_error(errbuf);
        }
        exit(1);
    }
#if defined(__clang__)
#pragma clang diagnostic pop
#elif defined(__GNUC__)
#pragma GCC diagnostic pop
#endif
}

void pyib_sandbox_enable_no_network(void) {
    pyib_sandbox_enable(0, NULL, 0, NULL, 0);
}

#else

void pyib_sandbox_enable(int32_t no_exec,
                         const char *const *allow_read, int32_t allow_read_count,
                         const char *const *allow_write, int32_t allow_write_count) {
    (void)no_exec;
    (void)allow_read;
    (void)allow_read_count;
    (void)allow_write;
    (void)allow_write_count;
    fprintf(stderr,
            "pyib: safe mode (--safe / no-network sandbox) is currently only supported on Linux x86_64/aarch64 and macOS\n");
    exit(1);
}

void pyib_sandbox_enable_no_network(void) {
    pyib_sandbox_enable(0, NULL, 0, NULL, 0);
}

#endif
