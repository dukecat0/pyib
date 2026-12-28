/* Native `_ssl` runtime primitives backed by dynamically linked system OpenSSL.
 *
 * When `HAVE_OPENSSL` is not defined (machines without OpenSSL dev headers),
 * every helper compiles as a stub returning `(None, (0, ENOSYS, ...))` so the
 * runtime archive and bitcode still build cleanly with zero warnings.
 *
 * Error tuple layout: `(kind, code, msg)`
 *   kind 0 = SSLError
 *   kind 1 = SSLZeroReturnError
 *   kind 2 = SSLWantReadError
 *   kind 3 = SSLWantWriteError
 *   kind 4 = SSLCertVerificationError
 *   kind 5 = ValueError
 */

#ifndef _POSIX_C_SOURCE
#define _POSIX_C_SOURCE 200809L
#endif

#include "pyib_rt.h"
#include "sync.h"

#include <errno.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

static double make_ok(double val, int32_t tag) {
    double tup = pyib_list_new_reserved(2);
    pyib_list_append(tup, val, tag);
    pyib_list_append(tup, 0.0, PYIB_TAG_NONE);
    return tup;
}

static double make_err(int32_t kind, int32_t code, const char *msg) {
    const char *text = (msg && msg[0] != '\0') ? msg : "SSL error";
    double info = pyib_list_new_reserved(3);
    pyib_list_append(info, (double)kind, PYIB_TAG_INT);
    pyib_list_append(info, (double)code, PYIB_TAG_INT);
    pyib_list_append(info, pyib_str_new(text, (int32_t)strlen(text)), PYIB_TAG_STRING);
    double tup = pyib_list_new_reserved(2);
    pyib_list_append(tup, 0.0, PYIB_TAG_NONE);
    pyib_list_append(tup, info, PYIB_TAG_TUPLE);
    return tup;
}

#ifdef HAVE_OPENSSL

#include <openssl/asn1.h>
#include <openssl/bio.h>
#include <openssl/bn.h>
#include <openssl/crypto.h>
#include <openssl/err.h>
#include <openssl/objects.h>
#include <openssl/ssl.h>
#include <openssl/x509.h>
#include <openssl/x509v3.h>

#define PYIB_CERT_NONE 0
#define PYIB_CERT_OPTIONAL 1
#define PYIB_CERT_REQUIRED 2

#define PYIB_PROTO_TLS 2
#define PYIB_PROTO_TLS_CLIENT 16
#define PYIB_PROTO_TLS_SERVER 17

typedef struct {
    SSL_CTX *ctx;
    int check_hostname;
    int verify_mode;
    unsigned char *alpn_wire;
    unsigned int alpn_len;
    char *password;
} PyibSslCtx;

typedef struct {
    SSL *ssl;
    int ctx_id;
    int fd;
    int server_side;
} PyibSslObj;

static PyibSslCtx **ssl_ctxs = NULL;
static int32_t ssl_ctxs_cap = 0;

static PyibSslObj **ssl_objs = NULL;
static int32_t ssl_objs_cap = 0;

static double bytes_from_raw(const unsigned char *buf, size_t n) {
    double out = pyib_list_new_reserved((int32_t)(n > 0x7fffffffULL ? 0 : n));
    for (size_t i = 0; i < n; i++) {
        pyib_list_append(out, (double)buf[i], PYIB_TAG_INT);
    }
    return out;
}

static int extract_bytes(double val, int32_t tag, unsigned char **out_buf, size_t *out_len) {
    if (tag == PYIB_TAG_MEMORYVIEW) {
        int32_t status = 0;
        double msg = 0.0;
        val = pyib_mv_copy_list(val, &status, &msg);
        if (status != 0) return 0;
    } else if (tag != PYIB_TAG_BYTES && tag != PYIB_TAG_BYTEARRAY) {
        return 0;
    }
    int32_t idx = pyib_list_index(val);
    int32_t len = pyib_list_lengths[idx];
    unsigned char *buf = (unsigned char *)malloc(len > 0 ? (size_t)len : 1);
    if (!buf) {
        fprintf(stderr, "pyib: out of memory in _ssl\n");
        exit(1);
    }
    for (int32_t i = 0; i < len; i++) {
        buf[i] = (unsigned char)((int64_t)pyib_list_value_ptrs[idx][i] & 0xff);
    }
    *out_buf = buf;
    *out_len = (size_t)len;
    return 1;
}

static char *dup_str_opt(double val, int32_t tag) {
    if (tag == PYIB_TAG_NONE) return NULL;
    if (tag == PYIB_TAG_STRING) {
        int32_t len = pyib_str_length(val);
        char *out = (char *)malloc((size_t)len + 1);
        if (!out) {
            fprintf(stderr, "pyib: out of memory in _ssl\n");
            exit(1);
        }
        if (len > 0) memcpy(out, pyib_str_buffer(val), (size_t)len);
        out[len] = '\0';
        return out;
    }
    return NULL;
}

