/* `json.loads` and `json.load` -- the decoding half of `json`.
 *
 * In C for the reason `csv.c` is: a character scan that builds values in the
 * list, dict and string tables. The result is ordinary pyib values -- a JSON
 * object is a dict, an array a list, a string a str, a number an int (a BigInt
 * past 2**53) or a float, and `true`/`false`/`null` are bool and None -- so
 * everything after the call is plain Python.
 *
 * What it follows is CPython 3.12's C scanner (`Modules/_json.c`) under the
 * default `JSONDecoder`: the same grammar, including `NaN`, `Infinity` and
 * `-Infinity`, the same rules for where a number stops ("01" is 0 and then
 * extra data; "1e" backtracks to 1), the same strict refusal of control
 * characters inside strings, and later duplicate keys replacing earlier ones.
 * An error is reported the way `JSONDecodeError`'s str() reads --
 * "Expecting ',' delimiter: line 3 column 5 (char 20)" -- with line, column
 * and offset counted in characters, not bytes. That is why the input is
 * decoded to code points first: every position CPython reports is an index
 * into the str.
 *
 * Known differences, each refused by name rather than approximated:
 *
 *   * a `\ud800`-style escape that is not half of a surrogate pair. CPython
 *     returns a str holding a lone surrogate; a pyib str is UTF-8 and cannot
 *     hold one, so the program stops naming the escape -- once the document
 *     has otherwise parsed, so a later syntax error still raises as usual.
 *   * nesting deeper than `JSON_MAX_DEPTH`, where CPython raises RecursionError
 *     (at about 1000 levels for its C scanner) -- pyib has no RecursionError.
 *   * Python 3.13 reports a trailing comma as "Illegal trailing comma before
 *     end of object/array" at the comma; 3.12, followed here, reports the
 *     closing bracket as "Expecting value" (array) or "Expecting property name
 *     enclosed in double quotes" (object). Likewise a document that ends part
 *     way through, or just after, a `\u` escape is "Unterminated string" from 3.13 and
 *     "Invalid \uXXXX escape" in 3.12.
 *
 * The exception itself is raised by the caller (`json_builtins.rs`) from the
 * message this file builds, as ValueError -- CPython's JSONDecodeError is a
 * ValueError subclass, and pyib has no `json.JSONDecodeError` to name.
 */

#include "pyib_rt.h"
#include "bigint.h"

#include <math.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

/* Deep enough for any real document; shallow enough that the recursion below
 * stays well inside an 8 MB stack. */
#define JSON_MAX_DEPTH 10000

/* CPython's default `sys.get_int_max_str_digits()`. */
#define JSON_INT_MAX_DIGITS 4300

typedef struct {
    const uint32_t *s;   /* the document, one code point per element */
    int64_t len;
    char *scratch;       /* reused UTF-8 buffer for strings and numbers */
    size_t scratch_cap;
    size_t scratch_len;
    /* The first error: its fixed text and the char index it names. When
     * `custom` is set the message is complete as it stands (the int digit
     * limit, which CPython raises without a position). */
    const char *error;
    int64_t error_at;
    char custom[192];
    int32_t depth;
    uint32_t lone_surrogate; /* the first one seen, or 0 */
} JsonParser;

static _Noreturn void json_oom(void) {
    fprintf(stderr, "pyib: out of memory decoding JSON\n");
    exit(1);
}

static void scratch_reserve(JsonParser *p, size_t more) {
    if (p->scratch_len + more <= p->scratch_cap) return;
    size_t capacity = p->scratch_cap ? p->scratch_cap : 64;
    while (capacity < p->scratch_len + more) capacity *= 2;
    char *grown = realloc(p->scratch, capacity);
    if (!grown) json_oom();
    p->scratch = grown;
    p->scratch_cap = capacity;
}

