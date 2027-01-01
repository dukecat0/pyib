/* The recursive value renderer.
 *
 * This was `src/compiler/printing.rs`'s `emit_print_value_function` and the
 * dispatch under it -- about 900 lines of builder calls describing what is,
 * read plainly, a switch and two loops. The semantics are preserved exactly,
 * including the places pyib diverges from CPython, which are called out where
 * they occur. The differential suite compares stdout against CPython, so drift
 * shows up as a test failure.
 *
 * One structural difference from the emitted version. That one could omit the
 * list arm entirely in a program that builds no lists, because it was generated
 * per program; a precompiled runtime cannot, so every arm is always present and
 * the unreachable ones are simply never taken. See the note on the id tables in
 * pyib_rt.h.
 *
 * SINK. Everything renders through a `pyib_render` -- a `write` callback and a
 * context -- so the same code serves `print()` (a stdout sink) and `repr(x)`
 * (a buffer sink in `pyib_repr_of` below). Before repr() existed the printer
 * wrote to stdout directly, and the two paths cannot be allowed to disagree
 * about a corner: `repr` is literally the printer's element mode, and the
 * recursion that makes containers render comes from here either way.
 */

#include "pyib_rt.h"

#include <stdio.h>
#include <stdlib.h>
#include <string.h>

/* Where a renderer puts its output. `write` gets the exact bytes and their
 * length; the context is whatever the sink needs, and only the sink's own
 * wrapper functions touch it. */
typedef struct pyib_render_frame {
    double value;
    int32_t tag;
    struct pyib_render_frame *previous;
} pyib_render_frame;

typedef struct {
    void (*write)(const char *data, int32_t len, void *ctx);
    void *ctx;
    pyib_render_frame *active;
} pyib_render;

static void render_text(pyib_render *r, const char *text) {
    r->write(text, (int32_t)strlen(text), r->ctx);
}

/* Strings are printed as a "%s" *argument* rather than as the format string, so
 * text containing '%' is safe. A string carrying an embedded NUL would truncate
 * here, which is what the emitted printer did too -- nothing in the supported
 * subset can build one. */
static void render_bytes(pyib_render *r, const char *text, int32_t len) {
    r->write(text, len, r->ctx);
}

/* The one renderer, declared here because `print_element` recurses through it
 * from above its definition. */
static void render_value(pyib_render *r, double value, int32_t tag, int32_t repr);

/* ------------------------------------------------------------ stdout sink */

static void stdout_write(const char *data, int32_t len, void *ctx) {
    (void)ctx;
    fwrite(data, 1, (size_t)len, stdout);
}

static pyib_render stdout_render = {stdout_write, NULL, NULL};

/* One string. A bare print writes the bytes as they are; a repr() wraps them in
 * the quote CPython would pick and escapes what CPython escapes, so a list of
 * strings with control characters prints something that can be read back.
 *
 * Written with an explicit length rather than `printf("%s")`: a pyib string is
 * (pointer, length) with no terminator guarantee for its interior, and the
 * escaping loop has to visit every byte anyway. */
static void print_string_id(pyib_render *r, double id, int32_t repr) {
    const char *buffer = pyib_str_buffer(id);
    int32_t length = pyib_str_length(id);

    if (!repr) {
        render_bytes(r, buffer, length);
        return;
    }

    /* The quote CPython picks: single, unless the string contains a single
     * quote and no double quote. Only the enclosing quote is escaped inside. */
    bool has_single = false;
    bool has_double = false;
    for (int32_t i = 0; i < length; i++) {
        if (buffer[i] == '\'') {
            has_single = true;
        } else if (buffer[i] == '"') {
            has_double = true;
        }
    }
    char quote = (has_single && !has_double) ? '"' : '\'';

    render_bytes(r, &quote, 1);
    char escape[16];
    /* By code point, not by byte. CPython escapes exactly what
     * `str.isprintable()` is false for, and that is a question about
     * characters: U+2028, U+00A0 and U+200B are all unprintable and all
     * multi-byte, and a byte-wise loop passed them through raw because their
     * lead bytes are >= 0x80. The escape CPython picks is by width --
     * `\xNN` below U+0100, `\uNNNN` below U+10000, `\UNNNNNNNN` above. */
    for (int32_t i = 0; i < length;) {
        uint32_t cp;
        int32_t width = pyib_next_code_point(buffer, length, i, &cp);
        const char *start = buffer + i;
        i += width;
        if (cp == (uint32_t)quote) {
            escape[0] = '\\';
            escape[1] = (char)quote;
            render_bytes(r, escape, 2);
        } else if (cp == '\\') {
            render_text(r, "\\\\");
        } else if (cp == '\n') {
            render_text(r, "\\n");
        } else if (cp == '\r') {
            render_text(r, "\\r");
        } else if (cp == '\t') {
            render_text(r, "\\t");
        } else if (!pyib_code_point_printable(cp)) {
            int32_t written;
            if (cp < 0x100) {
                written = snprintf(escape, sizeof escape, "\\x%02x", (unsigned)cp);
            } else if (cp < 0x10000) {
                written = snprintf(escape, sizeof escape, "\\u%04x", (unsigned)cp);
            } else {
                written = snprintf(escape, sizeof escape, "\\U%08x", (unsigned)cp);
            }
            render_bytes(r, escape, written);
        } else {
            render_bytes(r, start, width);
        }
    }
    render_bytes(r, &quote, 1);
}

