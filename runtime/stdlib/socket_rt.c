/* Native `_socket` runtime primitives backed by POSIX sockets.
 *
 * Every fallible helper returns a 2-tuple `(result, err)` where `err` is `None`
 * on success or a 3-tuple `(kind, code, msg)` on failure:
 *   kind 0 = OSError
 *   kind 1 = TimeoutError
 *   kind 2 = gaierror
 *   kind 3 = ValueError
 *
 * The virtual `socket` module in `src/frontend/virtual_stdlib.rs` unwraps the
 * tuple and raises the matching Python exception.
 */

#ifndef _POSIX_C_SOURCE
#define _POSIX_C_SOURCE 200809L
#endif
#ifndef _DEFAULT_SOURCE
#define _DEFAULT_SOURCE
#endif

#include "pyib_rt.h"
#include "sync.h"

#include <arpa/inet.h>
#include <errno.h>
#include <fcntl.h>
#include <netdb.h>
#include <netinet/in.h>
#include <netinet/tcp.h>
#include <poll.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/socket.h>
#include <sys/un.h>
#include <unistd.h>

#ifndef SOMAXCONN
#define SOMAXCONN 128
#endif
#ifndef MSG_DONTWAIT
#define MSG_DONTWAIT 0
#endif
#ifndef SO_REUSEPORT
#define SO_REUSEPORT SO_REUSEADDR
#endif

static double make_ok(double val, int32_t tag) {
    double tup = pyib_list_new_reserved(2);
    pyib_list_append(tup, val, tag);
    pyib_list_append(tup, 0.0, PYIB_TAG_NONE);
    return tup;
}

static double make_err(int32_t kind, int32_t code, const char *msg) {
    const char *text = (msg && msg[0] != '\0') ? msg : "socket error";
    double info = pyib_list_new_reserved(3);
    pyib_list_append(info, (double)kind, PYIB_TAG_INT);
    pyib_list_append(info, (double)code, PYIB_TAG_INT);
    pyib_list_append(info, pyib_str_new(text, (int32_t)strlen(text)), PYIB_TAG_STRING);
    double tup = pyib_list_new_reserved(2);
    pyib_list_append(tup, 0.0, PYIB_TAG_NONE);
    pyib_list_append(tup, info, PYIB_TAG_TUPLE);
    return tup;
}

static double make_errno(int32_t err) {
    int32_t kind = (err == ETIMEDOUT) ? 1 : 0;
    return make_err(kind, err, strerror(err));
}

static double bytes_from_raw(const unsigned char *buf, size_t n) {
    double out = pyib_list_new_reserved((int32_t)(n > 0x7fffffffULL ? 0 : n));
    for (size_t i = 0; i < n; i++) {
        pyib_list_append(out, (double)buf[i], PYIB_TAG_INT);
    }
    return out;
}

static int extract_bytes(double val, int32_t tag, unsigned char **out_buf, size_t *out_len,
                         const char **err_msg) {
    if (tag == PYIB_TAG_MEMORYVIEW) {
        int32_t status = 0;
        double msg = 0.0;
        val = pyib_mv_copy_list(val, &status, &msg);
        if (status != 0) {
            *err_msg = "a bytes-like object is required";
            return 0;
        }
    } else if (tag != PYIB_TAG_BYTES && tag != PYIB_TAG_BYTEARRAY) {
        *err_msg = "a bytes-like object is required";
        return 0;
    }
    int32_t idx = pyib_list_index(val);
    int32_t len = pyib_list_lengths[idx];
    unsigned char *buf = (unsigned char *)malloc(len > 0 ? (size_t)len : 1);
    if (!buf) {
        fprintf(stderr, "pyib: out of memory in _socket\n");
        exit(1);
    }
    for (int32_t i = 0; i < len; i++) {
        buf[i] = (unsigned char)((int64_t)pyib_list_value_ptrs[idx][i] & 0xff);
    }
    *out_buf = buf;
    *out_len = (size_t)len;
    return 1;
}

