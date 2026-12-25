/* Native `_struct` runtime primitives (format parsing, packing, unpacking).
 *
 * Uses `memcpy` for all unaligned loads/stores so UBSan stays clean, and
 * supports CPython's byte-order prefixes (`@`, `=`, `<`, `>`, `!`), repeat
 * counts, native alignment for `@`, and format codes:
 * `x`, `c`, `b`, `B`, `?`, `h`, `H`, `i`, `I`, `l`, `L`, `q`, `Q`, `n`, `N`,
 * `e`, `f`, `d`, `s`, `p`.
 *
 * Each exported helper returns a 2-tuple `(result, err)` where `err` is `None`
 * on success or a `str` message on failure (converted to `struct.error` by the
 * `struct` module in `src/frontend/virtual_stdlib.rs`). */

#include "pyib_rt.h"

#include <ctype.h>
#include <math.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/types.h>

typedef enum {
    ORDER_NATIVE_ALIGN = 0, /* @ */
    ORDER_NATIVE_STD   = 1, /* = */
    ORDER_LITTLE_STD   = 2, /* < */
    ORDER_BIG_STD      = 3, /* > or ! */
} ByteOrder;

static int host_is_little_endian(void) {
    uint16_t v = 1;
    unsigned char b[2];
    memcpy(b, &v, 2);
    return b[0] == 1;
}

static int order_is_little(ByteOrder order) {
    if (order == ORDER_LITTLE_STD) return 1;
    if (order == ORDER_BIG_STD) return 0;
    return host_is_little_endian();
}

static void swap_bytes(unsigned char *buf, size_t n) {
    for (size_t i = 0; i < n / 2; i++) {
        unsigned char tmp = buf[i];
        buf[i] = buf[n - 1 - i];
        buf[n - 1 - i] = tmp;
    }
}

static double make_result_tuple(double val, int32_t val_tag) {
    double tup = pyib_list_new_reserved(2);
    pyib_list_append(tup, val, val_tag);
    pyib_list_append(tup, 0.0, PYIB_TAG_NONE);
    return tup;
}

static double make_error_tuple(const char *msg) {
    double tup = pyib_list_new_reserved(2);
    pyib_list_append(tup, 0.0, PYIB_TAG_NONE);
    pyib_list_append(tup, pyib_str_new(msg, (int32_t)strlen(msg)), PYIB_TAG_STRING);
    return tup;
}

static double half_to_double(uint16_t h) {
    uint32_t sign = (uint32_t)(h >> 15) & 1u;
    uint32_t exp = (uint32_t)(h >> 10) & 0x1Fu;
    uint32_t mant = (uint32_t)(h & 0x03FFu);
    double val;
    if (exp == 0) {
        if (mant == 0) {
            val = 0.0;
        } else {
            val = ldexp((double)mant, -24);
        }
    } else if (exp == 31) {
        val = (mant == 0) ? INFINITY : NAN;
    } else {
        val = ldexp((double)(mant + 1024u), (int)exp - 25);
    }
    return sign ? -val : val;
}

static uint16_t double_to_half(double d) {
    uint64_t bits;
    memcpy(&bits, &d, 8);
    uint16_t sign = (uint16_t)((bits >> 48) & 0x8000u);
    if (isnan(d)) {
        return (uint16_t)(sign | 0x7E00u);
    }
    double a = fabs(d);
    if (isinf(a)) {
        return (uint16_t)(sign | 0x7C00u);
    }
    if (a == 0.0) {
        return sign;
    }
    int exp = 0;
    double frac = frexp(a, &exp); /* a = frac * 2^exp, frac in [0.5, 1) */
    int he = exp + 14;
    if (he >= 31) {
        return (uint16_t)(sign | 0x7C00u);
    }
    if (he <= 0) {
        /* Subnormal */
        int shift = 1 - he;
        if (shift > 11) {
            return sign;
        }
        double scaled = ldexp(frac, 11 - shift);
        uint32_t mant = (uint32_t)(scaled + 0.5);
        if (mant >= 1024u) {
            return (uint16_t)(sign | (1u << 10));
        }
        return (uint16_t)(sign | mant);
    }
    uint32_t mant = (uint32_t)((frac - 0.5) * 2048.0 + 0.5);
    if (mant >= 1024u) {
        mant = 0;
        he += 1;
        if (he >= 31) {
            return (uint16_t)(sign | 0x7C00u);
        }
    }
    return (uint16_t)(sign | ((uint32_t)he << 10) | mant);
}

