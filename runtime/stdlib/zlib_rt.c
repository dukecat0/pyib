/* Native `_zlib` runtime primitives backed by vendored `third_party/zlib`.
 *
 * Every exported fallible helper returns a 2-tuple `(result, err)` where `err`
 * is `None` on success or a `str` message on failure (converted to `zlib.error`
 * by the `zlib` virtual module in `src/frontend/virtual_stdlib.rs`). */

#include "pyib_rt.h"
#include "zlib.h"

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

static double make_err(const char *msg) {
    double tup = pyib_list_new_reserved(2);
    pyib_list_append(tup, 0.0, PYIB_TAG_NONE);
    pyib_list_append(tup, pyib_str_new(msg, (int32_t)strlen(msg)), PYIB_TAG_STRING);
    return tup;
}

static double bytes_from_raw(const unsigned char *buf, size_t n) {
    double out = pyib_list_new_reserved((int32_t)(n > 0x7fffffffULL ? 0 : n));
    for (size_t i = 0; i < n; i++) {
        pyib_list_append(out, (double)buf[i], PYIB_TAG_INT);
    }
    return out;
}

/* Copy a bytes/bytearray/list-of-ints buffer into a freshly allocated buffer.
 * Returns NULL on invalid type (with *err_msg set). Caller frees *out_buf. */
static int extract_bytes(double val, int32_t tag, unsigned char **out_buf, size_t *out_len,
                         const char **err_msg) {
    if (tag != PYIB_TAG_BYTES && tag != PYIB_TAG_BYTEARRAY) {
        *err_msg = "a bytes-like object is required";
        return 0;
    }
    int32_t idx = pyib_list_index(val);
    int32_t len = pyib_list_lengths[idx];
    unsigned char *buf = (unsigned char *)malloc(len > 0 ? (size_t)len : 1);
    if (!buf) {
        fprintf(stderr, "pyib: out of memory in _zlib\n");
        exit(1);
    }
    for (int32_t i = 0; i < len; i++) {
        buf[i] = (unsigned char)((int64_t)pyib_list_value_ptrs[idx][i] & 0xff);
    }
    *out_buf = buf;
    *out_len = (size_t)len;
    return 1;
}

static const char *zerr_msg(z_stream *strm, int rc, const char *fallback) {
    if (strm && strm->msg && strm->msg[0] != '\0') return strm->msg;
    switch (rc) {
        case Z_MEM_ERROR: return "Out of memory";
        case Z_BUF_ERROR: return "Buffer error";
        case Z_STREAM_ERROR: return "Stream error";
        case Z_DATA_ERROR: return "Invalid or incomplete input data";
        case Z_VERSION_ERROR: return "Incompatible zlib version";
        default: return fallback;
    }
}

double pyib_zlib_version(void) {
    const char *v = zlibVersion();
    return pyib_str_new(v, (int32_t)strlen(v));
}

double pyib_zlib_adler32(double data, int32_t data_tag, double value_f) {
    unsigned char *buf = NULL;
    size_t len = 0;
    const char *err = NULL;
    if (!extract_bytes(data, data_tag, &buf, &len, &err)) {
        return make_err(err);
    }
    uLong crc = (uLong)((uint32_t)(int64_t)value_f);
    size_t off = 0;
    while (off < len) {
        size_t chunk = len - off;
        if (chunk > 0xffffffffu) chunk = 0xffffffffu;
        crc = adler32(crc, buf + off, (uInt)chunk);
        off += chunk;
    }
    free(buf);
    return make_ok((double)(uint32_t)(crc & 0xffffffffu), PYIB_TAG_INT);
}

double pyib_zlib_crc32(double data, int32_t data_tag, double value_f) {
    unsigned char *buf = NULL;
    size_t len = 0;
    const char *err = NULL;
    if (!extract_bytes(data, data_tag, &buf, &len, &err)) {
        return make_err(err);
    }
    uLong crc = (uLong)((uint32_t)(int64_t)value_f);
    size_t off = 0;
    while (off < len) {
        size_t chunk = len - off;
        if (chunk > 0xffffffffu) chunk = 0xffffffffu;
        crc = crc32(crc, buf + off, (uInt)chunk);
        off += chunk;
    }
    free(buf);
    return make_ok((double)(uint32_t)(crc & 0xffffffffu), PYIB_TAG_INT);
}