/* One container element. CPython renders elements with repr(), and passing 1
 * here is also what lets containers nest arbitrarily deep -- the recursion is
 * at runtime, so `[[1, 2]]` costs no extra code. */
static void print_element(pyib_render *r, double value, int32_t tag) {
    render_value(r, value, tag, 1);
}

static void print_sequence(pyib_render *r, double id_value, bool as_tuple, bool as_repr) {
    if (as_tuple) {
        double text = as_repr ? pyib_tuple_text_of(id_value) : pyib_tuple_str_of(id_value);
        if (pyib_exception_pending()) return;
        if (text < 0 && !as_repr) {
            text = pyib_tuple_text_of(id_value);
            if (pyib_exception_pending()) return;
        }
        if (text >= 0) { print_string_id(r, text, 0); return; }
    }
    int32_t id = pyib_list_index(id_value);
    int32_t length = pyib_list_lengths[id];

    const char *type_name = as_tuple ? pyib_tuple_type_name(id_value) : NULL;
    if (type_name) render_text(r, type_name);
    render_text(r, as_tuple ? "(" : "[");
    for (int32_t i = 0; i < pyib_list_lengths[id]; i++) {
        if (i > 0) {
            render_text(r, ", ");
        }
        if (type_name) {
            render_text(r, pyib_tuple_field_name(id_value, i));
            render_text(r, "=");
        }
        print_element(r, pyib_list_value_ptrs[id][i], pyib_list_tag_ptrs[id][i]);
        if (pyib_exception_pending()) return;
    }
    /* CPython renders a single-element tuple with a trailing comma: (1,) */
    if (as_tuple && !type_name && length == 1) {
        render_text(r, ",");
    }
    render_text(r, as_tuple ? ")" : "]");
}

/* An array renders itself: the layout is a pass over the whole buffer that
 * picks one notation, one precision and one column width, which is numpy's rule
 * and lives in runtime/array_format.c. Sized with one call and filled with a
 * second, because that text is far larger than anything else here and a fixed
 * buffer would either waste or truncate. */
static void print_array(pyib_render *r, double id, bool repr) {
    bool scalar = pyib_array_ndim(id) == 0;
    int32_t needed = scalar ? pyib_array_scalar_text(id, repr, NULL, 0)
                   : repr ? pyib_array_repr_text(id, NULL, 0) : pyib_array_text(id, NULL, 0);
    char *text = malloc((size_t)needed + 1);
    if (text == NULL) {
        render_text(r, "<array>");
        return;
    }
    if (scalar) pyib_array_scalar_text(id, repr, text, needed + 1);
    else if (repr) pyib_array_repr_text(id, text, needed + 1);
    else pyib_array_text(id, text, needed + 1);
    r->write(text, needed, r->ctx);
    free(text);
}

/* `{1, 2, 3}`, in slot order, and `set()` when there is nothing to brace --
 * CPython has no empty-set literal to print, so it prints the constructor.
 *
 * The order is the table's, which is the whole reason runtime/sets.c is laid
 * out the way it is. Reached through `pyib_set_to_list` rather than by walking
 * the slots here, so the printer and the interpreter loop cannot disagree about
 * which members a set has. */
static void print_set(pyib_render *r, double id_value) {
    /* `frozenset` renders with the braces inside the call, and an empty one as
     * the bare constructor -- both exactly as CPython prints them. */
    int32_t frozen = pyib_set_is_frozen(id_value);
    if (pyib_set_length(id_value) == 0) {
        render_text(r, frozen ? "frozenset()" : "set()");
        return;
    }
    double members = pyib_set_to_list(id_value);
    int32_t id = pyib_list_index(members);
    int32_t length = pyib_list_lengths[id];
    const double *values = pyib_list_value_ptrs[id];
    const int32_t *tags = pyib_list_tag_ptrs[id];

    if (frozen) {
        render_text(r, "frozenset(");
    }
    render_text(r, "{");
    for (int32_t i = 0; i < length; i++) {
        if (i > 0) {
            render_text(r, ", ");
        }
        print_element(r, values[i], tags[i]);
    }
    render_text(r, "}");
    if (frozen) {
        render_text(r, ")");
    }
    pyib_list_release(members);
}