static const char *parse_header(const char *fmt, int32_t len, ByteOrder *out_order, int32_t *out_pos) {
    int32_t pos = 0;
    ByteOrder order = ORDER_NATIVE_ALIGN;
    while (pos < len && isspace((unsigned char)fmt[pos])) {
        pos++;
    }
    if (pos < len) {
        switch (fmt[pos]) {
            case '@': order = ORDER_NATIVE_ALIGN; pos++; break;
            case '=': order = ORDER_NATIVE_STD; pos++; break;
            case '<': order = ORDER_LITTLE_STD; pos++; break;
            case '>':
            case '!': order = ORDER_BIG_STD; pos++; break;
            default: break;
        }
    }
    *out_order = order;
    *out_pos = pos;
    return NULL;
}

static int format_item_layout(char code, ByteOrder order, size_t *out_size, size_t *out_align) {
    int native = (order == ORDER_NATIVE_ALIGN);
    switch (code) {
        case 'x': *out_size = 1; *out_align = 1; return 1;
        case 'c': *out_size = 1; *out_align = 1; return 1;
        case 's': *out_size = 1; *out_align = 1; return 1;
        case 'p': *out_size = 1; *out_align = 1; return 1;
        case 'b':
        case 'B':
        case '?': *out_size = 1; *out_align = 1; return 1;
        case 'h':
        case 'H': *out_size = native ? sizeof(short) : 2; *out_align = native ? _Alignof(short) : 1; return 1;
        case 'i':
        case 'I': *out_size = native ? sizeof(int) : 4; *out_align = native ? _Alignof(int) : 1; return 1;
        case 'l':
        case 'L': *out_size = native ? sizeof(long) : 4; *out_align = native ? _Alignof(long) : 1; return 1;
        case 'q':
        case 'Q': *out_size = native ? sizeof(long long) : 8; *out_align = native ? _Alignof(long long) : 1; return 1;
        case 'n':
        case 'N':
            if (!native) return -1;
            *out_size = sizeof(size_t);
            *out_align = _Alignof(size_t);
            return 1;
        case 'e': *out_size = 2; *out_align = native ? _Alignof(uint16_t) : 1; return 1;
        case 'f': *out_size = native ? sizeof(float) : 4; *out_align = native ? _Alignof(float) : 1; return 1;
        case 'd': *out_size = native ? sizeof(double) : 8; *out_align = native ? _Alignof(double) : 1; return 1;
        default: return 0;
    }
}

static size_t align_up(size_t offset, size_t align) {
    if (align <= 1) return offset;
    size_t rem = offset % align;
    return rem ? (offset + (align - rem)) : offset;
}

static const char *calc_size_impl(const char *fmt, int32_t fmt_len, size_t *out_size) {
    ByteOrder order;
    int32_t pos = 0;
    parse_header(fmt, fmt_len, &order, &pos);
    size_t total = 0;
    while (pos < fmt_len) {
        if (isspace((unsigned char)fmt[pos])) {
            pos++;
            continue;
        }
        size_t count = 0;
        int has_count = 0;
        while (pos < fmt_len && isdigit((unsigned char)fmt[pos])) {
            has_count = 1;
            count = count * 10 + (size_t)(fmt[pos] - '0');
            pos++;
        }
        if (pos >= fmt_len) {
            return "repeat count given without format specifier";
        }
        char code = fmt[pos++];
        if (!has_count) count = 1;
        size_t item_size = 0, item_align = 1;
        int ok = format_item_layout(code, order, &item_size, &item_align);
        if (ok == -1) return "bad char in struct format";
        if (ok == 0) return "bad char in struct format";
        if (code == 's' || code == 'p') {
            total += count;
        } else {
            total = align_up(total, item_align);
            total += count * item_size;
        }
    }
    *out_size = total;
    return NULL;
}

