/* Native `_select` runtime primitives backed by POSIX select(2), poll(2), and
 * Linux epoll(2). Every fallible helper returns `(result, err)` where `err` is
 * `None` on success or `(kind, code, msg)` on failure. */

#ifndef _POSIX_C_SOURCE
#define _POSIX_C_SOURCE 200809L
#endif

#include "pyib_rt.h"
#include "sync.h"

#include <errno.h>
#include <poll.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/select.h>
#include <unistd.h>

#ifdef __linux__
#include <sys/epoll.h>
#endif

static double make_ok(double val, int32_t tag) {
    double tup = pyib_list_new_reserved(2);
    pyib_list_append(tup, val, tag);
    pyib_list_append(tup, 0.0, PYIB_TAG_NONE);
    return tup;
}

static double make_err(int32_t kind, int32_t code, const char *msg) {
    const char *text = (msg && msg[0] != '\0') ? msg : "select error";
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
    return make_err(0, err, strerror(err));
}

double pyib_select_const(double name_id) {
    const char *name = pyib_str_buffer(name_id);
    int32_t len = pyib_str_length(name_id);
#define SCONST(sym) if (len == (int32_t)(sizeof(#sym) - 1) && memcmp(name, #sym, (size_t)len) == 0) return (double)(sym)
    SCONST(POLLIN);
    SCONST(POLLPRI);
    SCONST(POLLOUT);
    SCONST(POLLERR);
    SCONST(POLLHUP);
    SCONST(POLLNVAL);
#ifdef __linux__
    SCONST(EPOLLIN);
    SCONST(EPOLLPRI);
    SCONST(EPOLLOUT);
    SCONST(EPOLLERR);
    SCONST(EPOLLHUP);
    SCONST(EPOLLET);
    SCONST(EPOLLONESHOT);
    SCONST(EPOLL_CLOEXEC);
    SCONST(EPOLL_CTL_ADD);
    SCONST(EPOLL_CTL_DEL);
    SCONST(EPOLL_CTL_MOD);
#endif
#undef SCONST
    return -1.0;
}

double pyib_select_select(double rlist_id, double wlist_id, double xlist_id, double timeout_f) {
    int32_t ridx = pyib_list_index(rlist_id);
    int32_t widx = pyib_list_index(wlist_id);
    int32_t xidx = pyib_list_index(xlist_id);
    int32_t rlen = pyib_list_lengths[ridx];
    int32_t wlen = pyib_list_lengths[widx];
    int32_t xlen = pyib_list_lengths[xidx];

    fd_set rfds, wfds, xfds;
    FD_ZERO(&rfds);
    FD_ZERO(&wfds);
    FD_ZERO(&xfds);
    int maxfd = -1;

    int *r_fds = rlen > 0 ? (int *)malloc((size_t)rlen * sizeof(int)) : NULL;
    int *w_fds = wlen > 0 ? (int *)malloc((size_t)wlen * sizeof(int)) : NULL;
    int *x_fds = xlen > 0 ? (int *)malloc((size_t)xlen * sizeof(int)) : NULL;
    if ((rlen > 0 && !r_fds) || (wlen > 0 && !w_fds) || (xlen > 0 && !x_fds)) {
        free(r_fds); free(w_fds); free(x_fds);
        fprintf(stderr, "pyib: out of memory in _select.select\n");
        exit(1);
    }

    for (int32_t i = 0; i < rlen; i++) {
        int fd = (int)pyib_list_value_ptrs[ridx][i];
        if (fd < 0 || fd >= FD_SETSIZE) {
            free(r_fds); free(w_fds); free(x_fds);
            return make_err(3, EINVAL, "file descriptor out of range in select()");
        }
        r_fds[i] = fd;
        FD_SET(fd, &rfds);
        if (fd > maxfd) maxfd = fd;
    }
    for (int32_t i = 0; i < wlen; i++) {
        int fd = (int)pyib_list_value_ptrs[widx][i];
        if (fd < 0 || fd >= FD_SETSIZE) {
            free(r_fds); free(w_fds); free(x_fds);
            return make_err(3, EINVAL, "file descriptor out of range in select()");
        }
        w_fds[i] = fd;
        FD_SET(fd, &wfds);
        if (fd > maxfd) maxfd = fd;
    }
    for (int32_t i = 0; i < xlen; i++) {
        int fd = (int)pyib_list_value_ptrs[xidx][i];
        if (fd < 0 || fd >= FD_SETSIZE) {
            free(r_fds); free(w_fds); free(x_fds);
            return make_err(3, EINVAL, "file descriptor out of range in select()");
        }
        x_fds[i] = fd;
        FD_SET(fd, &xfds);
        if (fd > maxfd) maxfd = fd;
    }

    struct timeval tv;
    struct timeval *tvp = NULL;
    if (timeout_f >= 0.0) {
        long secs = (long)timeout_f;
        long usecs = (long)((timeout_f - (double)secs) * 1000000.0);
        if (usecs < 0) usecs = 0;
        if (usecs >= 1000000) usecs = 999999;
        tv.tv_sec = secs;
        tv.tv_usec = usecs;
        tvp = &tv;
    }

    int rc;
    pyib_gc_enter_blocking();
    do {
        rc = select(maxfd + 1, &rfds, &wfds, &xfds, tvp);
    } while (rc < 0 && errno == EINTR);
    int saved = errno;
    pyib_gc_leave_blocking();
    if (rc < 0) {
        free(r_fds); free(w_fds); free(x_fds);
        return make_errno(saved);
    }

    double r_out = pyib_list_new();
    double w_out = pyib_list_new();
    double x_out = pyib_list_new();
    for (int32_t i = 0; i < rlen; i++) {
        int fd = r_fds[i];
        if (FD_ISSET(fd, &rfds)) pyib_list_append(r_out, (double)fd, PYIB_TAG_INT);
    }
    for (int32_t i = 0; i < wlen; i++) {
        int fd = w_fds[i];
        if (FD_ISSET(fd, &wfds)) pyib_list_append(w_out, (double)fd, PYIB_TAG_INT);
    }
    for (int32_t i = 0; i < xlen; i++) {
        int fd = x_fds[i];
        if (FD_ISSET(fd, &xfds)) pyib_list_append(x_out, (double)fd, PYIB_TAG_INT);
    }
    free(r_fds); free(w_fds); free(x_fds);

    double tup = pyib_list_new_reserved(3);
    pyib_list_append(tup, r_out, PYIB_TAG_LIST);
    pyib_list_append(tup, w_out, PYIB_TAG_LIST);
    pyib_list_append(tup, x_out, PYIB_TAG_LIST);
    return make_ok(tup, PYIB_TAG_TUPLE);
}

