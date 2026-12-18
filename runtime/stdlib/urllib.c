/* urllib.parse -- percent-encoding and query strings.
 *
 * In C rather than in emitted LLVM for the reason `pyib_str_split` and
 * `runtime/csv.c` are: these are byte scans that build values in the string and
 * list tables, and writing a percent-escape state machine as builder calls
 * would be a great deal of code testable only by running a compiled program.
 *
 * What is implemented, and what it matches:
 *
 *   * `quote` / `quote_plus` -- RFC 3986 rules as CPython 3.7+ reads them:
 *     unreserved is ALPHA / DIGIT / `-` / `.` / `_` / `~`, everything else is
 *     `%XX` with uppercase hex unless it is in the caller's safe set. Bytes at
 *     or above 0x80 in the input are escaped byte by byte, which is what
 *     CPython's UTF-8 encode before quoting produces for well-formed input.
 *   * `unquote` / `unquote_plus` -- `%XX` decoded, `+` to space on request. A
 *     run of escapes is validated as UTF-8 and each invalid *byte* becomes
 *     U+FFFD (EF BF BD), matching CPython's `errors="replace"`; literal bytes
 *     pass through untouched, also as CPython.
 *   * `parse_qsl` / `parse_qs` -- fields split on `&`, each partitioned at its
 *     first `=`; a field whose raw value is empty is dropped unless
 *     `keep_blank_values`. The dict's values are lists of strings appended in
 *     field order.
 *   * `urlencode` -- both halves of each pair rendered with `str()` then
 *     quote_plus with an empty safe set, joined with `&`. `doseq` is absent:
 *     the registry refuses the keyword rather than flattening differently from
 *     CPython.
 *
 * What is deliberately absent: `urlsplit`, `urlparse`, `urlunsplit`,
 * `urljoin`, `urldefrag`. CPython returns a `SplitResult`, which answers both
 * to indexing and to `.scheme`; modelling that needs a tag of its own, and
 * returning a bare tuple would be a divergence wearing the wrong type. They
 * land when the tag does.
 */

#include "pyib_rt.h"

#include <stdio.h>
#include <stdlib.h>
#include <string.h>

/* RFC 3986 unreserved: ALPHA / DIGIT / "-" / "." / "_" / "~". */
static bool url_unreserved(unsigned char byte) {
    return (byte >= 'A' && byte <= 'Z') || (byte >= 'a' && byte <= 'z') ||
           (byte >= '0' && byte <= '9') || byte == '-' || byte == '.' ||
           byte == '_' || byte == '~';
}

static int url_hex_value(unsigned char byte) {
    if (byte >= '0' && byte <= '9') {
        return byte - '0';
    }
    if (byte >= 'a' && byte <= 'f') {
        return byte - 'a' + 10;
    }
    if (byte >= 'A' && byte <= 'F') {
        return byte - 'A' + 10;
    }
    return -1;
}

static void *url_alloc(size_t bytes) {
    void *block = malloc(bytes);
    if (block == NULL) {
        fprintf(stderr, "pyib: out of memory in urllib.parse\n");
        exit(1);
    }
    return block;
}

/* ------------------------------------------------------------------ */
/* quote / unquote                                                     */
/* ------------------------------------------------------------------ */

/* The one quoter. `plus_space`: spaces become `+`.
 *
 * A `safe_id` of zero means "no safe argument given"; each public wrapper
 * below substitutes its own default (`"/"` for `quote`, nothing for
 * `quote_plus`) rather than the emitter interning one more constant. */
