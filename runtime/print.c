/* The recursive value printer.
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
 */

#include "pyib_rt.h"

#include <stdio.h>

/* Strings are printed as a "%s" *argument* rather than as the format string, so
 * text containing '%' is safe. A string carrying an embedded NUL would truncate
 * here, which is what the emitted printer did too -- nothing in the supported
 * subset can build one. */
static void print_text(const char *text) {
    printf("%s", text);
}

/* One string. A bare print writes the bytes as they are; a repr() wraps them in
 * the quote CPython would pick and escapes what CPython escapes, so a list of
 * strings with control characters prints something that can be read back.
 *
 * Written with an explicit length rather than `printf("%s")`: a pyib string is
 * (pointer, length) with no terminator guarantee for its interior, and the
 * escaping loop has to visit every byte anyway. */
static void print_string_id(double id, int32_t repr) {
    const char *buffer = pyib_str_buffer(id);
    int32_t length = pyib_str_length(id);

    if (!repr) {
        fwrite(buffer, 1, (size_t)length, stdout);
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

    putchar(quote);
    for (int32_t i = 0; i < length; i++) {
        unsigned char c = (unsigned char)buffer[i];
        if (c == (unsigned char)quote) {
            putchar('\\');
            putchar(quote);
        } else if (c == '\\') {
            fputs("\\\\", stdout);
        } else if (c == '\n') {
            fputs("\\n", stdout);
        } else if (c == '\r') {
            fputs("\\r", stdout);
        } else if (c == '\t') {
            fputs("\\t", stdout);
        } else if (c < 0x20 || c == 0x7f) {
            /* Any other control byte, as \xNN. Bytes at or above 0x80 are UTF-8
             * continuation bytes of characters pyib stores whole, and pass
             * through as CPython passes printable non-ASCII. */
            printf("\\x%02x", c);
        } else {
            putchar(c);
        }
    }
    putchar(quote);
}

/* One container element. CPython renders elements with repr(), and passing 1
 * here is also what lets containers nest arbitrarily deep -- the recursion is
 * at runtime, so `[[1, 2]]` costs no extra code. */
static void print_element(double value, int32_t tag) {
    pyib_print_value(value, tag, 1);
}

static void print_sequence(double id_value, bool as_tuple) {
    int32_t id = pyib_list_index(id_value);
    int32_t length = pyib_list_lengths[id];
    const double *values = pyib_list_value_ptrs[id];
    const int32_t *tags = pyib_list_tag_ptrs[id];

    print_text(as_tuple ? "(" : "[");
    for (int32_t i = 0; i < length; i++) {
        if (i > 0) {
            print_text(", ");
        }
        print_element(values[i], tags[i]);
    }
    /* CPython renders a single-element tuple with a trailing comma: (1,) */
    if (as_tuple && length == 1) {
        print_text(",");
    }
    print_text(as_tuple ? ")" : "]");
}

static void print_dict(double id_value) {
    int32_t id = pyib_dict_index(id_value);
    int32_t length = pyib_dict_lengths[id];
    const double *keys = pyib_dict_key_values[id];
    const int32_t *key_tags = pyib_dict_key_tags[id];
    const double *values = pyib_dict_values[id];
    const int32_t *value_tags = pyib_dict_value_tags[id];

    print_text("{");
    for (int32_t i = 0; i < length; i++) {
        if (i > 0) {
            print_text(", ");
        }
        print_element(keys[i], key_tags[i]);
        print_text(": ");
        print_element(values[i], value_tags[i]);
    }
    print_text("}");
}

/* The class name for a code. Code 0 is unused and anything past the table is a
 * class this program does not know, both of which render as the root -- which
 * is what the emitted switch's default arm did. */
static void print_exception_name(int32_t code) {
    const char *name = "BaseException";
    if (code > 0 && code < pyib_exc_class_count) {
        name = pyib_exc_class_names[code];
    }
    print_text(name);
}

/* str() shows the message CPython would -- nothing for no arguments, the single
 * argument for one, the args tuple for several -- while repr(), which container
 * elements get, shows `ClassName(args...)`. */
static void print_exception(double id_value, int32_t repr) {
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
        print_exception_name(code);
        print_text("(");
        const double *values = pyib_list_value_ptrs[args_index];
        const int32_t *tags = pyib_list_tag_ptrs[args_index];
        for (int32_t i = 0; i < arg_count; i++) {
            if (i > 0) {
                print_text(", ");
            }
            print_element(values[i], tags[i]);
        }
        print_text(")");
        return;
    }

    if (arg_count > 1) {
        print_sequence(args, true);
        return;
    }
    /* The message was rendered when the instance was built, where the
     * argument's tag was most likely still known; only the id survives here. */
    print_string_id(message, 0);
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
    return pyib_str_new("<object>", 8);
}

void pyib_print_value(double value, int32_t tag, int32_t repr) {
    switch (tag) {
    /* An instance. The callback returns the id of an already-rendered string --
     * `__str__` produced the text, so it is printed as-is rather than quoted
     * the way a string *value* would be inside a container. */
    case PYIB_TAG_OBJECT:
        if (pyib_object_text != NULL) {
            print_string_id(pyib_object_text(value, repr), 0);
        } else {
            print_text("<object>");
        }
        return;

    case PYIB_TAG_INT: {
        char buffer[PYIB_NUMBER_BUFFER];
        pyib_format_int(buffer, value);
        print_text(buffer);
        return;
    }

    case PYIB_TAG_BOOL:
        print_text(value != 0.0 ? "True" : "False");
        return;

    case PYIB_TAG_NONE:
        print_text("None");
        return;

    /* `print(Path("/a"))` shows `/a`, but inside a container CPython uses
     * repr: `[PosixPath('/a')]`. The payload is a string id either way, so the
     * wrapper goes around the ordinary string printer, which already quotes. */
    case PYIB_TAG_PATH:
        if (repr) {
            print_text("PosixPath(");
        }
        print_string_id(value, repr);
        if (repr) {
            print_text(")");
        }
        return;

    case PYIB_TAG_LIST:
        print_sequence(value, false);
        return;

    case PYIB_TAG_TUPLE:
        print_sequence(value, true);
        return;

    case PYIB_TAG_DICT:
        print_dict(value);
        return;

    case PYIB_TAG_EXCEPTION:
        print_exception(value, repr);
        return;

    case PYIB_TAG_STRING:
        print_string_id(value, repr);
        return;

    /* Objects, generators, ranges, files, classes: no rendering of their own,
     * so they fall through to the number format on their payload. Inherited
     * from the emitted printer, which had no arm for them either. */
    default: {
        char buffer[PYIB_NUMBER_BUFFER];
        pyib_format_number(buffer, value);
        print_text(buffer);
        return;
    }
    }
}