static void print_dict(pyib_render *r, double id_value) {
    int32_t id = pyib_dict_index(id_value);
    /* A collections kind wraps the braces: `Counter({...})`,
     * `defaultdict(<class 'list'>, {...})`, and an empty Counter or
     * OrderedDict prints as just `Counter()`. A Counter lists by count. */
    const char *open, *close;
    double factory = 0;
    int32_t factory_tag = PYIB_TAG_NONE;
    int32_t kind = pyib_dict_repr_frame(id_value, &open, &close, &factory, &factory_tag);
    if (*open) render_text(r, open);
    if (kind == 2) {
        print_element(r, factory, factory_tag);
        render_text(r, ", ");
    } else if (kind != 0 && pyib_dict_lengths[id] == 0) {
        render_text(r, close);
        return;
    }
    int32_t *order = pyib_dict_repr_order(id_value);

    render_text(r, "{");
    for (int32_t i = 0; i < pyib_dict_lengths[id]; i++) {
        // A representation can clear or resize the dictionary. Capture this
        // pair before invoking either protocol, then reread the table on the
        // next step, as Python's dictionary repr iteration does.
        int32_t at = order ? order[i] : i;
        double key = pyib_dict_key_values[id][at], value = pyib_dict_values[id][at];
        int32_t key_tag = pyib_dict_key_tags[id][at], value_tag = pyib_dict_value_tags[id][at];
        if (i > 0) {
            render_text(r, ", ");
        }
        print_element(r, key, key_tag);
        if (pyib_exception_pending()) break;
        render_text(r, ": ");
        print_element(r, value, value_tag);
        if (pyib_exception_pending()) break;
    }
    free(order);
    if (pyib_exception_pending()) return;
    render_text(r, "}");
    if (*close) render_text(r, close);
}

/* The class name for a code. Code 0 is unused and anything past the table is a
 * class this program does not know, both of which render as the root -- which
 * is what the emitted switch's default arm did. */
static void print_exception_name(pyib_render *r, int32_t code) {
    const char *name = "BaseException";
    if (code > 0 && code < pyib_exc_class_count) {
        name = pyib_exc_class_names[code];
    }
    render_text(r, name);
}

/* `type(e).__name__` for an exception class code, as a str id. */
double pyib_exc_class_name_value(int32_t code) {
    const char *name = "BaseException";
    if (code > 0 && code < pyib_exc_class_count) name = pyib_exc_class_names[code];
    return pyib_str_new(name, (int32_t)strlen(name));
}

static double (*pyib_exc_text)(double, int32_t) = NULL;

void pyib_register_exception_text(double (*fn)(double, int32_t)) {
    pyib_exc_text = fn;
}

double pyib_exc_text_of(double value, int32_t repr) {
    if (pyib_exc_text != NULL) {
        double rendered = pyib_exc_text(value, repr);
        if (rendered >= 0.0) {
            return rendered;
        }
    }
    if (repr) {
        return -1.0;
    }
    return pyib_exc_messages[pyib_exc_index(value)];
}

/* str() shows the message CPython would -- nothing for no arguments, the single
 * argument for one, the args tuple for several -- while repr(), which container
 * elements get, shows `ClassName(args...)`. */
static void print_exception(pyib_render *r, double id_value, int32_t repr) {
    if (pyib_exc_text != NULL) {
        double rendered = pyib_exc_text(id_value, repr);
        if (rendered >= 0.0) {
            render_bytes(r, pyib_str_buffer(rendered), pyib_str_length(rendered));
            return;
        }
    }
    int32_t id = pyib_exc_index(id_value);
    int32_t code = pyib_exc_codes[id];
    /* Ids, not indices: both columns hold a packed id whose generation lives
     * above the index, so they are read whole and unpacked by the accessor
     * rather than cast. Reading them as `int32_t` -- which this did while the
     * emitter had already widened them -- yields the low half of a double's
     * bits, which is zero for every id small enough to matter. */
    double message = pyib_exc_messages[id];
    double args = pyib_exc_args[id];
    int32_t args_index = pyib_list_index(args);
    int32_t arg_count = pyib_list_lengths[args_index];

    if (repr) {
        print_exception_name(r, code);
        render_text(r, "(");
        const double *values = pyib_list_value_ptrs[args_index];
        const int32_t *tags = pyib_list_tag_ptrs[args_index];
        for (int32_t i = 0; i < arg_count; i++) {
            if (i > 0) {
                render_text(r, ", ");
            }
            print_element(r, values[i], tags[i]);
        }
        render_text(r, ")");
        return;
    }

    if (arg_count > 1) {
        print_sequence(r, args, true, true);
        return;
    }
    /* The message was rendered when the instance was built, where the
     * argument's tag was most likely still known; only the id survives here. */
    print_string_id(r, message, 0);
}