static void scratch_put_cp(JsonParser *p, uint32_t c) {
    scratch_reserve(p, 4);
    char *o = p->scratch + p->scratch_len;
    if (c < 0x80) {
        o[0] = (char)c;
        p->scratch_len += 1;
    } else if (c < 0x800) {
        o[0] = (char)(0xC0 | (c >> 6));
        o[1] = (char)(0x80 | (c & 0x3F));
        p->scratch_len += 2;
    } else if (c < 0x10000) {
        o[0] = (char)(0xE0 | (c >> 12));
        o[1] = (char)(0x80 | ((c >> 6) & 0x3F));
        o[2] = (char)(0x80 | (c & 0x3F));
        p->scratch_len += 3;
    } else {
        o[0] = (char)(0xF0 | (c >> 18));
        o[1] = (char)(0x80 | ((c >> 12) & 0x3F));
        o[2] = (char)(0x80 | ((c >> 6) & 0x3F));
        o[3] = (char)(0x80 | (c & 0x3F));
        p->scratch_len += 4;
    }
}

static bool fail(JsonParser *p, const char *message, int64_t at) {
    if (!p->error) {
        p->error = message;
        p->error_at = at;
    }
    return false;
}

static inline bool is_ws(uint32_t c) {
    return c == ' ' || c == '\t' || c == '\n' || c == '\r';
}

static inline bool is_digit(uint32_t c) { return c >= '0' && c <= '9'; }

static int64_t skip_ws(const JsonParser *p, int64_t i) {
    while (i < p->len && is_ws(p->s[i])) i++;
    return i;
}

static bool matches(const JsonParser *p, int64_t i, const char *word) {
    for (int64_t k = 0; word[k]; k++)
        if (i + k >= p->len || p->s[i + k] != (uint32_t)(unsigned char)word[k]) return false;
    return true;
}

static bool scan_value(JsonParser *p, int64_t i, int64_t *next, double *value, int32_t *tag);

static int hex_digit(uint32_t c) {
    if (c >= '0' && c <= '9') return (int)(c - '0');
    if (c >= 'a' && c <= 'f') return (int)(c - 'a' + 10);
    if (c >= 'A' && c <= 'F') return (int)(c - 'A' + 10);
    return -1;
}

/* A string whose opening quote is at `begin`; `*next` is past the closing
 * quote. Mirrors `scanstring_unicode`, including where each error points. */
static bool scan_string(JsonParser *p, int64_t begin, int64_t *next, double *out) {
    const uint32_t *s = p->s;
    int64_t len = p->len;
    int64_t end = begin + 1;
    p->scratch_len = 0;
    for (;;) {
        uint32_t c = 0;
        int64_t at;
        for (at = end; at < len; at++) {
            c = s[at];
            if (c == '"' || c == '\\') break;
            if (c <= 0x1f) return fail(p, "Invalid control character at", at);
            scratch_put_cp(p, c);
        }
        if (at >= len) return fail(p, "Unterminated string starting at", begin);
        at++;
        if (c == '"') {
            end = at;
            break;
        }
        if (at == len) return fail(p, "Unterminated string starting at", begin);
        c = s[at];
        if (c != 'u') {
            end = at + 1;
            switch (c) {
            case '"': case '\\': case '/': break;
            case 'b': c = '\b'; break;
            case 'f': c = '\f'; break;
            case 'n': c = '\n'; break;
            case 'r': c = '\r'; break;
            case 't': c = '\t'; break;
            default: return fail(p, "Invalid \\escape", end - 2);
            }
        } else {
            c = 0;
            at++;
            end = at + 4;
            if (end >= len) return fail(p, "Invalid \\uXXXX escape", at - 1);
            for (; at < end; at++) {
                int d = hex_digit(s[at]);
                if (d < 0) return fail(p, "Invalid \\uXXXX escape", end - 5);
                c = (c << 4) | (uint32_t)d;
            }
            if (c >= 0xD800 && c <= 0xDBFF && end + 6 < len && s[at] == '\\' && s[at + 1] == 'u') {
                at += 2;
                uint32_t c2 = 0;
                end += 6;
                for (; at < end; at++) {
                    int d = hex_digit(s[at]);
                    if (d < 0) return fail(p, "Invalid \\uXXXX escape", end - 5);
                    c2 = (c2 << 4) | (uint32_t)d;
                }
                if (c2 >= 0xDC00 && c2 <= 0xDFFF)
                    c = 0x10000 + (((c - 0xD800) << 10) | (c2 - 0xDC00));
                else
                    end -= 6;
            }
            /* Not fatal yet: CPython reports any later syntax error instead,
             * so the refusal waits until the whole document has parsed. */
            if (c >= 0xD800 && c <= 0xDFFF) {
                if (!p->lone_surrogate) p->lone_surrogate = c;
                c = 0xFFFD;
            }
        }
        scratch_put_cp(p, c);
    }
    *next = end;
    *out = pyib_str_new(p->scratch, (int32_t)p->scratch_len);
    return true;
}