static unsigned char *copy_buf_bytes(double buf_id, int32_t buf_tag, int32_t *out_len, const char **out_err) {
    double src = buf_id;
    if (buf_tag == PYIB_TAG_MEMORYVIEW) {
        int32_t status = 0;
        double msg = 0.0;
        src = pyib_mv_copy_list(buf_id, &status, &msg);
        if (status != 0) {
            *out_err = "buffer could not be read";
            return NULL;
        }
    } else if (buf_tag != PYIB_TAG_BYTES && buf_tag != PYIB_TAG_BYTEARRAY) {
        *out_err = "a bytes-like object is required";
        return NULL;
    }
    int32_t idx = pyib_list_index(src);
    int32_t len = pyib_list_lengths[idx];
    *out_len = len;
    if (len == 0) return NULL;
    unsigned char *raw = (unsigned char *)malloc((size_t)len);
    if (!raw) {
        fprintf(stderr, "pyib: out of memory in _struct\n");
        exit(1);
    }
    for (int32_t i = 0; i < len; i++) {
        raw[i] = (unsigned char)((int64_t)pyib_list_value_ptrs[idx][i] & 0xFF);
    }
    return raw;
}

static int value_is_numeric(int32_t tag) {
    return tag == PYIB_TAG_INT || tag == PYIB_TAG_FLOAT || tag == PYIB_TAG_BOOL;
}