/* How an instance renders, when the program defines `__str__` or `__repr__`.
 *
 * A callback rather than something this file can work out, because the answer
 * is *generated code*: which method a class implements is a compile-time fact,
 * and calling one means dispatching on the object's class id through a switch
 * only the emitter can build. The module registers one function here before any
 * module body runs, exactly as it registers the exception tables.
 *
 * It has to be a callback rather than a compile-time decision at each `print`
 * for one reason: `print([a, b])` renders its elements *here*, walking the list
 * columns, and the emitter is nowhere in sight by then. Routing both the direct
 * and the nested case through this keeps them from disagreeing.
 */
static double (*pyib_object_text)(double, int32_t) = NULL;

void pyib_register_object_text(double (*fn)(double, int32_t)) {
    pyib_object_text = fn;
}

/* ------------------------------------------------------------ enum classes */

/* One enum class's member tables, registered by the generated module before
 * any module body runs. A member value carries `(class_index << 16) |
 * member_index` packed in its payload (`DESIGN.md#enums` Stage 1), and this is what
 * unpacks it: which class it belongs to, and what its name/value are. The
 * tables themselves are constants in the generated module -- the same ones
 * `.name`/`.value` read -- so registration only hands over their addresses. */
typedef struct {
    int32_t class_index;
    const char *class_text;
    int32_t count;
    int32_t kind;              /* Plain=0, Int=1, Str=2, Flag=3, IntFlag=4 */
    const double *names;       /* string ids */
    const double *values;      /* payloads */
    const int32_t *tags;
} pyib_enum_entry;

#define PYIB_ENUM_MAX 64
static pyib_enum_entry pyib_enums[PYIB_ENUM_MAX];
static int32_t pyib_enum_count = 0;

void pyib_register_enum(int32_t class_index, const char *class_text,
                        int32_t count, const double *names,
                        const double *values, const int32_t *tags,
                        int32_t kind) {
    if (pyib_enum_count >= PYIB_ENUM_MAX) {
        return;
    }
    pyib_enum_entry *entry = &pyib_enums[pyib_enum_count++];
    entry->class_index = class_index;
    entry->class_text = class_text;
    entry->count = count;
    entry->kind = kind;
    entry->names = names;
    entry->values = values;
    entry->tags = tags;
}

static const pyib_enum_entry *enum_entry_of(double value) {
    /* The payload is a u32 packed id stored as a double; ids are small enough
     * that the cast is exact. */
    uint32_t packed = (uint32_t)(int64_t)value;
    int32_t class_index = (int32_t)(packed >> 16);
    for (int32_t i = 0; i < pyib_enum_count; i++) {
        if (pyib_enums[i].class_index == class_index) {
            return &pyib_enums[i];
        }
    }
    return NULL;
}

/* Runtime class values use the same canonical member order as direct calls. */
double pyib_enum_class_members(double class_payload) {
    for (int32_t i = 0; i < pyib_enum_count; ++i) {
        const pyib_enum_entry *entry = &pyib_enums[i];
        if (entry->class_index != class_payload) continue;
        double list = pyib_list_new();
        for (int32_t member = 0; member < entry->count; ++member) {
            double value = (double)(((uint32_t)entry->class_index << 16) | (uint32_t)member);
            pyib_list_append(list, value, PYIB_TAG_ENUM);
        }
        return list;
    }
    return -1.0;
}

/* Iterating / listing an enum *value* rather than its class: a declared
 * member yields itself; a composite (`P.R | P.W`) yields one single per set
 * bit, in definition order. Returns a fresh list of packed enum payloads. */