static double make_openssl_err(int32_t kind, const char *fallback) {
    unsigned long e = ERR_get_error();
    if (e != 0) {
        char buf[256];
        ERR_error_string_n(e, buf, sizeof(buf));
        return make_err(kind, (int32_t)(e & 0x7fffffffUL), buf);
    }
    return make_err(kind, 1, fallback);
}

static double make_ssl_io_err(SSL *ssl, int rc, const char *fallback) {
    int err = SSL_get_error(ssl, rc);
    if (err == SSL_ERROR_ZERO_RETURN) {
        return make_err(1, err, "TLS/SSL connection has been closed (EOF)");
    }
    if (err == SSL_ERROR_WANT_READ) {
        return make_err(2, err, "The operation did not complete (read)");
    }
    if (err == SSL_ERROR_WANT_WRITE) {
        return make_err(3, err, "The operation did not complete (write)");
    }
    if (err == SSL_ERROR_SYSCALL) {
        if (errno != 0) {
            return make_err(0, errno, strerror(errno));
        }
        unsigned long e = ERR_get_error();
        if (e != 0) {
            char buf[256];
            ERR_error_string_n(e, buf, sizeof(buf));
            return make_err(0, (int32_t)(e & 0x7fffffffUL), buf);
        }
        return make_err(0, 0, "EOF occurred in violation of protocol");
    }
    long vr = SSL_get_verify_result(ssl);
    if (vr != X509_V_OK) {
        return make_err(4, (int32_t)vr, X509_verify_cert_error_string(vr));
    }
    return make_openssl_err(0, fallback);
}

static int32_t alloc_ctx_slot(PyibSslCtx *entry) {
    for (int32_t i = 1; i < ssl_ctxs_cap; i++) {
        if (ssl_ctxs[i] == NULL) {
            ssl_ctxs[i] = entry;
            return i;
        }
    }
    int32_t next_cap = (ssl_ctxs_cap == 0) ? 16 : ssl_ctxs_cap * 2;
    PyibSslCtx **grown = (PyibSslCtx **)realloc(ssl_ctxs, (size_t)next_cap * sizeof(PyibSslCtx *));
    if (!grown) {
        fprintf(stderr, "pyib: out of memory in _ssl\n");
        exit(1);
    }
    for (int32_t i = ssl_ctxs_cap; i < next_cap; i++) grown[i] = NULL;
    ssl_ctxs = grown;
    int32_t id = (ssl_ctxs_cap == 0) ? 1 : ssl_ctxs_cap;
    ssl_ctxs_cap = next_cap;
    ssl_ctxs[id] = entry;
    return id;
}

static PyibSslCtx *get_ctx(double id_f) {
    int32_t id = (int32_t)id_f;
    if (id <= 0 || id >= ssl_ctxs_cap) return NULL;
    return ssl_ctxs[id];
}

static int32_t alloc_ssl_slot(PyibSslObj *entry) {
    for (int32_t i = 1; i < ssl_objs_cap; i++) {
        if (ssl_objs[i] == NULL) {
            ssl_objs[i] = entry;
            return i;
        }
    }
    int32_t next_cap = (ssl_objs_cap == 0) ? 64 : ssl_objs_cap * 2;
    PyibSslObj **grown = (PyibSslObj **)realloc(ssl_objs, (size_t)next_cap * sizeof(PyibSslObj *));
    if (!grown) {
        fprintf(stderr, "pyib: out of memory in _ssl\n");
        exit(1);
    }
    for (int32_t i = ssl_objs_cap; i < next_cap; i++) grown[i] = NULL;
    ssl_objs = grown;
    int32_t id = (ssl_objs_cap == 0) ? 1 : ssl_objs_cap;
    ssl_objs_cap = next_cap;
    ssl_objs[id] = entry;
    return id;
}

static PyibSslObj *get_ssl(double id_f) {
    int32_t id = (int32_t)id_f;
    if (id <= 0 || id >= ssl_objs_cap) return NULL;
    return ssl_objs[id];
}

static int password_cb(char *buf, int size, int rwflag, void *userdata) {
    (void)rwflag;
    const char *pw = (const char *)userdata;
    if (!pw || size <= 0) return 0;
    size_t len = strlen(pw);
    if (len > (size_t)size) len = (size_t)size;
    memcpy(buf, pw, len);
    return (int)len;
}

static int alpn_select_cb(SSL *ssl, const unsigned char **out, unsigned char *outlen,
                          const unsigned char *in, unsigned int inlen, void *arg) {
    (void)ssl;
    PyibSslCtx *c = (PyibSslCtx *)arg;
    if (!c || !c->alpn_wire || c->alpn_len == 0) {
        return SSL_TLSEXT_ERR_NOACK;
    }
    unsigned char *selected = NULL;
    unsigned char selected_len = 0;
    int rc = SSL_select_next_proto(&selected, &selected_len,
                                   c->alpn_wire, c->alpn_len,
                                   in, inlen);
    if (rc == OPENSSL_NPN_NEGOTIATED) {
        *out = selected;
        *outlen = selected_len;
        return SSL_TLSEXT_ERR_OK;
    }
    return SSL_TLSEXT_ERR_NOACK;
}