static const char *pack_into_raw(const char *fmt, int32_t fmt_len, double args_id,
                                 unsigned char *dst, size_t dst_len) {
    ByteOrder order;
    int32_t pos = 0;
    parse_header(fmt, fmt_len, &order, &pos);
    int little = order_is_little(order);
    int need_swap = (little != host_is_little_endian());
    int32_t aidx = pyib_list_index(args_id);
    int32_t argc = pyib_list_lengths[aidx];
    int32_t argi = 0;
    size_t offset = 0;
    memset(dst, 0, dst_len);

    while (pos < fmt_len) {
        if (isspace((unsigned char)fmt[pos])) {
            pos++;
            continue;
        }
        size_t count = 0;
        int has_count = 0;
        while (pos < fmt_len && isdigit((unsigned char)fmt[pos])) {
            has_count = 1;
            count = count * 10 + (size_t)(fmt[pos] - '0');
            pos++;
        }
        if (pos >= fmt_len) return "repeat count given without format specifier";
        char code = fmt[pos++];
        if (!has_count) count = 1;
        size_t item_size = 0, item_align = 1;
        if (format_item_layout(code, order, &item_size, &item_align) != 1) {
            return "bad char in struct format";
        }
        if (code == 'x') {
            offset += count;
            continue;
        }
        if (code == 's' || code == 'p') {
            if (argi >= argc) return "pack expected more items for packing";
            int32_t vtag = pyib_list_tag_ptrs[aidx][argi];
            double vval = pyib_list_value_ptrs[aidx][argi++];
            int32_t slen = 0;
            const char *err = NULL;
            unsigned char *sbuf = copy_buf_bytes(vval, vtag, &slen, &err);
            if (err) {
                free(sbuf);
                return err;
            }
            if (code == 's') {
                size_t copy_n = ((size_t)slen < count) ? (size_t)slen : count;
                if (copy_n > 0) memcpy(dst + offset, sbuf, copy_n);
            } else if (count > 0) {
                size_t max_payload = count - 1;
                if (max_payload > 255) max_payload = 255;
                size_t copy_n = ((size_t)slen < max_payload) ? (size_t)slen : max_payload;
                dst[offset] = (unsigned char)copy_n;
                if (copy_n > 0) memcpy(dst + offset + 1, sbuf, copy_n);
            }
            free(sbuf);
            offset += count;
            continue;
        }
        offset = align_up(offset, item_align);
        for (size_t rep = 0; rep < count; rep++) {
            if (argi >= argc) return "pack expected more items for packing";
            int32_t vtag = pyib_list_tag_ptrs[aidx][argi];
            double vval = pyib_list_value_ptrs[aidx][argi++];
            unsigned char tmp[16];
            memset(tmp, 0, sizeof(tmp));
            if (code == 'c') {
                int32_t clen = 0;
                const char *err = NULL;
                unsigned char *cbuf = copy_buf_bytes(vval, vtag, &clen, &err);
                if (err || clen != 1) {
                    free(cbuf);
                    return "char format requires a bytes object of length 1";
                }
                dst[offset++] = cbuf[0];
                free(cbuf);
                continue;
            }
            if (code == '?') {
                dst[offset++] = (vval != 0.0) ? 1 : 0;
                continue;
            }
            if (!value_is_numeric(vtag)) {
                return "required argument is not a number";
            }
            if (code == 'e') {
                uint16_t h = double_to_half(vval);
                memcpy(tmp, &h, 2);
                if (need_swap) swap_bytes(tmp, 2);
            } else if (code == 'f') {
                float f = (float)vval;
                memcpy(tmp, &f, 4);
                if (need_swap) swap_bytes(tmp, 4);
            } else if (code == 'd') {
                double d = vval;
                memcpy(tmp, &d, 8);
                if (need_swap) swap_bytes(tmp, 8);
            } else if (code == 'b' || code == 'h' || code == 'i' || code == 'l' || code == 'q' || code == 'n') {
                int64_t iv = (int64_t)vval;
                if (code == 'b') {
                    if (iv < -128 || iv > 127) return "byte format requires -128 <= number <= 127";
                    int8_t x = (int8_t)iv;
                    memcpy(tmp, &x, 1);
                } else if (code == 'h') {
                    if (iv < -32768 || iv > 32767) return "'h' format requires -32768 <= number <= 32767";
                    short x = (short)iv;
                    memcpy(tmp, &x, item_size);
                } else if (code == 'i') {
                    if (item_size == 4 && (iv < INT32_MIN || iv > INT32_MAX))
                        return "'i' format requires -2147483648 <= number <= 2147483647";
                    int x = (int)iv;
                    memcpy(tmp, &x, item_size);
                } else if (code == 'l') {
                    long x = (long)iv;
                    if (item_size == 4) {
                        int32_t x32 = (int32_t)iv;
                        memcpy(tmp, &x32, 4);
                    } else {
                        memcpy(tmp, &x, item_size);
                    }
                } else if (code == 'q') {
                    long long x = (long long)iv;
                    memcpy(tmp, &x, item_size);
                } else {
                    ssize_t x = (ssize_t)iv;
                    memcpy(tmp, &x, item_size);
                }
                if (need_swap && item_size > 1) swap_bytes(tmp, item_size);
            } else {
                uint64_t uv = (vval < 0.0) ? 0 : (uint64_t)vval;
                if (vval < 0.0) return "unsigned format requires non-negative integer";
                if (code == 'B') {
                    if (uv > 255) return "ubyte format requires 0 <= number <= 255";
                    uint8_t x = (uint8_t)uv;
                    memcpy(tmp, &x, 1);
                } else if (code == 'H') {
                    if (uv > 65535) return "'H' format requires 0 <= number <= 65535";
                    unsigned short x = (unsigned short)uv;
                    memcpy(tmp, &x, item_size);
                } else if (code == 'I') {
                    if (item_size == 4 && uv > UINT32_MAX)
                        return "'I' format requires 0 <= number <= 4294967295";
                    unsigned int x = (unsigned int)uv;
                    memcpy(tmp, &x, item_size);
                } else if (code == 'L') {
                    if (item_size == 4) {
                        uint32_t x32 = (uint32_t)uv;
                        memcpy(tmp, &x32, 4);
                    } else {
                        unsigned long x = (unsigned long)uv;
                        memcpy(tmp, &x, item_size);
                    }
                } else if (code == 'Q') {
                    unsigned long long x = (unsigned long long)uv;
                    memcpy(tmp, &x, item_size);
                } else {
                    size_t x = (size_t)uv;
                    memcpy(tmp, &x, item_size);
                }
                if (need_swap && item_size > 1) swap_bytes(tmp, item_size);
            }
            memcpy(dst + offset, tmp, item_size);
            offset += item_size;
        }
    }
    if (argi != argc) return "pack expected fewer items for packing";
    return NULL;
}