double pyib_enum_members_of(double value) {
    double list = pyib_list_new();
    const pyib_enum_entry *entry = enum_entry_of(value);
    if (entry == NULL) {
        return list;
    }
    uint32_t packed = (uint32_t)(int64_t)value;
    int32_t low = (int32_t)(packed & 0xFFFF);
    if (!(low & 0x8000)) {
        /* A declared member iterates as itself. */
        if (low < entry->count) {
            pyib_list_append(list, value, PYIB_TAG_ENUM);
        }
        return list;
    }
    int32_t mask = low & 0x7FFF;
    for (int32_t i = 0; i < entry->count; i++) {
        uint32_t v = (uint32_t)entry->values[i];
        if ((mask & v) == v && v != 0 && (v & (v - 1)) == 0) {
            double member = (double)(((uint32_t)entry->class_index << 16) | (uint32_t)i);
            pyib_list_append(list, member, PYIB_TAG_ENUM);
        }
    }
    return list;
}

/* The value bits of an enum member or composite, or -1 when the payload is
 * not a member of a class this program registered. This is what containment
 * and equality against a *runtime* member answer through -- `m in rw`, where
 * rw's payload reached runtime and no compile-time constant exists to fold.
 * A non-member lhs (a bare int, a string) gets -1 and reads as "not in". */
double pyib_enum_mask_of(double value) {
    const pyib_enum_entry *entry = enum_entry_of(value);
    if (entry == NULL) {
        return -1.0;
    }
    uint32_t packed = (uint32_t)(int64_t)value;
    int32_t low = (int32_t)(packed & 0xFFFF);
    if (low & 0x8000) {
        return (double)(low & 0x7FFF);
    }
    if (low >= entry->count) {
        return -1.0;
    }
    return entry->values[low];
}

/* The registered kind of the class behind a member payload, or -1. Same
 * mapping `pyib_register_enum` was given: 0=Enum, 1=IntEnum, 2=StrEnum,
 * 3=Flag, 4=IntFlag. Equality against a bare number folds only for the kinds
 * whose members *are* numbers (1 and 4); plain members equal nothing but
 * themselves. */
int32_t pyib_enum_kind_of(double value) {
    const pyib_enum_entry *entry = enum_entry_of(value);
    if (entry == NULL) {
        return -1;
    }
    return entry->kind;
}

/* str() and repr() of a member read out of a list, where the payload is no
 * longer a compile-time constant the emitter could have folded.
 *
 * Measured against CPython 3.12 (`DESIGN.md#enums` Stage 4): a declared member str()s
 * as its value for IntEnum/StrEnum and as `Color.RED` for plain; a composite
 * str()s as `P.R|W` -- or the bare number for IntFlag -- repr()s as
 * `<P.R|W: 3>`, and the empty combination is `<P: 0>` / `P(0)`. */
void pyib_render_enum(pyib_render *r, double value, int32_t repr) {
    const pyib_enum_entry *entry = enum_entry_of(value);
    if (entry == NULL) {
        render_value(r, value, PYIB_TAG_FLOAT, repr);
        return;
    }
    uint32_t packed = (uint32_t)(int64_t)value;
    int32_t low = (int32_t)(packed & 0xFFFF);

    char number[PYIB_NUMBER_BUFFER];
    if (low & 0x8000) {
        int32_t mask = low & 0x7FFF;
        /* The names of the members claiming bits of the mask. */
        bool any = false;
        for (int32_t i = 0; i < entry->count; i++) {
            uint32_t v = (uint32_t)entry->values[i];
            if ((mask & v) == v && v != 0 && (v & (v - 1)) == 0) {
                any = true;
                break;
            }
        }
        if (!repr && entry->kind == 4) {
            /* IntFlag: str() is the bare number, whatever the mask. */
            pyib_format_int(number, (double)mask);
            render_text(r, number);
            return;
        }
        if (!repr && !any) {
            /* An empty Flag combination strs as the constructor call. */
            render_text(r, entry->class_text);
            render_text(r, "(0)");
            return;
        }
        if (repr) {
            /* repr: `<P.R|W: 3>`, and the empty combination `<P: 0>`. */
            render_text(r, "<");
        }
        render_text(r, entry->class_text);
        if (any) {
            render_text(r, ".");
            bool first = true;
            for (int32_t i = 0; i < entry->count; i++) {
                uint32_t v = (uint32_t)entry->values[i];
                if ((mask & v) != v || v == 0 || (v & (v - 1)) != 0) {
                    continue;
                }
                if (!first) {
                    render_text(r, "|");
                }
                const char *name = pyib_str_buffer(entry->names[i]);
                render_bytes(r, name, (int32_t)strlen(name));
                first = false;
            }
        }
        if (!repr) {
            return;
        }
        render_text(r, ": ");
        pyib_format_int(number, (double)mask);
        render_text(r, number);
        render_text(r, ">");
        return;
    }

    int32_t member_index = low;
    if (member_index >= entry->count) {
        render_value(r, value, PYIB_TAG_FLOAT, repr);
        return;
    }
    double name_id = entry->names[member_index];
    const char *name = pyib_str_buffer(name_id);

    if (!repr) {
        if (entry->kind == 1 || entry->kind == 2 || entry->kind == 4) {
            double value_id =
                pyib_str_of(entry->values[member_index], entry->tags[member_index]);
            render_bytes(r, pyib_str_buffer(value_id), pyib_str_length(value_id));
            return;
        }
        render_text(r, entry->class_text);
        render_text(r, ".");
        render_bytes(r, name, (int32_t)strlen(name));
        return;
    }
    double value_id = pyib_repr_of(entry->values[member_index], entry->tags[member_index]);
    render_text(r, "<");
    render_text(r, entry->class_text);
    render_text(r, ".");
    render_bytes(r, name, (int32_t)strlen(name));
    render_text(r, ": ");
    render_bytes(r, pyib_str_buffer(value_id), pyib_str_length(value_id));
    render_text(r, ">");
}