static double url_quote(double text_id, double safe_id, bool plus_space) {
    int32_t length = pyib_str_length(text_id);
    const char *bytes = pyib_str_buffer(text_id);
    const char *safe = "";
    int32_t safe_len = 0;
    if (safe_id != 0) {
        safe = pyib_str_buffer(safe_id);
        safe_len = pyib_str_length(safe_id);
    }

    /* Worst case every byte grows to three characters. */
    char *out = (char *)url_alloc((size_t)length * 3 + 1);
    int32_t used = 0;
    static const char hex[] = "0123456789ABCDEF";
    for (int32_t i = 0; i < length; i++) {
        unsigned char byte = (unsigned char)bytes[i];
        if (plus_space && byte == ' ') {
            out[used++] = '+';
            continue;
        }
        bool allowed = url_unreserved(byte);
        for (int32_t s = 0; s < safe_len && !allowed; s++) {
            allowed = (unsigned char)safe[s] == byte;
        }
        if (allowed) {
            out[used++] = (char)byte;
        } else {
            out[used++] = '%';
            out[used++] = hex[byte >> 4];
            out[used++] = hex[byte & 0xF];
        }
    }
    double result = pyib_str_new(out, used);
    free(out);
    return result;
}

double pyib_url_quote(double text_id, double safe_id) {
    double safe = safe_id != 0 ? safe_id : pyib_str_new("/", 1);
    return url_quote(text_id, safe, false);
}

double pyib_url_quote_plus(double text_id, double safe_id) {
    /* The default safe set for quote_plus is empty; zero already means that. */
    return url_quote(text_id, safe_id, true);
}

/* Width of the UTF-8 sequence starting at `start`, or 0 when it is not
 * well-formed. Continuation bytes must be 0x80..0xBF; overlong encodings are
 * rejected by the minimum code point. Deliberately stricter than nothing and
 * looser than Python's strict decoder about code points past U+10FFFF: those
 * cannot arrive in `%XX` runs that real URLs carry. */
static int32_t url_utf8_width(const unsigned char *bytes, int32_t limit, int32_t start) {
    unsigned char lead = bytes[start];
    int32_t width;
    uint32_t minimum;
    if (lead < 0x80) {
        return 1;
    } else if ((lead & 0xE0) == 0xC0) {
        width = 2;
        minimum = 0x80;
    } else if ((lead & 0xF0) == 0xE0) {
        width = 3;
        minimum = 0x800;
    } else if ((lead & 0xF8) == 0xF0) {
        width = 4;
        minimum = 0x10000;
    } else {
        return 0;
    }
    if (start + width > limit) {
        return 0;
    }
    uint32_t code = lead & (uint32_t)(0xFF >> (width + 1));
    for (int32_t i = 1; i < width; i++) {
        unsigned char continuation = bytes[start + i];
        if ((continuation & 0xC0) != 0x80) {
            return 0;
        }
        code = (code << 6) | (uint32_t)(continuation & 0x3F);
    }
    return code >= minimum ? width : 0;
}

/* The one decoder. Two passes.
 *
 * The first builds raw bytes: `%XX` where both following characters are hex
 * digits, `+` as space on request, literals otherwise -- a stray `%` stays a
 * literal, as CPython's splitter leaves it. Every output byte records whether
 * it came from an escape.
 *
 * The second decodes each contiguous *run* of escaped bytes as UTF-8: a literal
 * between two escapes ends the run, which is what splitting on `%` does. An
 * invalid byte inside a run becomes EF BF BD (CPython's `errors="replace"`);
 * literal bytes are never touched, so a raw non-ASCII byte in the source
 * survives even though it could never come from a well-formed escape run. */