static const char *unpack_one_raw(const char *fmt, int32_t fmt_len,
                                  const unsigned char *src, size_t src_len,
                                  double *out_tuple) {
    ByteOrder order;
    int32_t pos = 0;
    parse_header(fmt, fmt_len, &order, &pos);
    int little = order_is_little(order);
    int need_swap = (little != host_is_little_endian());
    double tup = pyib_list_new();
    size_t offset = 0;

    while (pos < fmt_len) {
        if (isspace((unsigned char)fmt[pos])) {
            pos++;
            continue;
        }
        size_t count = 0;
        int has_count = 0;
        while (pos < fmt_len && isdigit((unsigned char)fmt[pos])) {
            has_count = 1;
            count = count * 10 + (size_t)(fmt[pos] - '0');
            pos++;
        }
        if (pos >= fmt_len) return "repeat count given without format specifier";
        char code = fmt[pos++];
        if (!has_count) count = 1;
        size_t item_size = 0, item_align = 1;
        if (format_item_layout(code, order, &item_size, &item_align) != 1) {
            return "bad char in struct format";
        }
        if (code == 'x') {
            offset += count;
            continue;
        }
        if (code == 's' || code == 'p') {
            if (offset + count > src_len) return "unpack requires a buffer of larger size";
            size_t start = offset;
            size_t blen = count;
            if (code == 'p') {
                if (count == 0) {
                    blen = 0;
                } else {
                    size_t n = src[offset];
                    if (n >= count) n = count - 1;
                    start = offset + 1;
                    blen = n;
                }
            }
            double b = pyib_list_new_reserved((int32_t)blen);
            for (size_t i = 0; i < blen; i++) {
                pyib_list_append(b, (double)src[start + i], PYIB_TAG_INT);
            }
            pyib_list_append(tup, b, PYIB_TAG_BYTES);
            offset += count;
            continue;
        }
        offset = align_up(offset, item_align);
        for (size_t rep = 0; rep < count; rep++) {
            if (offset + item_size > src_len) return "unpack requires a buffer of larger size";
            unsigned char tmp[16];
            memcpy(tmp, src + offset, item_size);
            if (need_swap && item_size > 1) swap_bytes(tmp, item_size);
            if (code == 'c') {
                double b = pyib_list_new_reserved(1);
                pyib_list_append(b, (double)tmp[0], PYIB_TAG_INT);
                pyib_list_append(tup, b, PYIB_TAG_BYTES);
            } else if (code == '?') {
                pyib_list_append(tup, tmp[0] ? 1.0 : 0.0, PYIB_TAG_BOOL);
            } else if (code == 'e') {
                uint16_t h;
                memcpy(&h, tmp, 2);
                pyib_list_append(tup, half_to_double(h), PYIB_TAG_FLOAT);
            } else if (code == 'f') {
                float f;
                memcpy(&f, tmp, 4);
                pyib_list_append(tup, (double)f, PYIB_TAG_FLOAT);
            } else if (code == 'd') {
                double d;
                memcpy(&d, tmp, 8);
                pyib_list_append(tup, d, PYIB_TAG_FLOAT);
            } else if (code == 'b') {
                int8_t x;
                memcpy(&x, tmp, 1);
                pyib_list_append(tup, (double)x, PYIB_TAG_INT);
            } else if (code == 'B') {
                uint8_t x;
                memcpy(&x, tmp, 1);
                pyib_list_append(tup, (double)x, PYIB_TAG_INT);
            } else if (code == 'h') {
                int16_t x;
                memcpy(&x, tmp, 2);
                pyib_list_append(tup, (double)x, PYIB_TAG_INT);
            } else if (code == 'H') {
                uint16_t x;
                memcpy(&x, tmp, 2);
                pyib_list_append(tup, (double)x, PYIB_TAG_INT);
            } else if (code == 'i') {
                int32_t x;
                memcpy(&x, tmp, 4);
                pyib_list_append(tup, (double)x, PYIB_TAG_INT);
            } else if (code == 'I') {
                uint32_t x;
                memcpy(&x, tmp, 4);
                pyib_list_append(tup, (double)x, PYIB_TAG_INT);
            } else if (code == 'l') {
                if (item_size == 4) {
                    int32_t x;
                    memcpy(&x, tmp, 4);
                    pyib_list_append(tup, (double)x, PYIB_TAG_INT);
                } else {
                    long x;
                    memcpy(&x, tmp, item_size);
                    pyib_list_append(tup, (double)x, PYIB_TAG_INT);
                }
            } else if (code == 'L') {
                if (item_size == 4) {
                    uint32_t x;
                    memcpy(&x, tmp, 4);
                    pyib_list_append(tup, (double)x, PYIB_TAG_INT);
                } else {
                    unsigned long x;
                    memcpy(&x, tmp, item_size);
                    pyib_list_append(tup, (double)x, PYIB_TAG_INT);
                }
            } else if (code == 'q') {
                int64_t x;
                memcpy(&x, tmp, 8);
                pyib_list_append(tup, (double)x, PYIB_TAG_INT);
            } else if (code == 'Q') {
                uint64_t x;
                memcpy(&x, tmp, 8);
                pyib_list_append(tup, (double)x, PYIB_TAG_INT);
            } else if (code == 'n') {
                ssize_t x;
                memcpy(&x, tmp, item_size);
                pyib_list_append(tup, (double)x, PYIB_TAG_INT);
            } else if (code == 'N') {
                size_t x;
                memcpy(&x, tmp, item_size);
                pyib_list_append(tup, (double)x, PYIB_TAG_INT);
            }
            offset += item_size;
        }
    }
    *out_tuple = tup;
    return NULL;
}