/* `_match_number_unicode`. A miss is "Expecting value" at `start`. */
static bool scan_number(JsonParser *p, int64_t start, int64_t *next, double *value, int32_t *tag) {
    const uint32_t *s = p->s;
    int64_t end_idx = p->len - 1;
    int64_t i = start;
    bool is_float = false;
    if (s[i] == '-') {
        i++;
        if (i > end_idx) return fail(p, "Expecting value", start);
    }
    if (s[i] >= '1' && s[i] <= '9') {
        i++;
        while (i <= end_idx && is_digit(s[i])) i++;
    } else if (s[i] == '0') {
        i++;
    } else {
        return fail(p, "Expecting value", start);
    }
    if (i < end_idx && s[i] == '.' && is_digit(s[i + 1])) {
        is_float = true;
        i += 2;
        while (i <= end_idx && is_digit(s[i])) i++;
    }
    if (i < end_idx && (s[i] == 'e' || s[i] == 'E')) {
        int64_t e_start = i;
        i++;
        if (i < end_idx && (s[i] == '-' || s[i] == '+')) i++;
        while (i <= end_idx && is_digit(s[i])) i++;
        if (is_digit(s[i - 1])) is_float = true;
        else i = e_start;
    }
    *next = i;

    p->scratch_len = 0;
    scratch_reserve(p, (size_t)(i - start) + 1);
    for (int64_t k = start; k < i; k++) p->scratch[p->scratch_len++] = (char)s[k];
    p->scratch[p->scratch_len] = 0;
    if (is_float) {
        *value = strtod(p->scratch, NULL);
        *tag = PYIB_TAG_FLOAT;
        return true;
    }
    bool negative = p->scratch[0] == '-';
    size_t digits = p->scratch_len - (negative ? 1 : 0);
    if (digits > JSON_INT_MAX_DIGITS) {
        snprintf(p->custom, sizeof p->custom,
                 "Exceeds the limit (%d digits) for integer string conversion: value has %zu "
                 "digits; use sys.set_int_max_str_digits() to increase the limit",
                 JSON_INT_MAX_DIGITS, digits);
        p->error = p->custom;
        return false;
    }
    if (digits <= 16) {
        uint64_t magnitude = 0;
        for (size_t k = negative ? 1 : 0; k < p->scratch_len; k++)
            magnitude = magnitude * 10 + (uint64_t)(p->scratch[k] - '0');
        if (magnitude <= (UINT64_C(1) << 53) - 1) {
            /* "-0" is the int 0, whose payload must not be -0.0. */
            *value = magnitude == 0 ? 0.0 : (negative ? -(double)magnitude : (double)magnitude);
            *tag = PYIB_TAG_INT;
            return true;
        }
    }
    *value = pyib_bigint_from_decimal(p->scratch, (int32_t)p->scratch_len);
    *tag = PYIB_TAG_BIGINT;
    return true;
}