double pyib_zlib_compress(double data, int32_t data_tag, double level_f, double wbits_f) {
    unsigned char *in_buf = NULL;
    size_t in_len = 0;
    const char *err = NULL;
    if (!extract_bytes(data, data_tag, &in_buf, &in_len, &err)) {
        return make_err(err);
    }
    int level = (int)level_f;
    int wbits = (int)wbits_f;
    z_stream strm;
    memset(&strm, 0, sizeof(strm));
    int rc = deflateInit2(&strm, level, Z_DEFLATED, wbits, 8, Z_DEFAULT_STRATEGY);
    if (rc != Z_OK) {
        free(in_buf);
        return make_err(zerr_msg(&strm, rc, "Bad compression level or wbits"));
    }
    uLong bound = deflateBound(&strm, (uLong)in_len);
    size_t cap = (size_t)bound + 64;
    unsigned char *out_buf = (unsigned char *)malloc(cap);
    if (!out_buf) {
        deflateEnd(&strm);
        free(in_buf);
        return make_err("Out of memory");
    }
    strm.next_in = (Bytef *)in_buf;
    strm.avail_in = (uInt)in_len;
    strm.next_out = out_buf;
    strm.avail_out = (uInt)cap;
    size_t total = 0;
    for (;;) {
        rc = deflate(&strm, Z_FINISH);
        total = cap - (size_t)strm.avail_out;
        if (rc == Z_STREAM_END) break;
        if (rc != Z_OK) {
            const char *m = zerr_msg(&strm, rc, "Error during compression");
            deflateEnd(&strm);
            free(out_buf);
            free(in_buf);
            return make_err(m);
        }
        size_t new_cap = cap * 2;
        unsigned char *grown = (unsigned char *)realloc(out_buf, new_cap);
        if (!grown) {
            deflateEnd(&strm);
            free(out_buf);
            free(in_buf);
            return make_err("Out of memory");
        }
        out_buf = grown;
        strm.next_out = out_buf + total;
        strm.avail_out = (uInt)(new_cap - total);
        cap = new_cap;
    }
    deflateEnd(&strm);
    free(in_buf);
    double res = bytes_from_raw(out_buf, total);
    free(out_buf);
    return make_ok(res, PYIB_TAG_BYTES);
}

double pyib_zlib_decompress(double data, int32_t data_tag, double wbits_f) {
    unsigned char *in_buf = NULL;
    size_t in_len = 0;
    const char *err = NULL;
    if (!extract_bytes(data, data_tag, &in_buf, &in_len, &err)) {
        return make_err(err);
    }
    int wbits = (int)wbits_f;
    z_stream strm;
    memset(&strm, 0, sizeof(strm));
    int rc = inflateInit2(&strm, wbits);
    if (rc != Z_OK) {
        free(in_buf);
        return make_err(zerr_msg(&strm, rc, "Invalid initialization option"));
    }
    size_t cap = in_len < 1024 ? 4096 : in_len * 4;
    if (cap < 4096) cap = 4096;
    unsigned char *out_buf = (unsigned char *)malloc(cap);
    if (!out_buf) {
        inflateEnd(&strm);
        free(in_buf);
        return make_err("Out of memory");
    }
    strm.next_in = (Bytef *)in_buf;
    strm.avail_in = (uInt)in_len;
    size_t total = 0;
    for (;;) {
        if (total == cap) {
            size_t new_cap = cap * 2;
            unsigned char *grown = (unsigned char *)realloc(out_buf, new_cap);
            if (!grown) {
                inflateEnd(&strm);
                free(out_buf);
                free(in_buf);
                return make_err("Out of memory");
            }
            out_buf = grown;
            cap = new_cap;
        }
        strm.next_out = out_buf + total;
        strm.avail_out = (uInt)(cap - total);
        rc = inflate(&strm, Z_NO_FLUSH);
        total = cap - (size_t)strm.avail_out;
        if (rc == Z_STREAM_END) break;
        if (rc == Z_OK) {
            if (strm.avail_in == 0 && strm.avail_out > 0) {
                inflateEnd(&strm);
                free(out_buf);
                free(in_buf);
                return make_err("Error -5 while decompressing data: incomplete or truncated stream");
            }
            continue;
        }
        if (rc == Z_BUF_ERROR && strm.avail_out == 0) continue;
        if (rc == Z_BUF_ERROR) {
            inflateEnd(&strm);
            free(out_buf);
            free(in_buf);
            return make_err("Error -5 while decompressing data: incomplete or truncated stream");
        }
        const char *m = zerr_msg(&strm, rc, "Error while decompressing data");
        inflateEnd(&strm);
        free(out_buf);
        free(in_buf);
        return make_err(m);
    }
    inflateEnd(&strm);
    free(in_buf);
    double res = bytes_from_raw(out_buf, total);
    free(out_buf);
    return make_ok(res, PYIB_TAG_BYTES);
}