static char *dup_str_arg(double val, int32_t tag) {
    if (tag == PYIB_TAG_STRING) {
        int32_t len = pyib_str_length(val);
        char *out = (char *)malloc((size_t)len + 1);
        if (!out) {
            fprintf(stderr, "pyib: out of memory in _socket\n");
            exit(1);
        }
        if (len > 0) {
            memcpy(out, pyib_str_buffer(val), (size_t)len);
        }
        out[len] = '\0';
        return out;
    }
    if (tag == PYIB_TAG_BYTES || tag == PYIB_TAG_BYTEARRAY) {
        int32_t idx = pyib_list_index(val);
        int32_t len = pyib_list_lengths[idx];
        char *out = (char *)malloc((size_t)len + 1);
        if (!out) {
            fprintf(stderr, "pyib: out of memory in _socket\n");
            exit(1);
        }
        for (int32_t i = 0; i < len; i++) {
            out[i] = (char)((int64_t)pyib_list_value_ptrs[idx][i] & 0xff);
        }
        out[len] = '\0';
        return out;
    }
    return NULL;
}

static int resolve_sockaddr(int family, double addr, int32_t addr_tag,
                            struct sockaddr_storage *out_ss, socklen_t *out_len,
                            double *out_err) {
    memset(out_ss, 0, sizeof(*out_ss));
    if (family == AF_UNIX) {
        char *path = dup_str_arg(addr, addr_tag);
        if (!path) {
            *out_err = make_err(3, EINVAL, "AF_UNIX address must be str or bytes");
            return 0;
        }
        struct sockaddr_un *sun = (struct sockaddr_un *)out_ss;
        size_t plen = strlen(path);
        if (plen >= sizeof(sun->sun_path)) {
            free(path);
            *out_err = make_err(0, ENAMETOOLONG, "AF_UNIX path too long");
            return 0;
        }
        sun->sun_family = AF_UNIX;
        memcpy(sun->sun_path, path, plen + 1);
        free(path);
        *out_len = (socklen_t)sizeof(struct sockaddr_un);
        return 1;
    }
    if (addr_tag != PYIB_TAG_TUPLE && addr_tag != PYIB_TAG_LIST) {
        *out_err = make_err(3, EINVAL, "socket address must be a tuple");
        return 0;
    }
    int32_t idx = pyib_list_index(addr);
    int32_t n = pyib_list_lengths[idx];
    if (n < 2) {
        *out_err = make_err(3, EINVAL, "socket address tuple must have at least 2 items");
        return 0;
    }
    char *host = dup_str_arg(pyib_list_value_ptrs[idx][0], pyib_list_tag_ptrs[idx][0]);
    if (!host) {
        *out_err = make_err(3, EINVAL, "host must be a str");
        return 0;
    }
    int32_t port = (int32_t)pyib_list_value_ptrs[idx][1];
    if (port < 0 || port > 65535) {
        free(host);
        *out_err = make_err(3, EINVAL, "port must be 0-65535");
        return 0;
    }

    if (family == AF_INET) {
        struct sockaddr_in *sin = (struct sockaddr_in *)out_ss;
        sin->sin_family = AF_INET;
        sin->sin_port = htons((uint16_t)port);
        if (host[0] == '\0') {
            sin->sin_addr.s_addr = htonl(INADDR_ANY);
            free(host);
            *out_len = (socklen_t)sizeof(*sin);
            return 1;
        }
        if (inet_pton(AF_INET, host, &sin->sin_addr) == 1) {
            free(host);
            *out_len = (socklen_t)sizeof(*sin);
            return 1;
        }
        struct addrinfo hints;
        struct addrinfo *res = NULL;
        memset(&hints, 0, sizeof(hints));
        hints.ai_family = AF_INET;
        char port_buf[16];
        snprintf(port_buf, sizeof(port_buf), "%d", port);
        pyib_gc_enter_blocking();
        int rc = getaddrinfo(host, port_buf, &hints, &res);
        pyib_gc_leave_blocking();
        free(host);
        if (rc != 0 || !res) {
            *out_err = make_err(2, rc, gai_strerror(rc));
            return 0;
        }
        memcpy(out_ss, res->ai_addr, res->ai_addrlen);
        *out_len = res->ai_addrlen;
        freeaddrinfo(res);
        return 1;
    }

    if (family == AF_INET6) {
        struct sockaddr_in6 *sin6 = (struct sockaddr_in6 *)out_ss;
        sin6->sin6_family = AF_INET6;
        sin6->sin6_port = htons((uint16_t)port);
        if (host[0] == '\0') {
            sin6->sin6_addr = in6addr_any;
            free(host);
            *out_len = (socklen_t)sizeof(*sin6);
            return 1;
        }
        if (inet_pton(AF_INET6, host, &sin6->sin6_addr) == 1) {
            if (n >= 3) sin6->sin6_flowinfo = (uint32_t)(int64_t)pyib_list_value_ptrs[idx][2];
            if (n >= 4) sin6->sin6_scope_id = (uint32_t)(int64_t)pyib_list_value_ptrs[idx][3];
            free(host);
            *out_len = (socklen_t)sizeof(*sin6);
            return 1;
        }
        struct addrinfo hints;
        struct addrinfo *res = NULL;
        memset(&hints, 0, sizeof(hints));
        hints.ai_family = AF_INET6;
        char port_buf[16];
        snprintf(port_buf, sizeof(port_buf), "%d", port);
        pyib_gc_enter_blocking();
        int rc = getaddrinfo(host, port_buf, &hints, &res);
        pyib_gc_leave_blocking();
        free(host);
        if (rc != 0 || !res) {
            *out_err = make_err(2, rc, gai_strerror(rc));
            return 0;
        }
        memcpy(out_ss, res->ai_addr, res->ai_addrlen);
        *out_len = res->ai_addrlen;
        freeaddrinfo(res);
        return 1;
    }

    free(host);
    *out_err = make_err(0, EAFNOSUPPORT, "unsupported address family");
    return 0;
}