static double x509_name_to_tuple(const X509_NAME *name) {
    double rdns = pyib_list_new();
    if (!name) return rdns;
    int count = X509_NAME_entry_count(name);
    for (int i = 0; i < count; i++) {
        const X509_NAME_ENTRY *entry = X509_NAME_get_entry(name, i);
        const ASN1_OBJECT *obj = X509_NAME_ENTRY_get_object(entry);
        const ASN1_STRING *data = X509_NAME_ENTRY_get_data(entry);
        int nid = OBJ_obj2nid(obj);
        const char *key = (nid != NID_undef) ? OBJ_nid2ln(nid) : "unknown";
        const unsigned char *val_ptr = ASN1_STRING_get0_data(data);
        int val_len = ASN1_STRING_length(data);
        double kv = pyib_list_new_reserved(2);
        pyib_list_append(kv, pyib_str_new(key, (int32_t)strlen(key)), PYIB_TAG_STRING);
        pyib_list_append(kv, pyib_str_new((const char *)val_ptr, (int32_t)val_len), PYIB_TAG_STRING);
        double rdn = pyib_list_new_reserved(1);
        pyib_list_append(rdn, kv, PYIB_TAG_TUPLE);
        pyib_list_append(rdns, rdn, PYIB_TAG_TUPLE);
    }
    return rdns;
}

static double asn1_time_to_str(const ASN1_TIME *t) {
    if (!t) return pyib_str_new("", 0);
    BIO *bio = BIO_new(BIO_s_mem());
    if (!bio) return pyib_str_new("", 0);
    ASN1_TIME_print(bio, t);
    char *ptr = NULL;
    long n = BIO_get_mem_data(bio, &ptr);
    double s = (n > 0 && ptr) ? pyib_str_new(ptr, (int32_t)n) : pyib_str_new("", 0);
    BIO_free(bio);
    return s;
}

double pyib_ssl_const(double name_id) {
    const char *name = pyib_str_buffer(name_id);
    int32_t len = pyib_str_length(name_id);
#define MATCH(s, v) if (len == (int32_t)(sizeof(s) - 1) && memcmp(name, s, (size_t)len) == 0) return (double)(v)
    MATCH("PROTOCOL_TLS", PYIB_PROTO_TLS);
    MATCH("PROTOCOL_SSLv23", PYIB_PROTO_TLS);
    MATCH("PROTOCOL_TLS_CLIENT", PYIB_PROTO_TLS_CLIENT);
    MATCH("PROTOCOL_TLS_SERVER", PYIB_PROTO_TLS_SERVER);
    MATCH("CERT_NONE", PYIB_CERT_NONE);
    MATCH("CERT_OPTIONAL", PYIB_CERT_OPTIONAL);
    MATCH("CERT_REQUIRED", PYIB_CERT_REQUIRED);
    MATCH("HAS_SNI", 1);
    MATCH("HAS_ALPN", 1);
    MATCH("HAS_TLSv1_2", 1);
#ifdef TLS1_3_VERSION
    MATCH("HAS_TLSv1_3", 1);
    MATCH("TLS1_3_VERSION", TLS1_3_VERSION);
#else
    MATCH("HAS_TLSv1_3", 0);
    MATCH("TLS1_3_VERSION", 0);
#endif
    MATCH("TLS1_2_VERSION", TLS1_2_VERSION);
#undef MATCH
    return -1.0;
}

double pyib_ssl_openssl_version(void) {
    const char *v = OpenSSL_version(OPENSSL_VERSION);
    if (!v) v = "OpenSSL";
    return make_ok(pyib_str_new(v, (int32_t)strlen(v)), PYIB_TAG_STRING);
}

double pyib_ssl_ctx_new(double protocol_f) {
    int proto = (int)protocol_f;
    const SSL_METHOD *method = (proto == PYIB_PROTO_TLS_SERVER) ? TLS_server_method() : TLS_client_method();
    ERR_clear_error();
    SSL_CTX *ctx = SSL_CTX_new(method);
    if (!ctx) return make_openssl_err(0, "SSL_CTX_new failed");
    PyibSslCtx *entry = (PyibSslCtx *)calloc(1, sizeof(PyibSslCtx));
    if (!entry) {
        SSL_CTX_free(ctx);
        fprintf(stderr, "pyib: out of memory in _ssl\n");
        exit(1);
    }
    entry->ctx = ctx;
    if (proto == PYIB_PROTO_TLS_CLIENT) {
        entry->verify_mode = PYIB_CERT_REQUIRED;
        entry->check_hostname = 1;
        SSL_CTX_set_verify(ctx, SSL_VERIFY_PEER, NULL);
    } else {
        entry->verify_mode = PYIB_CERT_NONE;
        entry->check_hostname = 0;
        SSL_CTX_set_verify(ctx, SSL_VERIFY_NONE, NULL);
    }
    SSL_CTX_set_min_proto_version(ctx, TLS1_2_VERSION);
    int32_t id = alloc_ctx_slot(entry);
    return make_ok((double)id, PYIB_TAG_INT);
}