/* Streaming compressor/decompressor handle table. */
typedef struct {
    int in_use;
    int is_compress;
    int finished;
    z_stream strm;
} ZlibStream;

static ZlibStream *z_streams = NULL;
static int z_streams_cap = 0;

static int alloc_stream(int is_compress) {
    for (int i = 0; i < z_streams_cap; i++) {
        if (!z_streams[i].in_use) {
            memset(&z_streams[i], 0, sizeof(ZlibStream));
            z_streams[i].in_use = 1;
            z_streams[i].is_compress = is_compress;
            return i + 1;
        }
    }
    int new_cap = z_streams_cap == 0 ? 16 : z_streams_cap * 2;
    ZlibStream *grown = (ZlibStream *)realloc(z_streams, (size_t)new_cap * sizeof(ZlibStream));
    if (!grown) {
        fprintf(stderr, "pyib: out of memory in _zlib stream table\n");
        exit(1);
    }
    for (int i = z_streams_cap; i < new_cap; i++) {
        memset(&grown[i], 0, sizeof(ZlibStream));
    }
    z_streams = grown;
    int idx = z_streams_cap;
    z_streams_cap = new_cap;
    z_streams[idx].in_use = 1;
    z_streams[idx].is_compress = is_compress;
    return idx + 1;
}

static ZlibStream *get_stream(double handle_f, int expect_compress) {
    int id = (int)handle_f;
    if (id < 1 || id > z_streams_cap) return NULL;
    ZlibStream *s = &z_streams[id - 1];
    if (!s->in_use || s->is_compress != expect_compress) return NULL;
    return s;
}

double pyib_zlib_compressobj_new(double level_f, double method_f, double wbits_f,
                                 double memlevel_f, double strategy_f,
                                 double zdict, int32_t zdict_tag) {
    int id = alloc_stream(1);
    ZlibStream *s = &z_streams[id - 1];
    int rc = deflateInit2(&s->strm, (int)level_f, (int)method_f, (int)wbits_f,
                          (int)memlevel_f, (int)strategy_f);
    if (rc != Z_OK) {
        const char *m = zerr_msg(&s->strm, rc, "Invalid initialization option");
        s->in_use = 0;
        return make_err(m);
    }
    if (zdict_tag != PYIB_TAG_NONE) {
        unsigned char *dbuf = NULL;
        size_t dlen = 0;
        const char *err = NULL;
        if (!extract_bytes(zdict, zdict_tag, &dbuf, &dlen, &err)) {
            deflateEnd(&s->strm);
            s->in_use = 0;
            return make_err(err);
        }
        rc = deflateSetDictionary(&s->strm, dbuf, (uInt)dlen);
        free(dbuf);
        if (rc != Z_OK) {
            deflateEnd(&s->strm);
            s->in_use = 0;
            return make_err("Invalid dictionary");
        }
    }
    return make_ok((double)id, PYIB_TAG_INT);
}