double pyib_struct_calcsize(double fmt_id) {
    size_t sz = 0;
    const char *err = calc_size_impl(pyib_str_buffer(fmt_id), pyib_str_length(fmt_id), &sz);
    if (err) return make_error_tuple(err);
    return make_result_tuple((double)sz, PYIB_TAG_INT);
}

double pyib_struct_pack(double fmt_id, double args_id) {
    const char *fmt = pyib_str_buffer(fmt_id);
    int32_t fmt_len = pyib_str_length(fmt_id);
    size_t sz = 0;
    const char *err = calc_size_impl(fmt, fmt_len, &sz);
    if (err) return make_error_tuple(err);
    unsigned char *buf = (unsigned char *)malloc(sz > 0 ? sz : 1);
    if (!buf) {
        fprintf(stderr, "pyib: out of memory in _struct.pack\n");
        exit(1);
    }
    err = pack_into_raw(fmt, fmt_len, args_id, buf, sz);
    if (err) {
        free(buf);
        return make_error_tuple(err);
    }
    double out = pyib_list_new_reserved((int32_t)sz);
    for (size_t i = 0; i < sz; i++) {
        pyib_list_append(out, (double)buf[i], PYIB_TAG_INT);
    }
    free(buf);
    return make_result_tuple(out, PYIB_TAG_BYTES);
}