/* `_parse_array_unicode`; `i` is just past the '['. */
static bool scan_array(JsonParser *p, int64_t i, int64_t *next, double *out) {
    double list = pyib_list_new();
    *out = list;
    i = skip_ws(p, i);
    if (i >= p->len || p->s[i] != ']') {
        for (;;) {
            double item;
            int32_t item_tag;
            int64_t after;
            if (!scan_value(p, i, &after, &item, &item_tag)) return false;
            pyib_list_append(list, item, item_tag);
            i = skip_ws(p, after);
            if (i < p->len && p->s[i] == ']') break;
            if (i >= p->len || p->s[i] != ',') return fail(p, "Expecting ',' delimiter", i);
            i = skip_ws(p, i + 1);
        }
    }
    *next = i + 1;
    return true;
}

/* `_parse_object_unicode`; `i` is just past the '{'. */
static bool scan_object(JsonParser *p, int64_t i, int64_t *next, double *out) {
    double dict = pyib_dict_new();
    *out = dict;
    i = skip_ws(p, i);
    if (i >= p->len || p->s[i] != '}') {
        for (;;) {
            if (i >= p->len || p->s[i] != '"')
                return fail(p, "Expecting property name enclosed in double quotes", i);
            double key;
            int64_t after;
            if (!scan_string(p, i, &after, &key)) return false;
            i = skip_ws(p, after);
            if (i >= p->len || p->s[i] != ':') return fail(p, "Expecting ':' delimiter", i);
            i = skip_ws(p, i + 1);
            double item;
            int32_t item_tag;
            if (!scan_value(p, i, &after, &item, &item_tag)) return false;
            pyib_dict_store(dict, key, PYIB_TAG_STRING, item, item_tag);
            i = skip_ws(p, after);
            if (i < p->len && p->s[i] == '}') break;
            if (i >= p->len || p->s[i] != ',') return fail(p, "Expecting ',' delimiter", i);
            i = skip_ws(p, i + 1);
        }
    }
    *next = i + 1;
    return true;
}

/* `scan_once_unicode`: one value starting exactly at `i`. */
static bool scan_value(JsonParser *p, int64_t i, int64_t *next, double *value, int32_t *tag) {
    if (i >= p->len) return fail(p, "Expecting value", i);
    switch (p->s[i]) {
    case '"':
        *tag = PYIB_TAG_STRING;
        return scan_string(p, i, next, value);
    case '{':
    case '[': {
        if (p->depth >= JSON_MAX_DEPTH) {
            fprintf(stderr, "pyib: json: nesting deeper than %d levels is not supported "
                            "(CPython raises RecursionError)\n", JSON_MAX_DEPTH);
            exit(1);
        }
        p->depth++;
        bool ok;
        if (p->s[i] == '{') {
            *tag = PYIB_TAG_DICT;
            ok = scan_object(p, i + 1, next, value);
        } else {
            *tag = PYIB_TAG_LIST;
            ok = scan_array(p, i + 1, next, value);
        }
        p->depth--;
        return ok;
    }
    case 'n':
        if (matches(p, i, "null")) { *value = 0; *tag = PYIB_TAG_NONE; *next = i + 4; return true; }
        break;
    case 't':
        if (matches(p, i, "true")) { *value = 1; *tag = PYIB_TAG_BOOL; *next = i + 4; return true; }
        break;
    case 'f':
        if (matches(p, i, "false")) { *value = 0; *tag = PYIB_TAG_BOOL; *next = i + 5; return true; }
        break;
    case 'N':
        if (matches(p, i, "NaN")) { *value = NAN; *tag = PYIB_TAG_FLOAT; *next = i + 3; return true; }
        break;
    case 'I':
        if (matches(p, i, "Infinity")) { *value = INFINITY; *tag = PYIB_TAG_FLOAT; *next = i + 8; return true; }
        break;
    case '-':
        if (matches(p, i, "-Infinity")) { *value = -INFINITY; *tag = PYIB_TAG_FLOAT; *next = i + 9; return true; }
        break;
    }
    return scan_number(p, i, next, value, tag);
}