void pyib_ssl_ctx_free(double ctx_id_f) {
    int32_t id = (int32_t)ctx_id_f;
    if (id <= 0 || id >= ssl_ctxs_cap || ssl_ctxs[id] == NULL) return;
    PyibSslCtx *entry = ssl_ctxs[id];
    ssl_ctxs[id] = NULL;
    if (entry->ctx) SSL_CTX_free(entry->ctx);
    free(entry->alpn_wire);
    free(entry->password);
    free(entry);
}

double pyib_ssl_ctx_set_verify(double ctx_id_f, double mode_f) {
    PyibSslCtx *entry = get_ctx(ctx_id_f);
    if (!entry) return make_err(5, EINVAL, "Invalid SSLContext");
    int mode = (int)mode_f;
    entry->verify_mode = mode;
    if (mode == PYIB_CERT_NONE) {
        SSL_CTX_set_verify(entry->ctx, SSL_VERIFY_NONE, NULL);
    } else if (mode == PYIB_CERT_OPTIONAL) {
        SSL_CTX_set_verify(entry->ctx, SSL_VERIFY_PEER, NULL);
    } else if (mode == PYIB_CERT_REQUIRED) {
        SSL_CTX_set_verify(entry->ctx, SSL_VERIFY_PEER | SSL_VERIFY_FAIL_IF_NO_PEER_CERT, NULL);
    } else {
        return make_err(5, EINVAL, "Invalid value for verify_mode");
    }
    return make_ok(0.0, PYIB_TAG_NONE);
}

double pyib_ssl_ctx_set_check_hostname(double ctx_id_f, double flag_f) {
    PyibSslCtx *entry = get_ctx(ctx_id_f);
    if (!entry) return make_err(5, EINVAL, "Invalid SSLContext");
    entry->check_hostname = ((int)flag_f != 0) ? 1 : 0;
    return make_ok(0.0, PYIB_TAG_NONE);
}

double pyib_ssl_ctx_load_default_verify_paths(double ctx_id_f) {
    PyibSslCtx *entry = get_ctx(ctx_id_f);
    if (!entry) return make_err(5, EINVAL, "Invalid SSLContext");
    ERR_clear_error();
    if (SSL_CTX_set_default_verify_paths(entry->ctx) != 1) {
        return make_openssl_err(0, "SSL_CTX_set_default_verify_paths failed");
    }
    return make_ok(0.0, PYIB_TAG_NONE);
}

double pyib_ssl_ctx_load_verify_locations(double ctx_id_f, double cafile, int32_t cafile_tag,
                                          double capath, int32_t capath_tag) {
    PyibSslCtx *entry = get_ctx(ctx_id_f);
    if (!entry) return make_err(5, EINVAL, "Invalid SSLContext");
    char *cf = dup_str_opt(cafile, cafile_tag);
    char *cp = dup_str_opt(capath, capath_tag);
    if (!cf && !cp) {
        return make_err(5, EINVAL, "cafile or capath must be provided");
    }
    ERR_clear_error();
    int rc = SSL_CTX_load_verify_locations(entry->ctx, cf, cp);
    free(cf);
    free(cp);
    if (rc != 1) return make_openssl_err(0, "SSL_CTX_load_verify_locations failed");
    return make_ok(0.0, PYIB_TAG_NONE);
}

double pyib_ssl_ctx_load_cert_chain(double ctx_id_f, double certfile_id,
                                    double keyfile, int32_t keyfile_tag,
                                    double password, int32_t password_tag) {
    PyibSslCtx *entry = get_ctx(ctx_id_f);
    if (!entry) return make_err(5, EINVAL, "Invalid SSLContext");
    char *certfile = dup_str_opt(certfile_id, PYIB_TAG_STRING);
    char *kf = dup_str_opt(keyfile, keyfile_tag);
    char *pw = dup_str_opt(password, password_tag);
    if (!certfile) {
        free(kf);
        free(pw);
        return make_err(5, EINVAL, "certfile must be a str");
    }
    if (pw) {
        free(entry->password);
        entry->password = pw;
        SSL_CTX_set_default_passwd_cb(entry->ctx, password_cb);
        SSL_CTX_set_default_passwd_cb_userdata(entry->ctx, entry->password);
    }
    ERR_clear_error();
    if (SSL_CTX_use_certificate_chain_file(entry->ctx, certfile) != 1) {
        free(certfile);
        free(kf);
        return make_openssl_err(0, "Failed to load certificate chain");
    }
    const char *key_path = kf ? kf : certfile;
    if (SSL_CTX_use_PrivateKey_file(entry->ctx, key_path, SSL_FILETYPE_PEM) != 1) {
        free(certfile);
        free(kf);
        return make_openssl_err(0, "Failed to load private key");
    }
    free(certfile);
    free(kf);
    if (SSL_CTX_check_private_key(entry->ctx) != 1) {
        return make_openssl_err(0, "Private key does not match certificate");
    }
    return make_ok(0.0, PYIB_TAG_NONE);
}