static double sockaddr_to_py(const struct sockaddr *sa, socklen_t len, int32_t *out_tag) {
    if (sa->sa_family == AF_INET) {
        const struct sockaddr_in *sin = (const struct sockaddr_in *)sa;
        char buf[INET_ADDRSTRLEN];
        const char *ip = inet_ntop(AF_INET, &sin->sin_addr, buf, sizeof(buf));
        if (!ip) ip = "";
        double tup = pyib_list_new_reserved(2);
        pyib_list_append(tup, pyib_str_new(ip, (int32_t)strlen(ip)), PYIB_TAG_STRING);
        pyib_list_append(tup, (double)ntohs(sin->sin_port), PYIB_TAG_INT);
        *out_tag = PYIB_TAG_TUPLE;
        return tup;
    }
    if (sa->sa_family == AF_INET6) {
        const struct sockaddr_in6 *sin6 = (const struct sockaddr_in6 *)sa;
        char buf[INET6_ADDRSTRLEN];
        const char *ip = inet_ntop(AF_INET6, &sin6->sin6_addr, buf, sizeof(buf));
        if (!ip) ip = "";
        double tup = pyib_list_new_reserved(4);
        pyib_list_append(tup, pyib_str_new(ip, (int32_t)strlen(ip)), PYIB_TAG_STRING);
        pyib_list_append(tup, (double)ntohs(sin6->sin6_port), PYIB_TAG_INT);
        pyib_list_append(tup, (double)sin6->sin6_flowinfo, PYIB_TAG_INT);
        pyib_list_append(tup, (double)sin6->sin6_scope_id, PYIB_TAG_INT);
        *out_tag = PYIB_TAG_TUPLE;
        return tup;
    }
    if (sa->sa_family == AF_UNIX) {
        const struct sockaddr_un *sun = (const struct sockaddr_un *)sa;
        size_t max_len = (len > offsetof(struct sockaddr_un, sun_path))
                             ? (size_t)(len - offsetof(struct sockaddr_un, sun_path))
                             : 0;
        size_t slen = 0;
        while (slen < max_len && sun->sun_path[slen] != '\0') {
            slen++;
        }
        *out_tag = PYIB_TAG_STRING;
        return pyib_str_new(sun->sun_path, (int32_t)slen);
    }
    *out_tag = PYIB_TAG_STRING;
    return pyib_str_new("", 0);
}