/* Decode UTF-8 to code points. pyib strs are well-formed UTF-8, so this does
 * not validate beyond keeping inside the buffer. */
static uint32_t *decode_utf8(const char *text, int32_t length, int64_t *count) {
    uint32_t *out = malloc(((size_t)length + 1) * sizeof *out);
    if (!out) json_oom();
    int64_t n = 0;
    for (int32_t at = 0; at < length;) {
        uint32_t cp;
        int32_t step = pyib_next_code_point(text, length, at, &cp);
        if (step <= 0) { cp = (unsigned char)text[at]; step = 1; }
        out[n++] = cp;
        at += step;
    }
    *count = n;
    return out;
}

/* The `not X` CPython's TypeError ends with, for the kinds a decoded value
 * or a program's own data can be; NULL leaves the suffix off. */
static const char *json_type_name(int32_t tag) {
    switch (tag) {
    case PYIB_TAG_INT: case PYIB_TAG_BIGINT: return "int";
    case PYIB_TAG_FLOAT: return "float";
    case PYIB_TAG_BOOL: return "bool";
    case PYIB_TAG_NONE: return "NoneType";
    case PYIB_TAG_LIST: return "list";
    case PYIB_TAG_TUPLE: return "tuple";
    case PYIB_TAG_DICT: return "dict";
    case PYIB_TAG_SET: return "set";
    case PYIB_TAG_RANGE: return "range";
    case PYIB_TAG_PATH: return "PosixPath";
    case PYIB_TAG_FILE: return "TextIOWrapper";
    case PYIB_TAG_ARRAY: return "ndarray";
    default: return NULL;
    }
}

/* Returns the value and sets `*out_tag`; or sets `*out_tag` to -1 (a
 * ValueError: the document is malformed) or -2 (a TypeError: `text` is not a
 * str) and `*message` to the str id of the exception's message. */
double pyib_json_loads(double text, int32_t text_tag, int32_t *out_tag, double *message) {
    if (text_tag != PYIB_TAG_STRING) {
        const char *name = json_type_name(text_tag);
        char buffer[128];
        snprintf(buffer, sizeof buffer, "the JSON object must be str, bytes or bytearray%s%s",
                 name ? ", not " : "", name ? name : "");
        *message = pyib_str_new(buffer, (int32_t)strlen(buffer));
        *out_tag = -2;
        return 0;
    }
    JsonParser p;
    memset(&p, 0, sizeof p);
    p.s = decode_utf8(pyib_str_buffer(text), pyib_str_length(text), &p.len);

    double value = 0;
    int32_t tag = PYIB_TAG_NONE;
    bool ok;
    if (p.len > 0 && p.s[0] == 0xFEFF) {
        ok = fail(&p, "Unexpected UTF-8 BOM (decode using utf-8-sig)", 0);
    } else {
        int64_t end;
        ok = scan_value(&p, skip_ws(&p, 0), &end, &value, &tag);
        if (ok) {
            end = skip_ws(&p, end);
            if (end != p.len) ok = fail(&p, "Extra data", end);
        }
    }

    if (ok && p.lone_surrogate) {
        fprintf(stderr,
                "pyib: json: the escape \\u%04x is a lone surrogate, which a pyib str "
                "(UTF-8) cannot hold\n", (unsigned)p.lone_surrogate);
        exit(1);
    }
    if (ok) {
        *out_tag = tag;
    } else {
        char buffer[256];
        const char *full = p.error;
        if (p.error != p.custom) {
            int64_t line = 1, last_newline = -1;
            for (int64_t k = 0; k < p.error_at && k < p.len; k++)
                if (p.s[k] == '\n') { line++; last_newline = k; }
            snprintf(buffer, sizeof buffer, "%s: line %lld column %lld (char %lld)", p.error,
                     (long long)line, (long long)(p.error_at - last_newline), (long long)p.error_at);
            full = buffer;
        }
        *message = pyib_str_new(full, (int32_t)strlen(full));
        *out_tag = -1;
        value = 0;
    }
    free(p.scratch);
    free((void *)p.s);
    return value;
}