static double deflate_step(ZlibStream *s, const unsigned char *in_buf, size_t in_len, int flush) {
    size_t cap = in_len < 1024 ? 4096 : in_len * 2 + 128;
    unsigned char *out_buf = (unsigned char *)malloc(cap);
    if (!out_buf) return make_err("Out of memory");
    s->strm.next_in = (Bytef *)(in_buf ? in_buf : (const unsigned char *)"");
    s->strm.avail_in = (uInt)in_len;
    size_t total = 0;
    for (;;) {
        if (total == cap) {
            size_t new_cap = cap * 2;
            unsigned char *grown = (unsigned char *)realloc(out_buf, new_cap);
            if (!grown) {
                free(out_buf);
                return make_err("Out of memory");
            }
            out_buf = grown;
            cap = new_cap;
        }
        s->strm.next_out = out_buf + total;
        s->strm.avail_out = (uInt)(cap - total);
        int rc = deflate(&s->strm, flush);
        total = cap - (size_t)s->strm.avail_out;
        if (rc == Z_STREAM_END) {
            if (flush == Z_FINISH) s->finished = 1;
            break;
        }
        if (rc == Z_OK) {
            if (flush == Z_FINISH) continue;
            if (s->strm.avail_in == 0 && s->strm.avail_out > 0) break;
            continue;
        }
        if (rc == Z_BUF_ERROR && s->strm.avail_out == 0) continue;
        if (rc == Z_BUF_ERROR) break;
        const char *m = zerr_msg(&s->strm, rc, "Error during compression");
        free(out_buf);
        return make_err(m);
    }
    double res = bytes_from_raw(out_buf, total);
    free(out_buf);
    return make_ok(res, PYIB_TAG_BYTES);
}

double pyib_zlib_compressobj_compress(double handle_f, double data, int32_t data_tag) {
    ZlibStream *s = get_stream(handle_f, 1);
    if (!s || s->finished) return make_err("Compressor object already flushed or closed");
    unsigned char *in_buf = NULL;
    size_t in_len = 0;
    const char *err = NULL;
    if (!extract_bytes(data, data_tag, &in_buf, &in_len, &err)) {
        return make_err(err);
    }
    double res = deflate_step(s, in_buf, in_len, Z_NO_FLUSH);
    free(in_buf);
    return res;
}

double pyib_zlib_compressobj_flush(double handle_f, double mode_f) {
    ZlibStream *s = get_stream(handle_f, 1);
    if (!s || s->finished) return make_err("Compressor object already flushed or closed");
    int mode = (int)mode_f;
    if (mode == Z_NO_FLUSH) return make_ok(bytes_from_raw((const unsigned char *)"", 0), PYIB_TAG_BYTES);
    return deflate_step(s, NULL, 0, mode);
}

double pyib_zlib_decompressobj_new(double wbits_f, double zdict, int32_t zdict_tag) {
    int id = alloc_stream(0);
    ZlibStream *s = &z_streams[id - 1];
    int rc = inflateInit2(&s->strm, (int)wbits_f);
    if (rc != Z_OK) {
        const char *m = zerr_msg(&s->strm, rc, "Invalid initialization option");
        s->in_use = 0;
        return make_err(m);
    }
    if (zdict_tag != PYIB_TAG_NONE) {
        unsigned char *dbuf = NULL;
        size_t dlen = 0;
        const char *err = NULL;
        if (!extract_bytes(zdict, zdict_tag, &dbuf, &dlen, &err)) {
            inflateEnd(&s->strm);
            s->in_use = 0;
            return make_err(err);
        }
        rc = inflateSetDictionary(&s->strm, dbuf, (uInt)dlen);
        free(dbuf);
        if (rc != Z_OK) {
            inflateEnd(&s->strm);
            s->in_use = 0;
            return make_err("Invalid dictionary");
        }
    }
    return make_ok((double)id, PYIB_TAG_INT);
}