double pyib_select_poll(double fds_id, double events_id, double timeout_ms_f) {
    int32_t fidx = pyib_list_index(fds_id);
    int32_t eidx = pyib_list_index(events_id);
    int32_t n = pyib_list_lengths[fidx];
    if (n != pyib_list_lengths[eidx]) {
        return make_err(3, EINVAL, "poll fds and events length mismatch");
    }
    struct pollfd *pfds = NULL;
    if (n > 0) {
        pfds = (struct pollfd *)malloc((size_t)n * sizeof(struct pollfd));
        if (!pfds) {
            fprintf(stderr, "pyib: out of memory in _select.poll\n");
            exit(1);
        }
        for (int32_t i = 0; i < n; i++) {
            pfds[i].fd = (int)pyib_list_value_ptrs[fidx][i];
            pfds[i].events = (short)(int)pyib_list_value_ptrs[eidx][i];
            pfds[i].revents = 0;
        }
    }
    int timeout_ms = (timeout_ms_f < 0.0) ? -1 : (int)timeout_ms_f;
    int rc;
    pyib_gc_enter_blocking();
    do {
        rc = poll(pfds, (nfds_t)n, timeout_ms);
    } while (rc < 0 && errno == EINTR);
    int saved = errno;
    pyib_gc_leave_blocking();
    if (rc < 0) {
        free(pfds);
        return make_errno(saved);
    }
    double out = pyib_list_new();
    for (int32_t i = 0; i < n; i++) {
        if (pfds[i].revents != 0) {
            double pair = pyib_list_new_reserved(2);
            pyib_list_append(pair, (double)pfds[i].fd, PYIB_TAG_INT);
            pyib_list_append(pair, (double)pfds[i].revents, PYIB_TAG_INT);
            pyib_list_append(out, pair, PYIB_TAG_TUPLE);
        }
    }
    free(pfds);
    return make_ok(out, PYIB_TAG_LIST);
}

#ifdef __linux__
double pyib_epoll_create(double flags_f) {
    int epfd = epoll_create1((int)flags_f);
    if (epfd < 0) return make_errno(errno);
    return make_ok((double)epfd, PYIB_TAG_INT);
}

double pyib_epoll_ctl(double epfd_f, double op_f, double fd_f, double events_f) {
    struct epoll_event ev;
    memset(&ev, 0, sizeof(ev));
    ev.events = (uint32_t)(int64_t)events_f;
    ev.data.fd = (int)fd_f;
    if (epoll_ctl((int)epfd_f, (int)op_f, (int)fd_f, &ev) != 0) {
        return make_errno(errno);
    }
    return make_ok(0.0, PYIB_TAG_NONE);
}

double pyib_epoll_wait(double epfd_f, double maxevents_f, double timeout_ms_f) {
    int maxevents = (int)maxevents_f;
    if (maxevents <= 0) maxevents = 64;
    struct epoll_event *evs = (struct epoll_event *)malloc((size_t)maxevents * sizeof(struct epoll_event));
    if (!evs) {
        fprintf(stderr, "pyib: out of memory in _select.epoll_wait\n");
        exit(1);
    }
    int timeout_ms = (timeout_ms_f < 0.0) ? -1 : (int)timeout_ms_f;
    int rc;
    pyib_gc_enter_blocking();
    do {
        rc = epoll_wait((int)epfd_f, evs, maxevents, timeout_ms);
    } while (rc < 0 && errno == EINTR);
    int saved = errno;
    pyib_gc_leave_blocking();
    if (rc < 0) {
        free(evs);
        return make_errno(saved);
    }
    double out = pyib_list_new_reserved(rc);
    for (int i = 0; i < rc; i++) {
        double pair = pyib_list_new_reserved(2);
        pyib_list_append(pair, (double)evs[i].data.fd, PYIB_TAG_INT);
        pyib_list_append(pair, (double)evs[i].events, PYIB_TAG_INT);
        pyib_list_append(out, pair, PYIB_TAG_TUPLE);
    }
    free(evs);
    return make_ok(out, PYIB_TAG_LIST);
}
#else
double pyib_epoll_create(double flags_f) {
    (void)flags_f;
    return make_err(0, ENOSYS, "epoll is not available on this platform");
}

double pyib_epoll_ctl(double epfd_f, double op_f, double fd_f, double events_f) {
    (void)epfd_f; (void)op_f; (void)fd_f; (void)events_f;
    return make_err(0, ENOSYS, "epoll is not available on this platform");
}

double pyib_epoll_wait(double epfd_f, double maxevents_f, double timeout_ms_f) {
    (void)epfd_f; (void)maxevents_f; (void)timeout_ms_f;
    return make_err(0, ENOSYS, "epoll is not available on this platform");
}
#endif