/* The rendered text of an instance, as a string id.
 *
 * Shared with `pyib_str_of` in strings.c, so `str(x)` and `print(x)` render an
 * instance the same way even when they reach it by different routes -- the
 * emitter dispatches directly where it knows the tag, and both of these catch
 * the paths where it does not. */
double pyib_object_text_of(double object, int32_t repr) {
    if (pyib_object_text != NULL) {
        return pyib_object_text(object, repr);
    }
    return pyib_object_default_repr(object);
}

static void render_value_inner(pyib_render *r, double value, int32_t tag, int32_t repr) {
    switch (tag) {
    /* An instance. The callback returns the id of an already-rendered string --
     * `__str__` produced the text, so it is printed as-is rather than quoted
     * the way a string *value* would be inside a container. */
    case PYIB_TAG_OBJECT:
        if (pyib_object_text != NULL) {
            double text = pyib_object_text(value, repr);
            if (!pyib_exception_pending()) print_string_id(r, text, 0);
        } else {
            double text = pyib_object_default_repr(value);
            render_bytes(r, pyib_str_buffer(text), pyib_str_length(text));
        }
        return;

    case PYIB_TAG_BIGINT: {
        double text = pyib_bigint_to_string(value);
        render_bytes(r, pyib_str_buffer(text), pyib_str_length(text));
        return;
    }
    case PYIB_TAG_INT: {
        char buffer[PYIB_NUMBER_BUFFER];
        pyib_format_int(buffer, value);
        render_text(r, buffer);
        return;
    }

    case PYIB_TAG_BOOL:
        render_text(r, value != 0.0 ? "True" : "False");
        return;

    case PYIB_TAG_NONE:
        render_text(r, "None");
        return;

    case PYIB_TAG_NOTIMPLEMENTED:
        render_text(r, "NotImplemented");
        return;

    /* `print(Path("/a"))` shows `/a`, but inside a container CPython uses
     * repr: `[PosixPath('/a')]`. The payload is a string id either way, so the
     * wrapper goes around the ordinary string printer, which already quotes. */
    case PYIB_TAG_PATH:
        if (repr) {
            render_text(r, "PosixPath(");
        }
        print_string_id(r, value, repr);
        if (repr) {
            render_text(r, ")");
        }
        return;

    case PYIB_TAG_BYTES:
    case PYIB_TAG_BYTEARRAY: {
        int32_t id = pyib_list_index(value);
        const double *values = pyib_list_value_ptrs[id];
        int32_t count = pyib_list_lengths[id];
        bool single = false, dual = false;
        for (int32_t i = 0; i < count; i++) {
            if ((int)values[i] == 39) single = true;
            if ((int)values[i] == 34) dual = true;
        }
        char quote = single && !dual ? 34 : 39;
        if (tag == PYIB_TAG_BYTEARRAY) render_text(r, "bytearray(");
        render_text(r, "b");
        render_bytes(r, &quote, 1);
        for (int32_t i = 0; i < count; i++) {
            unsigned char c = (unsigned char)values[i];
            if (c == quote || c == 92) {
                char escaped[2] = {92, (char)c};
                render_bytes(r, escaped, 2);
            } else if (c == 10) render_text(r, "\\n");
            else if (c == 13) render_text(r, "\\r");
            else if (c == 9) render_text(r, "\\t");
            else if (c >= 32 && c < 127) render_bytes(r, (const char *)&c, 1);
            else {
                char escaped[5];
                snprintf(escaped, sizeof escaped, "\\x%02x", c);
                render_bytes(r, escaped, 4);
            }
        }
        render_bytes(r, &quote, 1);
        if (tag == PYIB_TAG_BYTEARRAY) render_text(r, ")");
        return;
    }
    case PYIB_TAG_MEMORYVIEW: {
        char text[64];
        int32_t id = pyib_mv_index(value);
        snprintf(text, sizeof text, "<memory at 0x%lx>", (unsigned long)(0x100000 + (id + 1) * 16));
        render_text(r, text);
        return;
    }
    case PYIB_TAG_MODULE:
        render_text(r, "<module '");
        render_bytes(r, pyib_str_buffer(value), (size_t)pyib_str_length(value));
        render_text(r, "'>");
        return;
    case PYIB_TAG_LIST:
        print_sequence(r, value, false, repr != 0);
        return;

    case PYIB_TAG_TUPLE:
        print_sequence(r, value, true, repr != 0);
        return;

    /* `slice(1, 3, None)`: start, stop and step, each as its repr. */
    case PYIB_TAG_SLICE: {
        render_text(r, "slice(");
        for (int32_t part = 0; part < 3; part++) {
            int32_t row = pyib_list_index(value);
            if (part > 0) render_text(r, ", ");
            print_element(r, pyib_list_value_ptrs[row][part], pyib_list_tag_ptrs[row][part]);
            if (pyib_exception_pending()) return;
        }
        render_text(r, ")");
        return;
    }

    case PYIB_TAG_DICT:
        print_dict(r, value);
        return;

    case PYIB_TAG_RANGE: {
        int32_t id = pyib_range_index(value);
        char buffer[PYIB_NUMBER_BUFFER];
        render_text(r, "range(");
        pyib_format_int(buffer, pyib_range_starts[id]);
        render_text(r, buffer);
        render_text(r, ", ");
        pyib_format_int(buffer, pyib_range_ends[id]);
        render_text(r, buffer);
        if (pyib_range_steps[id] != 1.0) {
            render_text(r, ", ");
            pyib_format_int(buffer, pyib_range_steps[id]);
            render_text(r, buffer);
        }
        render_text(r, ")");
        return;
    }

    case PYIB_TAG_SET:
        print_set(r, value);
        return;

    case PYIB_TAG_NUMPY_DTYPE: {
        char text[64];
        int32_t length = pyib_numpy_dtype_text(value, repr, text, sizeof text);
        render_bytes(r, text, length);
        return;
    }
    case PYIB_TAG_ARRAY:
        print_array(r, value, repr);
        return;

    /* A complex renders through its own formatter, and repr and str are the
     * same text for a complex -- CPython quotes neither. `render_bytes` takes
     * the length rather than trusting a NUL the string table may not carry. */
    case PYIB_TAG_COMPLEX: {
        double text = pyib_complex_str(value);
        render_bytes(r, pyib_str_buffer(text), pyib_str_length(text));
        return;
    }

    case PYIB_TAG_EXCEPTION:
        print_exception(r, value, repr);
        return;

    /* An enum member: unpacked through the registered member tables. */
    case PYIB_TAG_ENUM:
        pyib_render_enum(r, value, repr);
        return;

    case PYIB_TAG_STRING:
        print_string_id(r, value, repr);
        return;

    case PYIB_TAG_CLASS: {
        char buffer[256];
        render_text(r, "<class '");
        render_text(r, pyib_class_display_name(value, buffer, sizeof buffer));
        render_text(r, "'>");
        return;
    }
    case PYIB_TAG_FLOAT: {
        char buffer[PYIB_NUMBER_BUFFER];
        pyib_format_number(buffer, value);
        render_text(r, buffer);
        return;
    }
    /* Every other kind -- a function, a generator, an exception class, a
     * file -- has no text of its own, and renders as CPython's repr of it
     * (`<function f at 0x...>`). This arm used to print the payload as a
     * number, so `repr(f)` of an untyped function showed its index. */
    default: {
        char buffer[512];
        render_text(r, pyib_opaque_repr(value, tag, buffer, sizeof buffer));
        return;
    }
    }
}