static int wait_fd_poll(int fd, short events, double timeout_f, double *out_err) {
    if (timeout_f < 0.0) {
        return 1;
    }
    int ms = (timeout_f == 0.0) ? 0 : (int)(timeout_f * 1000.0);
    if (timeout_f > 0.0 && ms == 0) ms = 1;
    struct pollfd pfd;
    pfd.fd = fd;
    pfd.events = events;
    pfd.revents = 0;
    int rc;
    pyib_gc_enter_blocking();
    do {
        rc = poll(&pfd, 1, ms);
    } while (rc < 0 && errno == EINTR);
    int saved = errno;
    pyib_gc_leave_blocking();
    if (rc < 0) {
        *out_err = make_errno(saved);
        return 0;
    }
    if (rc == 0) {
        *out_err = make_err(1, ETIMEDOUT, "timed out");
        return 0;
    }
    return 1;
}

double pyib_socket_const(double name_id) {
    const char *name = pyib_str_buffer(name_id);
    int32_t len = pyib_str_length(name_id);
#define SCONST(sym) if (len == (int32_t)(sizeof(#sym) - 1) && memcmp(name, #sym, (size_t)len) == 0) return (double)(sym)
    SCONST(AF_UNSPEC);
    SCONST(AF_INET);
    SCONST(AF_INET6);
    SCONST(AF_UNIX);
    SCONST(SOCK_STREAM);
    SCONST(SOCK_DGRAM);
    SCONST(SOCK_RAW);
    SCONST(IPPROTO_IP);
    SCONST(IPPROTO_TCP);
    SCONST(IPPROTO_UDP);
    SCONST(SOL_SOCKET);
    SCONST(SO_REUSEADDR);
    SCONST(SO_REUSEPORT);
    SCONST(SO_KEEPALIVE);
    SCONST(SO_BROADCAST);
    SCONST(SO_RCVBUF);
    SCONST(SO_SNDBUF);
    SCONST(SO_ERROR);
    SCONST(TCP_NODELAY);
    SCONST(SHUT_RD);
    SCONST(SHUT_WR);
    SCONST(SHUT_RDWR);
    SCONST(MSG_PEEK);
    SCONST(MSG_DONTWAIT);
    SCONST(SOMAXCONN);
    SCONST(AI_PASSIVE);
    SCONST(AI_CANONNAME);
    SCONST(AI_NUMERICHOST);
#undef SCONST
    return -1.0;
}

double pyib_socket_create(double family_f, double type_f, double proto_f) {
    int fd = socket((int)family_f, (int)type_f, (int)proto_f);
    if (fd < 0) return make_errno(errno);
    return make_ok((double)fd, PYIB_TAG_INT);
}

double pyib_socket_socketpair(double family_f, double type_f, double proto_f) {
    int sv[2];
    if (socketpair((int)family_f, (int)type_f, (int)proto_f, sv) != 0) {
        return make_errno(errno);
    }
    double pair = pyib_list_new_reserved(2);
    pyib_list_append(pair, (double)sv[0], PYIB_TAG_INT);
    pyib_list_append(pair, (double)sv[1], PYIB_TAG_INT);
    return make_ok(pair, PYIB_TAG_TUPLE);
}

double pyib_socket_close(double fd_f) {
    int fd = (int)fd_f;
    if (fd < 0) return make_ok(0.0, PYIB_TAG_NONE);
    if (close(fd) != 0) return make_errno(errno);
    return make_ok(0.0, PYIB_TAG_NONE);
}

double pyib_socket_shutdown(double fd_f, double how_f) {
    if (shutdown((int)fd_f, (int)how_f) != 0) return make_errno(errno);
    return make_ok(0.0, PYIB_TAG_NONE);
}