/* ================================================================ encoding
 *
 * `json.dumps(obj, indent=None, sort_keys=False, ensure_ascii=True,
 * separators=None)`, as CPython 3.12's encoder writes it: dicts (str, int,
 * float, bool and None keys), lists and tuples, str with `ensure_ascii`'s
 * \uXXXX escapes (surrogate pairs above the BMP), ints of any size, floats by
 * `repr` with NaN/Infinity, true/false/null. Anything else is CPython's
 * TypeError "Object of type X is not JSON serializable".
 */

typedef struct {
    char *data;
    size_t length, capacity;
    int32_t indent;          /* -1: no newlines */
    const char *item_sep;    /* ", " or "," */
    const char *key_sep;     /* ": " */
    bool sort_keys, ensure_ascii;
    int32_t *status;
    double *message;
    int depth;
} json_out;

static void out_bytes(json_out *o, const char *text, size_t length) {
    if (o->length + length + 1 > o->capacity) {
        size_t capacity = o->capacity ? o->capacity : 64;
        while (o->length + length + 1 > capacity) capacity *= 2;
        char *grown = realloc(o->data, capacity);
        if (!grown) { fputs("pyib: out of memory in json.dumps\n", stderr); exit(1); }
        o->data = grown;
        o->capacity = capacity;
    }
    memcpy(o->data + o->length, text, length);
    o->length += length;
}

static void out_text(json_out *o, const char *text) { out_bytes(o, text, strlen(text)); }

static void out_fail(json_out *o, const char *text) {
    if (*o->status) return;
    *o->status = -2;
    *o->message = pyib_str_new(text, (int32_t)strlen(text));
}

static void out_newline(json_out *o) {
    if (o->indent < 0) return;
    out_text(o, "\n");
    for (int i = 0; i < o->depth * o->indent; i++) out_text(o, " ");
}

/* A str's JSON form, from its UTF-8 bytes. */
static void out_string(json_out *o, const char *text, int32_t length) {
    out_text(o, "\"");
    for (int32_t i = 0; i < length;) {
        unsigned char c = (unsigned char)text[i];
        char escaped[16];
        switch (c) {
        case '"': out_text(o, "\\\""); i++; continue;
        case '\\': out_text(o, "\\\\"); i++; continue;
        case '\n': out_text(o, "\\n"); i++; continue;
        case '\r': out_text(o, "\\r"); i++; continue;
        case '\t': out_text(o, "\\t"); i++; continue;
        case '\b': out_text(o, "\\b"); i++; continue;
        case '\f': out_text(o, "\\f"); i++; continue;
        }
        if (c < 0x20) {
            snprintf(escaped, sizeof escaped, "\\u%04x", c);
            out_text(o, escaped);
            i++;
            continue;
        }
        if (c < 0x80 || !o->ensure_ascii) {
            out_bytes(o, text + i, 1);
            i++;
            continue;
        }
        /* Decode one UTF-8 sequence and escape the code point. */
        int extra = c >= 0xF0 ? 3 : c >= 0xE0 ? 2 : 1;
        uint32_t cp = c & (extra == 3 ? 0x07 : extra == 2 ? 0x0F : 0x1F);
        for (int k = 1; k <= extra && i + k < length; k++) cp = (cp << 6) | ((unsigned char)text[i + k] & 0x3F);
        i += extra + 1;
        if (cp >= 0x10000) {
            cp -= 0x10000;
            snprintf(escaped, sizeof escaped, "\\u%04x\\u%04x", 0xD800 + (cp >> 10), 0xDC00 + (cp & 0x3FF));
        } else {
            snprintf(escaped, sizeof escaped, "\\u%04x", cp);
        }
        out_text(o, escaped);
    }
    out_text(o, "\"");
}

static void out_str_value(json_out *o, double value) {
    out_string(o, pyib_str_buffer(value), pyib_str_length(value));
}