double pyib_ssl_ctx_set_alpn_protocols(double ctx_id_f, double protos_id) {
    PyibSslCtx *entry = get_ctx(ctx_id_f);
    if (!entry) return make_err(5, EINVAL, "Invalid SSLContext");
    int32_t idx = pyib_list_index(protos_id);
    int32_t count = pyib_list_lengths[idx];
    size_t total = 0;
    for (int32_t i = 0; i < count; i++) {
        if (pyib_list_tag_ptrs[idx][i] != PYIB_TAG_STRING) {
            return make_err(5, EINVAL, "ALPN protocols must be strings");
        }
        int32_t l = pyib_str_length(pyib_list_value_ptrs[idx][i]);
        if (l <= 0 || l > 255) {
            return make_err(5, EINVAL, "ALPN protocol length must be 1-255");
        }
        total += (size_t)l + 1;
    }
    unsigned char *wire = (unsigned char *)malloc(total > 0 ? total : 1);
    if (!wire) {
        fprintf(stderr, "pyib: out of memory in _ssl\n");
        exit(1);
    }
    size_t pos = 0;
    for (int32_t i = 0; i < count; i++) {
        double s = pyib_list_value_ptrs[idx][i];
        int32_t l = pyib_str_length(s);
        wire[pos++] = (unsigned char)l;
        memcpy(wire + pos, pyib_str_buffer(s), (size_t)l);
        pos += (size_t)l;
    }
    free(entry->alpn_wire);
    entry->alpn_wire = wire;
    entry->alpn_len = (unsigned int)total;
    if (total > 0) {
        if (SSL_CTX_set_alpn_protos(entry->ctx, wire, (unsigned int)total) != 0) {
            return make_openssl_err(0, "SSL_CTX_set_alpn_protos failed");
        }
        SSL_CTX_set_alpn_select_cb(entry->ctx, alpn_select_cb, entry);
    }
    return make_ok(0.0, PYIB_TAG_NONE);
}

double pyib_ssl_ctx_set_ciphers(double ctx_id_f, double ciphers_id) {
    PyibSslCtx *entry = get_ctx(ctx_id_f);
    if (!entry) return make_err(5, EINVAL, "Invalid SSLContext");
    char *cs = dup_str_opt(ciphers_id, PYIB_TAG_STRING);
    if (!cs) return make_err(5, EINVAL, "ciphers must be a str");
    ERR_clear_error();
    int rc = SSL_CTX_set_cipher_list(entry->ctx, cs);
    free(cs);
    if (rc != 1) return make_openssl_err(0, "No cipher can be selected");
    return make_ok(0.0, PYIB_TAG_NONE);
}

double pyib_ssl_ctx_set_min_proto_version(double ctx_id_f, double ver_f) {
    PyibSslCtx *entry = get_ctx(ctx_id_f);
    if (!entry) return make_err(5, EINVAL, "Invalid SSLContext");
    if (SSL_CTX_set_min_proto_version(entry->ctx, (int)ver_f) != 1) {
        return make_openssl_err(0, "Failed to set minimum TLS protocol version");
    }
    return make_ok(0.0, PYIB_TAG_NONE);
}

double pyib_ssl_new(double ctx_id_f, double fd_f, double server_side_f,
                    double server_hostname, int32_t host_tag) {
    PyibSslCtx *c = get_ctx(ctx_id_f);
    if (!c) return make_err(5, EINVAL, "Invalid SSLContext");
    int server_side = ((int)server_side_f != 0) ? 1 : 0;
    ERR_clear_error();
    SSL *ssl = SSL_new(c->ctx);
    if (!ssl) return make_openssl_err(0, "SSL_new failed");
    int fd = (int)fd_f;
    if (SSL_set_fd(ssl, fd) != 1) {
        SSL_free(ssl);
        return make_openssl_err(0, "SSL_set_fd failed");
    }
    char *host = dup_str_opt(server_hostname, host_tag);
    if (!server_side && host && host[0] != '\0') {
        SSL_set_tlsext_host_name(ssl, host);
        if (c->check_hostname && c->verify_mode != PYIB_CERT_NONE) {
            if (SSL_set1_host(ssl, host) != 1) {
                free(host);
                SSL_free(ssl);
                return make_openssl_err(0, "SSL_set1_host failed");
            }
        }
    }
    free(host);
    if (server_side) {
        SSL_set_accept_state(ssl);
    } else {
        SSL_set_connect_state(ssl);
    }
    PyibSslObj *obj = (PyibSslObj *)calloc(1, sizeof(PyibSslObj));
    if (!obj) {
        SSL_free(ssl);
        fprintf(stderr, "pyib: out of memory in _ssl\n");
        exit(1);
    }
    obj->ssl = ssl;
    obj->ctx_id = (int)ctx_id_f;
    obj->fd = fd;
    obj->server_side = server_side;
    int32_t id = alloc_ssl_slot(obj);
    return make_ok((double)id, PYIB_TAG_INT);
}