double pyib_socket_bind(double fd_f, double family_f, double addr, int32_t addr_tag) {
    struct sockaddr_storage ss;
    socklen_t slen = 0;
    double err = 0.0;
    if (!resolve_sockaddr((int)family_f, addr, addr_tag, &ss, &slen, &err)) {
        return err;
    }
    if (bind((int)fd_f, (const struct sockaddr *)&ss, slen) != 0) {
        return make_errno(errno);
    }
    return make_ok(0.0, PYIB_TAG_NONE);
}

double pyib_socket_listen(double fd_f, double backlog_f) {
    int backlog = (int)backlog_f;
    if (backlog < 0) backlog = 0;
    if (listen((int)fd_f, backlog) != 0) return make_errno(errno);
    return make_ok(0.0, PYIB_TAG_NONE);
}

double pyib_socket_accept(double fd_f, double family_f, double timeout_f) {
    int fd = (int)fd_f;
    double err = 0.0;
    (void)family_f;
    if (timeout_f >= 0.0) {
        if (!wait_fd_poll(fd, POLLIN, timeout_f, &err)) return err;
    }
    struct sockaddr_storage ss;
    socklen_t slen = (socklen_t)sizeof(ss);
    int cfd;
    pyib_gc_enter_blocking();
    do {
        cfd = accept(fd, (struct sockaddr *)&ss, &slen);
    } while (cfd < 0 && errno == EINTR);
    int saved = errno;
    pyib_gc_leave_blocking();
    if (cfd < 0) return make_errno(saved);
    int32_t atag = PYIB_TAG_STRING;
    double aval = sockaddr_to_py((const struct sockaddr *)&ss, slen, &atag);
    double pair = pyib_list_new_reserved(2);
    pyib_list_append(pair, (double)cfd, PYIB_TAG_INT);
    pyib_list_append(pair, aval, atag);
    return make_ok(pair, PYIB_TAG_TUPLE);
}

double pyib_socket_connect(double fd_f, double family_f, double addr, int32_t addr_tag, double timeout_f) {
    int fd = (int)fd_f;
    struct sockaddr_storage ss;
    socklen_t slen = 0;
    double err = 0.0;
    if (!resolve_sockaddr((int)family_f, addr, addr_tag, &ss, &slen, &err)) {
        return err;
    }
    int orig_flags = -1;
    if (timeout_f >= 0.0) {
        orig_flags = fcntl(fd, F_GETFL, 0);
        if (orig_flags >= 0 && !(orig_flags & O_NONBLOCK)) {
            fcntl(fd, F_SETFL, orig_flags | O_NONBLOCK);
        }
    }
    int rc;
    pyib_gc_enter_blocking();
    do {
        rc = connect(fd, (const struct sockaddr *)&ss, slen);
    } while (rc < 0 && errno == EINTR);
    int conn_errno = errno;
    pyib_gc_leave_blocking();
    if (rc < 0 && conn_errno == EINPROGRESS && timeout_f >= 0.0) {
        if (!wait_fd_poll(fd, POLLOUT, timeout_f, &err)) {
            if (orig_flags >= 0 && !(orig_flags & O_NONBLOCK)) {
                fcntl(fd, F_SETFL, orig_flags);
            }
            return err;
        }
        int so_err = 0;
        socklen_t so_len = (socklen_t)sizeof(so_err);
        if (getsockopt(fd, SOL_SOCKET, SO_ERROR, &so_err, &so_len) != 0) {
            int saved = errno;
            if (orig_flags >= 0 && !(orig_flags & O_NONBLOCK)) {
                fcntl(fd, F_SETFL, orig_flags);
            }
            return make_errno(saved);
        }
        if (orig_flags >= 0 && !(orig_flags & O_NONBLOCK)) {
            fcntl(fd, F_SETFL, orig_flags);
        }
        if (so_err != 0) return make_errno(so_err);
        return make_ok(0.0, PYIB_TAG_NONE);
    }
    if (orig_flags >= 0 && !(orig_flags & O_NONBLOCK)) {
        fcntl(fd, F_SETFL, orig_flags);
    }
    if (rc != 0) return make_errno(conn_errno);
    return make_ok(0.0, PYIB_TAG_NONE);
}