double pyib_zlib_decompressobj_decompress(double handle_f, double data, int32_t data_tag,
                                          double max_len_f) {
    ZlibStream *s = get_stream(handle_f, 0);
    if (!s) return make_err("Decompressor object closed");
    unsigned char *in_buf = NULL;
    size_t in_len = 0;
    const char *err = NULL;
    if (!extract_bytes(data, data_tag, &in_buf, &in_len, &err)) {
        return make_err(err);
    }
    if (s->finished) {
        double pack = pyib_list_new_reserved(4);
        pyib_list_append(pack, bytes_from_raw((const unsigned char *)"", 0), PYIB_TAG_BYTES);
        pyib_list_append(pack, bytes_from_raw(in_buf, in_len), PYIB_TAG_BYTES);
        pyib_list_append(pack, bytes_from_raw((const unsigned char *)"", 0), PYIB_TAG_BYTES);
        pyib_list_append(pack, 1.0, PYIB_TAG_BOOL);
        free(in_buf);
        return make_ok(pack, PYIB_TAG_LIST);
    }
    int64_t max_len = (int64_t)max_len_f;
    size_t limit = max_len > 0 ? (size_t)max_len : 0;
    size_t cap = (limit > 0 && limit < 16384) ? limit : (in_len < 1024 ? 4096 : in_len * 4);
    if (cap < 1) cap = 1;
    unsigned char *out_buf = (unsigned char *)malloc(cap);
    if (!out_buf) {
        free(in_buf);
        return make_err("Out of memory");
    }
    s->strm.next_in = (Bytef *)in_buf;
    s->strm.avail_in = (uInt)in_len;
    size_t total = 0;
    int eof = 0;
    for (;;) {
        if (limit > 0 && total >= limit) break;
        if (total == cap) {
            size_t new_cap = cap * 2;
            if (limit > 0 && new_cap > limit) new_cap = limit;
            unsigned char *grown = (unsigned char *)realloc(out_buf, new_cap);
            if (!grown) {
                free(out_buf);
                free(in_buf);
                return make_err("Out of memory");
            }
            out_buf = grown;
            cap = new_cap;
        }
        s->strm.next_out = out_buf + total;
        s->strm.avail_out = (uInt)(cap - total);
        int rc = inflate(&s->strm, Z_NO_FLUSH);
        total = cap - (size_t)s->strm.avail_out;
        if (rc == Z_STREAM_END) {
            eof = 1;
            s->finished = 1;
            break;
        }
        if (rc == Z_OK) {
            if (limit > 0 && total >= limit) break;
            if (s->strm.avail_in == 0 && s->strm.avail_out > 0) break;
            continue;
        }
        if (rc == Z_BUF_ERROR && s->strm.avail_out == 0) continue;
        if (rc == Z_BUF_ERROR) break;
        const char *m = zerr_msg(&s->strm, rc, "Error while decompressing data");
        free(out_buf);
        free(in_buf);
        return make_err(m);
    }
    size_t rem = (size_t)s->strm.avail_in;
    const unsigned char *rem_ptr = in_buf + (in_len - rem);
    double out_b = bytes_from_raw(out_buf, total);
    double unused_b = eof ? bytes_from_raw(rem_ptr, rem) : bytes_from_raw((const unsigned char *)"", 0);
    double unconsumed_b = (!eof && limit > 0) ? bytes_from_raw(rem_ptr, rem) : bytes_from_raw((const unsigned char *)"", 0);
    free(out_buf);
    free(in_buf);
    double pack = pyib_list_new_reserved(4);
    pyib_list_append(pack, out_b, PYIB_TAG_BYTES);
    pyib_list_append(pack, unused_b, PYIB_TAG_BYTES);
    pyib_list_append(pack, unconsumed_b, PYIB_TAG_BYTES);
    pyib_list_append(pack, eof ? 1.0 : 0.0, PYIB_TAG_BOOL);
    return make_ok(pack, PYIB_TAG_LIST);
}

double pyib_zlib_decompressobj_flush(double handle_f) {
    ZlibStream *s = get_stream(handle_f, 0);
    if (!s) return make_err("Decompressor object closed");
    return make_ok(bytes_from_raw((const unsigned char *)"", 0), PYIB_TAG_BYTES);
}

void pyib_zlib_obj_free(double handle_f) {
    int id = (int)handle_f;
    if (id < 1 || id > z_streams_cap) return;
    ZlibStream *s = &z_streams[id - 1];
    if (!s->in_use) return;
    if (s->is_compress) deflateEnd(&s->strm);
    else inflateEnd(&s->strm);
    s->in_use = 0;
}