/* Only ancestors represent recursion: a shared child appearing twice in a
 * container must still render twice. Frames live for one call, so releasing a
 * renderer never leaves stale ids in a global visited set. */
static void render_value(pyib_render *r, double value, int32_t tag, int32_t repr) {
    if (pyib_exception_pending()) return;
    const char *recursive = NULL;
    switch (tag) {
    case PYIB_TAG_LIST: recursive = "[...]"; break;
    case PYIB_TAG_TUPLE: recursive = "(...)"; break;
    case PYIB_TAG_DICT: recursive = "{...}"; break;
    case PYIB_TAG_SET: recursive = "{...}"; break;
    default:
        render_value_inner(r, value, tag, repr);
        return;
    }
    for (pyib_render_frame *frame = r->active; frame != NULL; frame = frame->previous) {
        if (frame->tag == tag && frame->value == value) {
            render_text(r, recursive);
            return;
        }
    }
    pyib_render_frame frame = {value, tag, r->active};
    r->active = &frame;
    render_value_inner(r, value, tag, repr);
    r->active = frame.previous;
}

static void print_buffered(double value, int32_t tag, int32_t repr);
void pyib_print_value(double value, int32_t tag, int32_t repr) {
    if (tag == PYIB_TAG_TUPLE || tag == PYIB_TAG_LIST || tag == PYIB_TAG_DICT ||
            tag == PYIB_TAG_SET || tag == PYIB_TAG_OBJECT) {
        print_buffered(value, tag, repr);
    } else render_value(&stdout_render, value, tag, repr);
}