double pyib_socket_send(double fd_f, double data, int32_t data_tag, double flags_f, double timeout_f) {
    int fd = (int)fd_f;
    unsigned char *buf = NULL;
    size_t len = 0;
    const char *emsg = NULL;
    if (!extract_bytes(data, data_tag, &buf, &len, &emsg)) {
        return make_err(3, EINVAL, emsg);
    }
    double err = 0.0;
    if (timeout_f >= 0.0) {
        if (!wait_fd_poll(fd, POLLOUT, timeout_f, &err)) {
            free(buf);
            return err;
        }
    }
    ssize_t sent;
    pyib_gc_enter_blocking();
    do {
        sent = send(fd, buf, len, (int)flags_f);
    } while (sent < 0 && errno == EINTR);
    int saved = errno;
    pyib_gc_leave_blocking();
    free(buf);
    if (sent < 0) return make_errno(saved);
    return make_ok((double)sent, PYIB_TAG_INT);
}

double pyib_socket_sendto(double fd_f, double data, int32_t data_tag, double flags_f,
                          double family_f, double addr, int32_t addr_tag, double timeout_f) {
    int fd = (int)fd_f;
    unsigned char *buf = NULL;
    size_t len = 0;
    const char *emsg = NULL;
    if (!extract_bytes(data, data_tag, &buf, &len, &emsg)) {
        return make_err(3, EINVAL, emsg);
    }
    struct sockaddr_storage ss;
    socklen_t slen = 0;
    double err = 0.0;
    if (!resolve_sockaddr((int)family_f, addr, addr_tag, &ss, &slen, &err)) {
        free(buf);
        return err;
    }
    if (timeout_f >= 0.0) {
        if (!wait_fd_poll(fd, POLLOUT, timeout_f, &err)) {
            free(buf);
            return err;
        }
    }
    ssize_t sent;
    pyib_gc_enter_blocking();
    do {
        sent = sendto(fd, buf, len, (int)flags_f, (const struct sockaddr *)&ss, slen);
    } while (sent < 0 && errno == EINTR);
    int saved = errno;
    pyib_gc_leave_blocking();
    free(buf);
    if (sent < 0) return make_errno(saved);
    return make_ok((double)sent, PYIB_TAG_INT);
}

double pyib_socket_recv(double fd_f, double bufsize_f, double flags_f, double timeout_f) {
    int fd = (int)fd_f;
    int32_t cap = (int32_t)bufsize_f;
    if (cap < 0) return make_err(3, EINVAL, "negative buffersize in recv");
    if (cap == 0) return make_ok(bytes_from_raw(NULL, 0), PYIB_TAG_BYTES);
    double err = 0.0;
    if (timeout_f >= 0.0) {
        if (!wait_fd_poll(fd, POLLIN, timeout_f, &err)) return err;
    }
    unsigned char *buf = (unsigned char *)malloc((size_t)cap);
    if (!buf) {
        fprintf(stderr, "pyib: out of memory in _socket.recv\n");
        exit(1);
    }
    ssize_t got;
    pyib_gc_enter_blocking();
    do {
        got = recv(fd, buf, (size_t)cap, (int)flags_f);
    } while (got < 0 && errno == EINTR);
    int saved = errno;
    pyib_gc_leave_blocking();
    if (got < 0) {
        free(buf);
        return make_errno(saved);
    }
    double out = bytes_from_raw(buf, (size_t)got);
    free(buf);
    return make_ok(out, PYIB_TAG_BYTES);
}