static void out_float(json_out *o, double value) {
    if (isnan(value)) { out_text(o, "NaN"); return; }
    if (isinf(value)) { out_text(o, value > 0 ? "Infinity" : "-Infinity"); return; }
    char buffer[PYIB_NUMBER_BUFFER];
    pyib_format_number(buffer, value);
    out_text(o, buffer);
}

static void out_value(json_out *o, double value, int32_t tag);

/* A dict key's text: str as is; int, float, bool and None by their JSON
 * spelling. Returns false for a key JSON cannot have. */
static bool key_text(json_out *o, double key, int32_t tag) {
    char buffer[PYIB_NUMBER_BUFFER];
    switch (tag) {
    case PYIB_TAG_STRING: out_str_value(o, key); return true;
    case PYIB_TAG_INT: pyib_format_int(buffer, key); break;
    case PYIB_TAG_FLOAT:
        if (isnan(key)) strcpy(buffer, "NaN");
        else if (isinf(key)) strcpy(buffer, key > 0 ? "Infinity" : "-Infinity");
        else pyib_format_number(buffer, key);
        break;
    case PYIB_TAG_BOOL: strcpy(buffer, key != 0 ? "true" : "false"); break;
    case PYIB_TAG_NONE: strcpy(buffer, "null"); break;
    default: return false;
    }
    out_string(o, buffer, (int32_t)strlen(buffer));
    return true;
}

static int32_t sort_dict_id;
static int compare_keys(const void *a, const void *b) {
    int32_t x = *(const int32_t *)a, y = *(const int32_t *)b;
    int32_t c = pyib_value_cmp(pyib_dict_key_values[sort_dict_id][x], pyib_dict_key_tags[sort_dict_id][x],
                               pyib_dict_key_values[sort_dict_id][y], pyib_dict_key_tags[sort_dict_id][y]);
    return c != 0 ? c : (x > y) - (x < y);
}

static void out_dict(json_out *o, double dict) {
    int32_t id = pyib_dict_index(dict);
    int32_t length = pyib_dict_lengths[id];
    if (length == 0) { out_text(o, "{}"); return; }
    int32_t *order = malloc((size_t)length * sizeof *order);
    if (!order) { fputs("pyib: out of memory in json.dumps\n", stderr); exit(1); }
    for (int32_t i = 0; i < length; i++) order[i] = i;
    if (o->sort_keys) {
        for (int32_t i = 1; i < length; i++) {
            if (pyib_dict_key_tags[id][i] != pyib_dict_key_tags[id][0]) {
                free(order);
                out_fail(o, "'<' not supported between instances of different key types");
                return;
            }
        }
        sort_dict_id = id;
        qsort(order, (size_t)length, sizeof *order, compare_keys);
    }
    out_text(o, "{");
    o->depth++;
    for (int32_t k = 0; k < length && !*o->status; k++) {
        int32_t i = order[k];
        if (k > 0) out_text(o, o->item_sep);
        out_newline(o);
        int32_t key_tag = pyib_dict_key_tags[id][i];
        if (!key_text(o, pyib_dict_key_values[id][i], key_tag)) {
            char text[160];
            snprintf(text, sizeof text, "keys must be str, int, float, bool or None, not %s",
                     pyib_type_name(pyib_dict_key_values[id][i], key_tag));
            out_fail(o, text);
            break;
        }
        out_text(o, o->key_sep);
        out_value(o, pyib_dict_values[id][i], pyib_dict_value_tags[id][i]);
    }
    o->depth--;
    free(order);
    out_newline(o);
    out_text(o, "}");
}

static void out_list(json_out *o, double list_value) {
    int32_t list = pyib_list_index(list_value);
    int32_t length = pyib_list_lengths[list];
    if (length == 0) { out_text(o, "[]"); return; }
    out_text(o, "[");
    o->depth++;
    for (int32_t i = 0; i < length && !*o->status; i++) {
        if (i > 0) out_text(o, o->item_sep);
        out_newline(o);
        out_value(o, pyib_list_value_ptrs[list][i], pyib_list_tag_ptrs[list][i]);
    }
    o->depth--;
    out_newline(o);
    out_text(o, "]");
}