double pyib_struct_pack_into(double fmt_id, double buf_id, int32_t buf_tag,
                             double offset_f, double args_id) {
    if (buf_tag != PYIB_TAG_BYTEARRAY) {
        return make_error_tuple("pack_into requires a writable bytearray buffer");
    }
    const char *fmt = pyib_str_buffer(fmt_id);
    int32_t fmt_len = pyib_str_length(fmt_id);
    size_t sz = 0;
    const char *err = calc_size_impl(fmt, fmt_len, &sz);
    if (err) return make_error_tuple(err);
    int32_t bidx = pyib_list_index(buf_id);
    int64_t blen = pyib_list_lengths[bidx];
    int64_t off = (int64_t)offset_f;
    if (off < 0) off += blen;
    if (off < 0 || (size_t)off + sz > (size_t)blen) {
        return make_error_tuple("pack_into requires a buffer of larger size");
    }
    unsigned char *tmp = (unsigned char *)malloc(sz > 0 ? sz : 1);
    if (!tmp) {
        fprintf(stderr, "pyib: out of memory in _struct.pack_into\n");
        exit(1);
    }
    err = pack_into_raw(fmt, fmt_len, args_id, tmp, sz);
    if (err) {
        free(tmp);
        return make_error_tuple(err);
    }
    for (size_t i = 0; i < sz; i++) {
        pyib_list_value_ptrs[bidx][(size_t)off + i] = (double)tmp[i];
        pyib_list_tag_ptrs[bidx][(size_t)off + i] = PYIB_TAG_INT;
    }
    free(tmp);
    return make_result_tuple(0.0, PYIB_TAG_NONE);
}

double pyib_struct_unpack_from(double fmt_id, double buf_id, int32_t buf_tag,
                               double offset_f, int32_t exact) {
    const char *fmt = pyib_str_buffer(fmt_id);
    int32_t fmt_len = pyib_str_length(fmt_id);
    size_t sz = 0;
    const char *err = calc_size_impl(fmt, fmt_len, &sz);
    if (err) return make_error_tuple(err);
    int32_t blen = 0;
    unsigned char *raw = copy_buf_bytes(buf_id, buf_tag, &blen, &err);
    if (err) {
        free(raw);
        return make_error_tuple(err);
    }
    int64_t off = (int64_t)offset_f;
    if (off < 0) off += (int64_t)blen;
    if (exact) {
        if (off != 0 || (size_t)blen != sz) {
            free(raw);
            return make_error_tuple("unpack requires a buffer of exact size");
        }
    } else if (off < 0 || (size_t)off + sz > (size_t)blen) {
        free(raw);
        return make_error_tuple("unpack_from requires a buffer of larger size");
    }
    double tup = 0.0;
    err = unpack_one_raw(fmt, fmt_len, raw + (size_t)off, sz, &tup);
    free(raw);
    if (err) return make_error_tuple(err);
    return make_result_tuple(tup, PYIB_TAG_TUPLE);
}

double pyib_struct_iter_unpack(double fmt_id, double buf_id, int32_t buf_tag) {
    const char *fmt = pyib_str_buffer(fmt_id);
    int32_t fmt_len = pyib_str_length(fmt_id);
    size_t sz = 0;
    const char *err = calc_size_impl(fmt, fmt_len, &sz);
    if (err) return make_error_tuple(err);
    if (sz == 0) return make_error_tuple("cannot iteratively unpack with a struct of length 0");
    int32_t blen = 0;
    unsigned char *raw = copy_buf_bytes(buf_id, buf_tag, &blen, &err);
    if (err) {
        free(raw);
        return make_error_tuple(err);
    }
    if ((size_t)blen % sz != 0) {
        free(raw);
        return make_error_tuple("iterative unpacking requires a buffer of a multiple of struct size");
    }
    double out = pyib_list_new();
    for (size_t off = 0; off < (size_t)blen; off += sz) {
        double tup = 0.0;
        err = unpack_one_raw(fmt, fmt_len, raw + off, sz, &tup);
        if (err) {
            free(raw);
            return make_error_tuple(err);
        }
        pyib_list_append(out, tup, PYIB_TAG_TUPLE);
    }
    free(raw);
    return make_result_tuple(out, PYIB_TAG_LIST);
}