double pyib_ssl_handshake(double ssl_id_f) {
    PyibSslObj *obj = get_ssl(ssl_id_f);
    if (!obj || !obj->ssl) return make_err(0, EBADF, "SSL object is closed");
    ERR_clear_error();
    pyib_gc_enter_blocking();
    int rc = SSL_do_handshake(obj->ssl);
    int saved = errno;
    pyib_gc_leave_blocking();
    errno = saved;
    if (rc == 1) return make_ok(0.0, PYIB_TAG_NONE);
    return make_ssl_io_err(obj->ssl, rc, "SSL handshake failed");
}

double pyib_ssl_read(double ssl_id_f, double nbytes_f) {
    PyibSslObj *obj = get_ssl(ssl_id_f);
    if (!obj || !obj->ssl) return make_err(0, EBADF, "SSL object is closed");
    int32_t cap = (int32_t)nbytes_f;
    if (cap < 0) return make_err(5, EINVAL, "negative buffer size in SSL read");
    if (cap == 0) return make_ok(bytes_from_raw(NULL, 0), PYIB_TAG_BYTES);
    unsigned char *buf = (unsigned char *)malloc((size_t)cap);
    if (!buf) {
        fprintf(stderr, "pyib: out of memory in _ssl.read\n");
        exit(1);
    }
    ERR_clear_error();
    pyib_gc_enter_blocking();
    int got = SSL_read(obj->ssl, buf, cap);
    int saved = errno;
    pyib_gc_leave_blocking();
    errno = saved;
    if (got > 0) {
        double out = bytes_from_raw(buf, (size_t)got);
        free(buf);
        return make_ok(out, PYIB_TAG_BYTES);
    }
    free(buf);
    int err = SSL_get_error(obj->ssl, got);
    if (err == SSL_ERROR_ZERO_RETURN) {
        return make_ok(bytes_from_raw(NULL, 0), PYIB_TAG_BYTES);
    }
    return make_ssl_io_err(obj->ssl, got, "SSL read failed");
}

double pyib_ssl_write(double ssl_id_f, double data, int32_t data_tag) {
    PyibSslObj *obj = get_ssl(ssl_id_f);
    if (!obj || !obj->ssl) return make_err(0, EBADF, "SSL object is closed");
    unsigned char *buf = NULL;
    size_t len = 0;
    if (!extract_bytes(data, data_tag, &buf, &len)) {
        return make_err(5, EINVAL, "a bytes-like object is required");
    }
    if (len == 0) {
        free(buf);
        return make_ok(0.0, PYIB_TAG_INT);
    }
    ERR_clear_error();
    pyib_gc_enter_blocking();
    int sent = SSL_write(obj->ssl, buf, (int)len);
    int saved = errno;
    pyib_gc_leave_blocking();
    errno = saved;
    free(buf);
    if (sent > 0) return make_ok((double)sent, PYIB_TAG_INT);
    return make_ssl_io_err(obj->ssl, sent, "SSL write failed");
}

double pyib_ssl_shutdown(double ssl_id_f) {
    PyibSslObj *obj = get_ssl(ssl_id_f);
    if (!obj || !obj->ssl) return make_ok(0.0, PYIB_TAG_NONE);
    ERR_clear_error();
    pyib_gc_enter_blocking();
    int rc = SSL_shutdown(obj->ssl);
    int saved = errno;
    pyib_gc_leave_blocking();
    errno = saved;
    if (rc >= 0) return make_ok(0.0, PYIB_TAG_NONE);
    return make_ssl_io_err(obj->ssl, rc, "SSL shutdown failed");
}

void pyib_ssl_free(double ssl_id_f) {
    int32_t id = (int32_t)ssl_id_f;
    if (id <= 0 || id >= ssl_objs_cap || ssl_objs[id] == NULL) return;
    PyibSslObj *obj = ssl_objs[id];
    ssl_objs[id] = NULL;
    if (obj->ssl) SSL_free(obj->ssl);
    free(obj);
}

double pyib_ssl_version(double ssl_id_f) {
    PyibSslObj *obj = get_ssl(ssl_id_f);
    if (!obj || !obj->ssl) return make_ok(0.0, PYIB_TAG_NONE);
    const char *v = SSL_get_version(obj->ssl);
    if (!v) return make_ok(0.0, PYIB_TAG_NONE);
    return make_ok(pyib_str_new(v, (int32_t)strlen(v)), PYIB_TAG_STRING);
}