static double url_unquote(double text_id, bool plus_space) {
    int32_t length = pyib_str_length(text_id);
    const char *bytes = pyib_str_buffer(text_id);

    unsigned char *raw = (unsigned char *)url_alloc((size_t)length + 1);
    unsigned char *escaped = (unsigned char *)calloc((size_t)length + 1, 1);
    int32_t used = 0;
    int32_t i = 0;
    while (i < length) {
        unsigned char byte = (unsigned char)bytes[i];
        int32_t high = i + 1 < length ? url_hex_value((unsigned char)bytes[i + 1]) : -1;
        int32_t low = i + 2 < length ? url_hex_value((unsigned char)bytes[i + 2]) : -1;
        if (byte == '%' && high >= 0 && low >= 0) {
            raw[used] = (unsigned char)((high << 4) | low);
            escaped[used++] = 1;
            i += 3;
        } else {
            if (plus_space && byte == '+') {
                byte = ' ';
            }
            raw[used] = byte;
            escaped[used++] = 0;
            i++;
        }
    }

    /* Repaired output: each bad escaped byte becomes three bytes, so the worst
     * case (every other escaped byte bad) still fits in `used * 3`. */
    unsigned char *out = (unsigned char *)url_alloc((size_t)used * 3 + 1);
    int32_t written = 0;
    i = 0;
    while (i < used) {
        if (!escaped[i]) {
            out[written++] = raw[i++];
            continue;
        }
        int32_t run_end = i;
        while (run_end < used && escaped[run_end]) {
            run_end++;
        }
        for (int32_t at = i; at < run_end;) {
            int32_t width = url_utf8_width(raw, run_end, at);
            if (width > 0) {
                memcpy(out + written, raw + at, (size_t)width);
                written += width;
                at += width;
            } else {
                out[written++] = (unsigned char)0xEF;
                out[written++] = (unsigned char)0xBF;
                out[written++] = (unsigned char)0xBD;
                at++;
            }
        }
        i = run_end;
    }

    double result = pyib_str_new((const char *)out, written);
    free(raw);
    free(escaped);
    free(out);
    return result;
}

double pyib_url_unquote(double text_id) {
    return url_unquote(text_id, false);
}

double pyib_url_unquote_plus(double text_id) {
    return url_unquote(text_id, true);
}

/* Unquote one slice of a query string, as `unquote_plus`. */
static double url_unquote_range(const char *bytes, int32_t start, int32_t length) {
    /* An empty name has no bytes; `pyib_str_new` takes the pointer anyway and
     * a zero-length copy from it would be fine, but `memchr` may have handed us
     * a pointer one past the field -- pass the base instead when empty. */
    double text = pyib_str_new(length > 0 ? bytes + start : "", length);
    return url_unquote(text, true);
}

/* ------------------------------------------------------------------ */
/* parse_qsl / parse_qs                                                */
/* ------------------------------------------------------------------ */

/* A list of `(name, value)` pairs, each pair two-element wearing the tuple
 * tag -- lists and tuples share storage here.
 *
 * CPython's loop, reduced to the flags pyib exposes: empty fields are skipped,
 * a field partitions at its first `=`, and a pair survives when its *raw*
 * value is non-empty or `keep_blank_values` is set -- tested before either half
 * is unquoted, which is why `a=%41` survives but `b=` does not by default. A
 * field with no `=` keeps its whole text as the name and drops by default,
 * because its value is empty. */
double pyib_url_parse_qsl(double qs_id, double keep_blank_values) {
    int32_t length = pyib_str_length(qs_id);
    const char *bytes = pyib_str_buffer(qs_id);

    double pairs = pyib_list_new();
    int32_t start = 0;
    for (int32_t i = 0;; i++) {
        if (i < length && bytes[i] != '&') {
            continue;
        }
        int32_t field_len = i - start;
        if (field_len > 0) {
            const char *field = bytes + start;
            const char *eq = (const char *)memchr(field, '=', (size_t)field_len);
            int32_t name_len = eq ? (int32_t)(eq - field) : field_len;
            int32_t value_len = eq ? field_len - name_len - 1 : 0;
            if (value_len > 0 || keep_blank_values != 0.0) {
                double name = url_unquote_range(field, 0, name_len);
                double value = url_unquote_range(field, name_len + 1, value_len);
                double pair = pyib_list_new();
                pyib_list_append(pair, name, PYIB_TAG_STRING);
                pyib_list_append(pair, value, PYIB_TAG_STRING);
                pyib_list_append(pairs, pair, PYIB_TAG_TUPLE);
            }
        }
        if (i == length) {
            break;
        }
        start = i + 1;
    }
    return pairs;
}