double pyib_socket_recvfrom(double fd_f, double bufsize_f, double flags_f, double family_f, double timeout_f) {
    int fd = (int)fd_f;
    (void)family_f;
    int32_t cap = (int32_t)bufsize_f;
    if (cap < 0) return make_err(3, EINVAL, "negative buffersize in recvfrom");
    double err = 0.0;
    if (timeout_f >= 0.0) {
        if (!wait_fd_poll(fd, POLLIN, timeout_f, &err)) return err;
    }
    unsigned char *buf = (unsigned char *)malloc(cap > 0 ? (size_t)cap : 1);
    if (!buf) {
        fprintf(stderr, "pyib: out of memory in _socket.recvfrom\n");
        exit(1);
    }
    struct sockaddr_storage ss;
    socklen_t slen = (socklen_t)sizeof(ss);
    memset(&ss, 0, sizeof(ss));
    ssize_t got;
    pyib_gc_enter_blocking();
    do {
        got = recvfrom(fd, buf, (size_t)cap, (int)flags_f, (struct sockaddr *)&ss, &slen);
    } while (got < 0 && errno == EINTR);
    int saved = errno;
    pyib_gc_leave_blocking();
    if (got < 0) {
        free(buf);
        return make_errno(saved);
    }
    double data = bytes_from_raw(buf, (size_t)got);
    free(buf);
    int32_t atag = PYIB_TAG_STRING;
    double aval = sockaddr_to_py((const struct sockaddr *)&ss, slen, &atag);
    double pair = pyib_list_new_reserved(2);
    pyib_list_append(pair, data, PYIB_TAG_BYTES);
    pyib_list_append(pair, aval, atag);
    return make_ok(pair, PYIB_TAG_TUPLE);
}

double pyib_socket_getsockname(double fd_f, double family_f) {
    (void)family_f;
    struct sockaddr_storage ss;
    socklen_t slen = (socklen_t)sizeof(ss);
    memset(&ss, 0, sizeof(ss));
    if (getsockname((int)fd_f, (struct sockaddr *)&ss, &slen) != 0) {
        return make_errno(errno);
    }
    int32_t atag = PYIB_TAG_STRING;
    double aval = sockaddr_to_py((const struct sockaddr *)&ss, slen, &atag);
    return make_ok(aval, atag);
}

double pyib_socket_getpeername(double fd_f, double family_f) {
    (void)family_f;
    struct sockaddr_storage ss;
    socklen_t slen = (socklen_t)sizeof(ss);
    memset(&ss, 0, sizeof(ss));
    if (getpeername((int)fd_f, (struct sockaddr *)&ss, &slen) != 0) {
        return make_errno(errno);
    }
    int32_t atag = PYIB_TAG_STRING;
    double aval = sockaddr_to_py((const struct sockaddr *)&ss, slen, &atag);
    return make_ok(aval, atag);
}

double pyib_socket_setsockopt_int(double fd_f, double level_f, double opt_f, double val_f) {
    int v = (int)val_f;
    if (setsockopt((int)fd_f, (int)level_f, (int)opt_f, &v, (socklen_t)sizeof(v)) != 0) {
        return make_errno(errno);
    }
    return make_ok(0.0, PYIB_TAG_NONE);
}

double pyib_socket_getsockopt_int(double fd_f, double level_f, double opt_f) {
    int v = 0;
    socklen_t vlen = (socklen_t)sizeof(v);
    if (getsockopt((int)fd_f, (int)level_f, (int)opt_f, &v, &vlen) != 0) {
        return make_errno(errno);
    }
    return make_ok((double)v, PYIB_TAG_INT);
}

double pyib_socket_setblocking(double fd_f, double blocking_f) {
    int fd = (int)fd_f;
    int flags = fcntl(fd, F_GETFL, 0);
    if (flags < 0) return make_errno(errno);
    int next = ((int)blocking_f != 0) ? (flags & ~O_NONBLOCK) : (flags | O_NONBLOCK);
    if (fcntl(fd, F_SETFL, next) != 0) return make_errno(errno);
    return make_ok(0.0, PYIB_TAG_NONE);
}