/* ------------------------------------------------------- repr()'s sink */

/* A growable byte buffer. `pyib_str_new` copies, so this is an ordinary malloc
 * buffer rather than a pool block -- it never crosses the pool boundary. */
typedef struct {
    char *data;
    int32_t len;
    int32_t cap;
} repr_buffer;

static void repr_write(const char *data, int32_t len, void *ctx) {
    repr_buffer *buffer = (repr_buffer *)ctx;
    /* Nothing to copy -- and with no buffer yet, `memcpy` from NULL + 0 is
     * undefined even for zero bytes. */
    if (len <= 0) return;
    if (buffer->len + len > buffer->cap) {
        int32_t cap = buffer->cap == 0 ? 64 : buffer->cap * 2;
        while (cap < buffer->len + len) {
            cap *= 2;
        }
        char *grown = (char *)realloc(buffer->data, (size_t)cap);
        if (grown == NULL) {
            /* Same shape as a failed pool allocation: nothing sensible left
             * to do but stop. */
            abort();
        }
        buffer->data = grown;
        buffer->cap = cap;
    }
    memcpy(buffer->data + buffer->len, data, (size_t)len);
    buffer->len += len;
}

/* `repr(x)`, as a fresh string id. Renders with the same machinery as
 * `pyib_print_value`, into a buffer sink with element semantics -- which is
 * exactly what `pyib_print_value(x, tag, 1)` does to stdout, so the two
 * cannot drift. */
static void print_buffered(double value, int32_t tag, int32_t repr) {
    repr_buffer buffer = {NULL, 0, 0};
    pyib_render render = {repr_write, &buffer, NULL};
    render_value(&render, value, tag, repr);
    if (!pyib_exception_pending() && buffer.len) stdout_write(buffer.data, buffer.len, NULL);
    free(buffer.data);
}

double pyib_repr_of(double value, int32_t tag) {
    // Python returns a custom __repr__ result itself. Do not copy a borrowed
    // string or lose its identity; only structural container rendering needs
    // a new buffer. A missing tuple override has no user-code side effects.
    if (tag == PYIB_TAG_TUPLE) {
        double text = pyib_tuple_text_of(value);
        if (pyib_exception_pending()) return 0;
        if (text >= 0) return text;
    }
    repr_buffer buffer = {NULL, 0, 0};
    pyib_render render = {repr_write, &buffer, NULL};
    render_value(&render, value, tag, 1);
    if (pyib_exception_pending()) { free(buffer.data); return 0; }
    static const char empty = '\0';
    double id = pyib_str_new(buffer.len > 0 ? buffer.data : &empty, buffer.len);
    free(buffer.data);
    return id;
}

/* `str(v)` as `print(v)` renders it: what bytes, arrays and complex values
 * show for str(), where it differs from repr() or has no text of its own. */
double pyib_print_text_of(double value, int32_t tag) {
    repr_buffer buffer = {NULL, 0, 0};
    pyib_render render = {repr_write, &buffer, NULL};
    render_value(&render, value, tag, 0);
    if (pyib_exception_pending()) { free(buffer.data); return 0; }
    static const char empty = '\0';
    double id = pyib_str_new(buffer.len > 0 ? buffer.data : &empty, buffer.len);
    free(buffer.data);
    return id;
}

/* `str(member)` / f"{member}" on a member whose payload reached runtime. */
double pyib_enum_text_of(double value, int32_t repr) {
    repr_buffer buffer = {NULL, 0, 0};
    pyib_render render = {repr_write, &buffer, NULL};
    pyib_render_enum(&render, value, repr);
    static const char empty = '\0';
    double id = pyib_str_new(buffer.len > 0 ? buffer.data : &empty, buffer.len);
    free(buffer.data);
    return id;
}