static void out_value(json_out *o, double value, int32_t tag) {
    if (*o->status) return;
    if (o->depth > 1000) { out_fail(o, "maximum recursion depth exceeded while encoding a JSON object"); return; }
    char buffer[PYIB_NUMBER_BUFFER];
    switch (tag) {
    case PYIB_TAG_NONE: out_text(o, "null"); return;
    case PYIB_TAG_BOOL: out_text(o, value != 0 ? "true" : "false"); return;
    case PYIB_TAG_INT: pyib_format_int(buffer, value); out_text(o, buffer); return;
    case PYIB_TAG_BIGINT: {
        double text = pyib_bigint_to_string(value);
        out_bytes(o, pyib_str_buffer(text), (size_t)pyib_str_length(text));
        return;
    }
    case PYIB_TAG_FLOAT: out_float(o, value); return;
    case PYIB_TAG_STRING: out_str_value(o, value); return;
    case PYIB_TAG_LIST: case PYIB_TAG_TUPLE: out_list(o, value); return;
    case PYIB_TAG_DICT: out_dict(o, value); return;
    case PYIB_TAG_OBJECT:
        if (!isnan(pyib_dict_base(value, tag))) { out_dict(o, pyib_dict_base(value, tag)); return; }
        {
            int32_t base_tag = 0;
            double base = pyib_builtin_base(value, tag, &base_tag);
            if (!isnan(base) && base_tag == PYIB_TAG_LIST) { out_list(o, base); return; }
        }
        /* fall through */
    default: {
        char text[160];
        snprintf(text, sizeof text, "Object of type %s is not JSON serializable", pyib_type_name(value, tag));
        out_fail(o, text);
    }
    }
}

/* The text of `separators` given as a (item, key) tuple of str, or NULL. */
static const char *separator_at(double tuple, int32_t index, char *out, size_t size) {
    int32_t list = pyib_list_index(tuple);
    if (pyib_list_lengths[list] != 2 || pyib_list_tag_ptrs[list][index] != PYIB_TAG_STRING) return NULL;
    double text = pyib_list_value_ptrs[list][index];
    int32_t length = pyib_str_length(text);
    if ((size_t)length >= size) length = (int32_t)size - 1;
    memcpy(out, pyib_str_buffer(text), (size_t)length);
    out[length] = '\0';
    return out;
}

double pyib_json_dumps(double value, int32_t tag, double indent, int32_t indent_tag,
                       double sort_keys, double ensure_ascii, double separators, int32_t separators_tag,
                       int32_t *status, double *message) {
    *status = 0;
    char item_sep[32], key_sep[32];
    json_out o = {NULL, 0, 0, -1, ", ", ": ", sort_keys != 0, ensure_ascii != 0, status, message, 0};
    if (indent_tag == PYIB_TAG_INT || indent_tag == PYIB_TAG_BOOL) {
        o.indent = indent < 0 ? 0 : (int32_t)indent;
        o.item_sep = ",";
    } else if (indent_tag != PYIB_TAG_NONE) {
        out_fail(&o, "json.dumps(indent=...) here takes an int or None");
        return 0;
    }
    if (separators_tag == PYIB_TAG_TUPLE || separators_tag == PYIB_TAG_LIST) {
        const char *item = separator_at(separators, 0, item_sep, sizeof item_sep);
        const char *key = separator_at(separators, 1, key_sep, sizeof key_sep);
        if (!item || !key) { out_fail(&o, "json.dumps(separators=...) takes two str"); return 0; }
        o.item_sep = item;
        o.key_sep = key;
    }
    out_value(&o, value, tag);
    double result = *status ? 0 : pyib_str_new(o.data ? o.data : "", (int32_t)o.length);
    free(o.data);
    return result;
}