double pyib_socket_getaddrinfo(double host, int32_t host_tag, double port, int32_t port_tag,
                               double family_f, double type_f, double proto_f, double flags_f) {
    char *node = NULL;
    char *service = NULL;
    char port_buf[32];
    if (host_tag != PYIB_TAG_NONE) {
        node = dup_str_arg(host, host_tag);
        if (!node) return make_err(3, EINVAL, "host must be str, bytes, or None");
    }
    if (port_tag == PYIB_TAG_INT) {
        snprintf(port_buf, sizeof(port_buf), "%d", (int)port);
        service = port_buf;
    } else if (port_tag != PYIB_TAG_NONE) {
        service = dup_str_arg(port, port_tag);
        if (!service) {
            free(node);
            return make_err(3, EINVAL, "port must be int, str, or None");
        }
    }
    struct addrinfo hints;
    memset(&hints, 0, sizeof(hints));
    hints.ai_family = (int)family_f;
    hints.ai_socktype = (int)type_f;
    hints.ai_protocol = (int)proto_f;
    hints.ai_flags = (int)flags_f;
    struct addrinfo *res = NULL;
    pyib_gc_enter_blocking();
    int rc = getaddrinfo(node, service, &hints, &res);
    pyib_gc_leave_blocking();
    free(node);
    if (service != port_buf) free(service);
    if (rc != 0) return make_err(2, rc, gai_strerror(rc));

    double out = pyib_list_new();
    for (struct addrinfo *p = res; p != NULL; p = p->ai_next) {
        int32_t atag = PYIB_TAG_STRING;
        double aval = sockaddr_to_py(p->ai_addr, p->ai_addrlen, &atag);
        const char *canon = p->ai_canonname ? p->ai_canonname : "";
        double entry = pyib_list_new_reserved(5);
        pyib_list_append(entry, (double)p->ai_family, PYIB_TAG_INT);
        pyib_list_append(entry, (double)p->ai_socktype, PYIB_TAG_INT);
        pyib_list_append(entry, (double)p->ai_protocol, PYIB_TAG_INT);
        pyib_list_append(entry, pyib_str_new(canon, (int32_t)strlen(canon)), PYIB_TAG_STRING);
        pyib_list_append(entry, aval, atag);
        pyib_list_append(out, entry, PYIB_TAG_TUPLE);
    }
    freeaddrinfo(res);
    return make_ok(out, PYIB_TAG_LIST);
}

double pyib_socket_gethostname(void) {
    char buf[256];
    if (gethostname(buf, sizeof(buf) - 1) != 0) return make_errno(errno);
    buf[sizeof(buf) - 1] = '\0';
    return make_ok(pyib_str_new(buf, (int32_t)strlen(buf)), PYIB_TAG_STRING);
}

double pyib_socket_inet_aton(double ip_id) {
    char *ip = dup_str_arg(ip_id, PYIB_TAG_STRING);
    if (!ip) return make_err(3, EINVAL, "ip must be a str");
    struct in_addr in;
    int ok = inet_aton(ip, &in);
    free(ip);
    if (!ok) return make_err(0, EINVAL, "illegal IP address string passed to inet_aton");
    return make_ok(bytes_from_raw((const unsigned char *)&in.s_addr, 4), PYIB_TAG_BYTES);
}

double pyib_socket_inet_ntoa(double data, int32_t data_tag) {
    unsigned char *buf = NULL;
    size_t len = 0;
    const char *emsg = NULL;
    if (!extract_bytes(data, data_tag, &buf, &len, &emsg)) {
        return make_err(3, EINVAL, emsg);
    }
    if (len != 4) {
        free(buf);
        return make_err(0, EINVAL, "packed IP wrong length for inet_ntoa");
    }
    struct in_addr in;
    memcpy(&in.s_addr, buf, 4);
    free(buf);
    const char *s = inet_ntoa(in);
    return make_ok(pyib_str_new(s, (int32_t)strlen(s)), PYIB_TAG_STRING);
}

double pyib_socket_htons(double x_f) {
    return (double)htons((uint16_t)(int64_t)x_f);
}

double pyib_socket_ntohs(double x_f) {
    return (double)ntohs((uint16_t)(int64_t)x_f);
}

double pyib_socket_htonl(double x_f) {
    return (double)htonl((uint32_t)(int64_t)x_f);
}

double pyib_socket_ntohl(double x_f) {
    return (double)ntohl((uint32_t)(int64_t)x_f);
}

double pyib_socket_dup(double fd_f) {
    int nfd = dup((int)fd_f);
    if (nfd < 0) return make_errno(errno);
    return make_ok((double)nfd, PYIB_TAG_INT);
}