double pyib_ssl_cipher(double ssl_id_f) {
    PyibSslObj *obj = get_ssl(ssl_id_f);
    if (!obj || !obj->ssl) return make_ok(0.0, PYIB_TAG_NONE);
    const SSL_CIPHER *c = SSL_get_current_cipher(obj->ssl);
    if (!c) return make_ok(0.0, PYIB_TAG_NONE);
    const char *name = SSL_CIPHER_get_name(c);
    const char *ver = SSL_CIPHER_get_version(c);
    int bits = SSL_CIPHER_get_bits(c, NULL);
    double tup = pyib_list_new_reserved(3);
    pyib_list_append(tup, pyib_str_new(name, (int32_t)strlen(name)), PYIB_TAG_STRING);
    pyib_list_append(tup, pyib_str_new(ver, (int32_t)strlen(ver)), PYIB_TAG_STRING);
    pyib_list_append(tup, (double)bits, PYIB_TAG_INT);
    return make_ok(tup, PYIB_TAG_TUPLE);
}

double pyib_ssl_selected_alpn(double ssl_id_f) {
    PyibSslObj *obj = get_ssl(ssl_id_f);
    if (!obj || !obj->ssl) return make_ok(0.0, PYIB_TAG_NONE);
    const unsigned char *data = NULL;
    unsigned int len = 0;
    SSL_get0_alpn_selected(obj->ssl, &data, &len);
    if (!data || len == 0) return make_ok(0.0, PYIB_TAG_NONE);
    return make_ok(pyib_str_new((const char *)data, (int32_t)len), PYIB_TAG_STRING);
}

double pyib_ssl_getpeercert(double ssl_id_f, double binary_form_f) {
    PyibSslObj *obj = get_ssl(ssl_id_f);
    if (!obj || !obj->ssl) return make_ok(0.0, PYIB_TAG_NONE);
#if OPENSSL_VERSION_NUMBER >= 0x30000000L
    X509 *cert = SSL_get1_peer_certificate(obj->ssl);
#else
    X509 *cert = SSL_get_peer_certificate(obj->ssl);
#endif
    if (!cert) return make_ok(0.0, PYIB_TAG_NONE);
    if ((int)binary_form_f != 0) {
        int len = i2d_X509(cert, NULL);
        if (len <= 0) {
            X509_free(cert);
            return make_openssl_err(0, "Failed to encode peer certificate");
        }
        unsigned char *der = (unsigned char *)malloc((size_t)len);
        if (!der) {
            X509_free(cert);
            fprintf(stderr, "pyib: out of memory in _ssl.getpeercert\n");
            exit(1);
        }
        unsigned char *p = der;
        int written = i2d_X509(cert, &p);
        X509_free(cert);
        if (written <= 0) {
            free(der);
            return make_openssl_err(0, "Failed to encode peer certificate");
        }
        double out = bytes_from_raw(der, (size_t)written);
        free(der);
        return make_ok(out, PYIB_TAG_BYTES);
    }
    double d = pyib_dict_new();
    double k_sub = pyib_str_new("subject", 7);
    double k_iss = pyib_str_new("issuer", 6);
    double k_ver = pyib_str_new("version", 7);
    double k_sn = pyib_str_new("serialNumber", 12);
    double k_nb = pyib_str_new("notBefore", 9);
    double k_na = pyib_str_new("notAfter", 8);
    pyib_dict_store(d, k_sub, PYIB_TAG_STRING, x509_name_to_tuple(X509_get_subject_name(cert)), PYIB_TAG_TUPLE);
    pyib_dict_store(d, k_iss, PYIB_TAG_STRING, x509_name_to_tuple(X509_get_issuer_name(cert)), PYIB_TAG_TUPLE);
    pyib_dict_store(d, k_ver, PYIB_TAG_STRING, (double)(X509_get_version(cert) + 1), PYIB_TAG_INT);
    const ASN1_INTEGER *serial = X509_get0_serialNumber(cert);
    if (serial) {
        BIGNUM *bn = ASN1_INTEGER_to_BN(serial, NULL);
        if (bn) {
            char *hex = BN_bn2hex(bn);
            if (hex) {
                pyib_dict_store(d, k_sn, PYIB_TAG_STRING, pyib_str_new(hex, (int32_t)strlen(hex)), PYIB_TAG_STRING);
                OPENSSL_free(hex);
            }
            BN_free(bn);
        }
    }
    pyib_dict_store(d, k_nb, PYIB_TAG_STRING, asn1_time_to_str(X509_get0_notBefore(cert)), PYIB_TAG_STRING);
    pyib_dict_store(d, k_na, PYIB_TAG_STRING, asn1_time_to_str(X509_get0_notAfter(cert)), PYIB_TAG_STRING);
    X509_free(cert);
    return make_ok(d, PYIB_TAG_DICT);
}

double pyib_ssl_pending(double ssl_id_f) {
    PyibSslObj *obj = get_ssl(ssl_id_f);
    if (!obj || !obj->ssl) return make_ok(0.0, PYIB_TAG_INT);
    return make_ok((double)SSL_pending(obj->ssl), PYIB_TAG_INT);
}