/* A dict of names to the list of their values, in field order. */
double pyib_url_parse_qs(double qs_id, double keep_blank_values) {
    double pairs = pyib_url_parse_qsl(qs_id, keep_blank_values);
    int32_t rows = pyib_list_index(pairs);
    int32_t count = pyib_list_lengths[rows];

    double mapping = pyib_dict_new();
    for (int32_t i = 0; i < count; i++) {
        int32_t row = pyib_list_index(pyib_list_value_ptrs[rows][i]);
        double key = pyib_list_value_ptrs[row][0];
        double value = pyib_list_value_ptrs[row][1];
        int32_t at = pyib_dict_find(mapping, key, PYIB_TAG_STRING);
        if (at >= 0) {
            pyib_list_append(pyib_dict_values[pyib_dict_index(mapping)][at], value,
                             PYIB_TAG_STRING);
        } else {
            double list = pyib_list_new();
            pyib_list_append(list, value, PYIB_TAG_STRING);
            pyib_dict_store(mapping, key, PYIB_TAG_STRING, list, PYIB_TAG_LIST);
        }
    }
    return mapping;
}

/* ------------------------------------------------------------------ */
/* urlencode                                                           */
/* ------------------------------------------------------------------ */

/* One half of a pair, quoted: strings go straight through, anything else is
 * rendered the way `str()` renders it first. */
static double url_encode_component(double value, int32_t tag) {
    double text = tag == PYIB_TAG_STRING ? value : pyib_str_of(value, tag);
    /* quote_plus's safe set is empty: even `/` escapes here. */
    return url_quote(text, 0, true);
}

double pyib_url_encode_pairs(double items_id) {
    int32_t items = pyib_list_index(items_id);
    int32_t count = pyib_list_lengths[items];

    /* Render every half first: quoting can triple a string, and a non-string
     * half renders to a length known only after `str()` runs. Quoted halves go
     * into a flat array of (id, key_len, value_len) so the second pass is one
     * memcpy chain. */
    double *keys = (double *)url_alloc(sizeof(double) * (size_t)count);
    double *values = (double *)url_alloc(sizeof(double) * (size_t)count);
    int32_t total = 0;
    for (int32_t i = 0; i < count; i++) {
        int32_t row = pyib_list_index(pyib_list_value_ptrs[items][i]);
        int32_t width = pyib_list_lengths[row];
        /* CPython raises "not enough values to unpack" here; refusing loudly
         * beats inventing a value for the missing half. */
        if (width != 2) {
            fprintf(stderr, "pyib: urlencode() needs pairs of exactly two values\n");
            exit(1);
        }
        keys[i] = url_encode_component(pyib_list_value_ptrs[row][0],
                                       pyib_list_tag_ptrs[row][0]);
        values[i] = url_encode_component(pyib_list_value_ptrs[row][1],
                                         pyib_list_tag_ptrs[row][1]);
        total += pyib_str_length(keys[i]) + pyib_str_length(values[i]) + 2;
    }

    char *out = (char *)url_alloc((size_t)(total > 0 ? total : 1));
    int32_t used = 0;
    for (int32_t i = 0; i < count; i++) {
        if (used > 0) {
            out[used++] = '&';
        }
        memcpy(out + used, pyib_str_buffer(keys[i]), (size_t)pyib_str_length(keys[i]));
        used += pyib_str_length(keys[i]);
        out[used++] = '=';
        memcpy(out + used, pyib_str_buffer(values[i]), (size_t)pyib_str_length(values[i]));
        used += pyib_str_length(values[i]);
    }

    double result = pyib_str_new(out, used);
    free(keys);
    free(values);
    free(out);
    return result;
}