#else /* !HAVE_OPENSSL */

static double no_ssl_err(void) {
    return make_err(0, ENOSYS, "SSL support is not available (OpenSSL headers were not found at build time)");
}

double pyib_ssl_const(double name_id) {
    const char *name = pyib_str_buffer(name_id);
    int32_t len = pyib_str_length(name_id);
#define MATCH(s, v) if (len == (int32_t)(sizeof(s) - 1) && memcmp(name, s, (size_t)len) == 0) return (double)(v)
    MATCH("PROTOCOL_TLS", 2);
    MATCH("PROTOCOL_SSLv23", 2);
    MATCH("PROTOCOL_TLS_CLIENT", 16);
    MATCH("PROTOCOL_TLS_SERVER", 17);
    MATCH("CERT_NONE", 0);
    MATCH("CERT_OPTIONAL", 1);
    MATCH("CERT_REQUIRED", 2);
    MATCH("HAS_SNI", 0);
    MATCH("HAS_ALPN", 0);
    MATCH("HAS_TLSv1_2", 0);
    MATCH("HAS_TLSv1_3", 0);
    MATCH("TLS1_2_VERSION", 0x0303);
    MATCH("TLS1_3_VERSION", 0x0304);
#undef MATCH
    return -1.0;
}

double pyib_ssl_openssl_version(void) { return no_ssl_err(); }
double pyib_ssl_ctx_new(double protocol_f) { (void)protocol_f; return no_ssl_err(); }
void pyib_ssl_ctx_free(double ctx_id_f) { (void)ctx_id_f; }
double pyib_ssl_ctx_set_verify(double ctx_id_f, double mode_f) { (void)ctx_id_f; (void)mode_f; return no_ssl_err(); }
double pyib_ssl_ctx_set_check_hostname(double ctx_id_f, double flag_f) { (void)ctx_id_f; (void)flag_f; return no_ssl_err(); }
double pyib_ssl_ctx_load_default_verify_paths(double ctx_id_f) { (void)ctx_id_f; return no_ssl_err(); }
double pyib_ssl_ctx_load_verify_locations(double ctx_id_f, double cafile, int32_t cafile_tag, double capath, int32_t capath_tag) {
    (void)ctx_id_f; (void)cafile; (void)cafile_tag; (void)capath; (void)capath_tag;
    return no_ssl_err();
}
double pyib_ssl_ctx_load_cert_chain(double ctx_id_f, double certfile_id, double keyfile, int32_t keyfile_tag, double password, int32_t password_tag) {
    (void)ctx_id_f; (void)certfile_id; (void)keyfile; (void)keyfile_tag; (void)password; (void)password_tag;
    return no_ssl_err();
}
double pyib_ssl_ctx_set_alpn_protocols(double ctx_id_f, double protos_id) { (void)ctx_id_f; (void)protos_id; return no_ssl_err(); }
double pyib_ssl_ctx_set_ciphers(double ctx_id_f, double ciphers_id) { (void)ctx_id_f; (void)ciphers_id; return no_ssl_err(); }
double pyib_ssl_ctx_set_min_proto_version(double ctx_id_f, double ver_f) { (void)ctx_id_f; (void)ver_f; return no_ssl_err(); }
double pyib_ssl_new(double ctx_id_f, double fd_f, double server_side_f, double server_hostname, int32_t host_tag) {
    (void)ctx_id_f; (void)fd_f; (void)server_side_f; (void)server_hostname; (void)host_tag;
    return no_ssl_err();
}
double pyib_ssl_handshake(double ssl_id_f) { (void)ssl_id_f; return no_ssl_err(); }
double pyib_ssl_read(double ssl_id_f, double nbytes_f) { (void)ssl_id_f; (void)nbytes_f; return no_ssl_err(); }
double pyib_ssl_write(double ssl_id_f, double data, int32_t data_tag) { (void)ssl_id_f; (void)data; (void)data_tag; return no_ssl_err(); }
double pyib_ssl_shutdown(double ssl_id_f) { (void)ssl_id_f; return no_ssl_err(); }
void pyib_ssl_free(double ssl_id_f) { (void)ssl_id_f; }
double pyib_ssl_version(double ssl_id_f) { (void)ssl_id_f; return no_ssl_err(); }
double pyib_ssl_cipher(double ssl_id_f) { (void)ssl_id_f; return no_ssl_err(); }
double pyib_ssl_selected_alpn(double ssl_id_f) { (void)ssl_id_f; return no_ssl_err(); }
double pyib_ssl_getpeercert(double ssl_id_f, double binary_form_f) { (void)ssl_id_f; (void)binary_form_f; return no_ssl_err(); }
double pyib_ssl_pending(double ssl_id_f) { (void)ssl_id_f; return no_ssl_err(); }

#endif /* HAVE_OPENSSL */
