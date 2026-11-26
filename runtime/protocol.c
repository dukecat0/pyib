/* The dynamic value protocol: one entry per operation, total over every tag.
 *
 * The compiler specialises an operation when it knows a value's type. When it
 * does not, it calls here instead of growing its own tag switch -- and every
 * entry here handles every tag: the kinds the operation supports, and a
 * CPython-worded TypeError for the rest. A tag nothing anticipated is the
 * error branch, never "read it as a list", which is how `len(None)` used to
 * answer 2 (tests/fuzz_type_matrix.py finds those).
 *
 * Errors travel the way `pyib_json_loads`'s do: a negative status (-1
 * ValueError, -2 TypeError, -3 IndexError, -4 KeyError) and the message's
 * str id, raised at the call site by `emit_protocol_status`. User objects
 * whose protocol is a dunder (`__len__`, `__iter__`) are the compiler's
 * business and never reach here; one without the dunder does, and is a
 * TypeError naming its class.
 */

#include "pyib_rt.h"
#include "arrays.h"

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <math.h>

/* ----------------------------------------------------------- class names */

/* Each user class's module and qualified name, by class index, registered by
 * the generated module at start-up. CPython's messages and reprs name the
 * class; without this pyib could only say "object". */
static const char **class_modules;
static const char **class_names;
static int32_t class_capacity;

void pyib_register_class_name(int32_t index, const char *module, const char *qualname) {
    if (index < 0) return;
    if (index >= class_capacity) {
        int32_t capacity = class_capacity ? class_capacity : 16;
        while (capacity <= index) capacity *= 2;
        const char **modules = realloc(class_modules, (size_t)capacity * sizeof *modules);
        const char **names = realloc(class_names, (size_t)capacity * sizeof *names);
        if (!modules || !names) { fprintf(stderr, "pyib: out of memory registering classes\n"); exit(1); }
        for (int32_t i = class_capacity; i < capacity; i++) modules[i] = names[i] = NULL;
        class_modules = modules;
        class_names = names;
        class_capacity = capacity;
    }
    class_modules[index] = module;
    class_names[index] = qualname;
}

static int32_t object_class(double value) {
    double index = pyib_instance_class(value, PYIB_TAG_OBJECT);
    return index >= 0 && index < class_capacity ? (int32_t)index : -1;
}

static const char *numpy_scalar_name(double value);

/* `type(v).__name__`, as CPython's messages spell it. */
const char *pyib_type_name(double value, int32_t tag) {
    switch (tag) {
    case PYIB_TAG_INT: case PYIB_TAG_BIGINT: return "int";
    case PYIB_TAG_FLOAT: return "float";
    case PYIB_TAG_BOOL: return "bool";
    case PYIB_TAG_NONE: return "NoneType";
    case PYIB_TAG_STRING: return "str";
    case PYIB_TAG_LIST: return "list";
    case PYIB_TAG_TUPLE: return "tuple";
    case PYIB_TAG_DICT: {
        const char *name = pyib_builtin_type_name(pyib_dict_class(value));
        return name ? name : "dict";
    }
    case PYIB_TAG_SET: return pyib_set_is_frozen(value) ? "frozenset" : "set";
    case PYIB_TAG_BYTES: return "bytes";
    case PYIB_TAG_RANGE: return "range";
    case PYIB_TAG_PATH: return "PosixPath";
    case PYIB_TAG_ARRAY: return pyib_array_is_scalar(value) ? numpy_scalar_name(value) : "numpy.ndarray";
    case PYIB_TAG_GENERATOR: return "generator";
    case PYIB_TAG_FUNCTION: case PYIB_TAG_CLOSURE: return "function";
    case PYIB_TAG_CLASS: return "type";
    case PYIB_TAG_COMPLEX: return "complex";
    case PYIB_TAG_OBJECT: {
        int32_t index = object_class(value);
        return index >= 0 && class_names[index] ? class_names[index] : "object";
    }
    default: return "object";
    }
}

/* `repr(obj)` of an instance whose class defines neither `__repr__` nor
 * `__str__`: CPython's `<module.Name object at 0x...>`. The address is the
 * object's id, which is as unique as CPython's while it lives. */
double pyib_object_default_repr(double value) {
    int32_t index = object_class(value);
    char text[256];
    unsigned long long address = 0x7f0000000000ULL + (unsigned long long)value * 16ULL;
    if (index >= 0 && class_names[index]) {
        snprintf(text, sizeof text, "<%s.%s object at 0x%llx>", class_modules[index] ? class_modules[index] : "__main__",
                 class_names[index], address);
    } else {
        snprintf(text, sizeof text, "<object object at 0x%llx>", address);
    }
    return pyib_str_new(text, (int32_t)strlen(text));
}

/* ---------------------------------------------------------------- errors */

static void fail(int32_t *status, double *message, int32_t kind, const char *text) {
    *status = kind;
    *message = pyib_str_new(text, (int32_t)strlen(text));
}

static void fail_type(int32_t *status, double *message, const char *format, double value, int32_t tag) {
    char text[256];
    snprintf(text, sizeof text, format, pyib_type_name(value, tag));
    fail(status, message, -2, text);
}

/* ------------------------------------------------------------------- len */

/* `len(v)`. */
double pyib_value_len(double value, int32_t tag, int32_t *status, double *message) {
    *status = 0;
    switch (tag) {
    case PYIB_TAG_STRING: return (double)pyib_str_char_count(value);
    case PYIB_TAG_LIST: case PYIB_TAG_TUPLE: case PYIB_TAG_BYTES:
        return (double)pyib_list_lengths[pyib_list_index(value)];
    case PYIB_TAG_DICT: return (double)pyib_dict_lengths[pyib_dict_index(value)];
    case PYIB_TAG_SET: return (double)pyib_set_length(value);
    case PYIB_TAG_RANGE: return pyib_range_length(value);
    case PYIB_TAG_ARRAY:
        if (pyib_array_is_scalar(value)) {
            fail_type(status, message, "object of type '%s' has no len()", value, tag);
            return 0;
        }
        if (pyib_array_ndim(value) == 0) {
            fail(status, message, -2, "len() of unsized object");
            return 0;
        }
        return pyib_array_shape_at(value, 0);
    default:
        fail_type(status, message, "object of type '%s' has no len()", value, tag);
        return 0;
    }
}

/* ------------------------------------------------------------- iteration */

/* The elements `for x in v` visits, as a fresh list: what every loop and
 * every consumer of an iterable (`list`, `sum`, `sorted`, ...) reads. A
 * generator is drained by emitted code before reaching here, and an object
 * with `__iter__` is the compiler's; anything else that is not iterable is
 * CPython's TypeError. */
double pyib_value_iter_list(double value, int32_t tag, int32_t *status, double *message) {
    *status = 0;
    switch (tag) {
    /* A list is walked where it lies, as the counted loop always has. */
    case PYIB_TAG_LIST:
        return value;
    case PYIB_TAG_TUPLE: case PYIB_TAG_BYTES: case PYIB_TAG_SET:
    case PYIB_TAG_RANGE: case PYIB_TAG_DICT: case PYIB_TAG_STRING: case PYIB_TAG_ENUM:
        return pyib_iterable_to_list(value, tag);
    case PYIB_TAG_CLASS:
        return pyib_iterable_to_list(value, tag);
    case PYIB_TAG_ARRAY:
        if (pyib_array_ndim(value) == 0) {
            fail(status, message, -2, "iteration over a 0-d array");
            return pyib_list_new();
        }
        return pyib_iterable_to_list(value, tag);
    default:
        fail_type(status, message, "'%s' object is not iterable", value, tag);
        return pyib_list_new();
    }
}

/* The same walk as a list the caller may keep: a list is copied, so user code
 * running during the walk (`map`, a `key=`) cannot move the block it reads. */
double pyib_value_iter_copy(double value, int32_t tag, int32_t *status, double *message) {
    if (tag == PYIB_TAG_LIST) {
        *status = 0;
        return pyib_iterable_to_list(value, tag);
    }
    return pyib_value_iter_list(value, tag, status, message);
}

/* ------------------------------------------------------------------- sum */

/* Whether `sum(items)` can add every element: numbers and arrays can, and
 * the first that cannot is CPython's TypeError naming the running total's
 * type and the element's. The adding itself is `pyib_list_sum`'s. */
double pyib_value_sum_check(double items, int32_t tag, int32_t *status, double *message) {
    *status = 0;
    if (tag != PYIB_TAG_LIST) return 0;
    int32_t list = pyib_list_index(items);
    int32_t length = pyib_list_lengths[list];
    const char *total = "int";
    for (int32_t i = 0; i < length; i++) {
        int32_t item_tag = pyib_list_tag_ptrs[list][i];
        double item = pyib_list_value_ptrs[list][i];
        switch (item_tag) {
        case PYIB_TAG_INT: case PYIB_TAG_BOOL: case PYIB_TAG_BIGINT:
            break;
        case PYIB_TAG_FLOAT:
            total = "float";
            break;
        case PYIB_TAG_ARRAY: case PYIB_TAG_COMPLEX:
            return 0; /* NumPy's and complex's own rules take over from here */
        default: {
            char text[200];
            snprintf(text, sizeof text, "unsupported operand type(s) for +: '%s' and '%s'", total,
                     pyib_type_name(item, item_tag));
            fail(status, message, -2, text);
            return 0;
        }
        }
    }
    return 0;
}

/* -------------------------------------------------------------- ordering */

/* Which values `<` can compare with each other: numbers (NumPy scalars
 * included), str, bytes, list, tuple, paths -- each only with its own kind. */
static int order_group(int32_t tag) {
    switch (tag) {
    case PYIB_TAG_INT: case PYIB_TAG_BOOL: case PYIB_TAG_FLOAT: case PYIB_TAG_BIGINT:
    case PYIB_TAG_ARRAY: return 1;
    case PYIB_TAG_STRING: return 2;
    case PYIB_TAG_BYTES: return 3;
    case PYIB_TAG_LIST: return 4;
    case PYIB_TAG_TUPLE: return 5;
    case PYIB_TAG_PATH: return 6;
    default: return 0;
    }
}

/* Whether every pair `min`, `max` or `sorted` would compare can be ordered:
 * CPython's TypeError for two kinds `<` does not relate (or one it does not
 * relate at all, like None), and NumPy's ValueError for an array of more
 * than one element, whose comparison has no single truth value. The
 * ordering itself is `pyib_value_cmp`'s. */
double pyib_value_order_check(double items, int32_t tag, int32_t *status, double *message) {
    *status = 0;
    if (tag != PYIB_TAG_LIST) return 0;
    int32_t list = pyib_list_index(items);
    int32_t length = pyib_list_lengths[list];
    int group = -1;
    double first = 0;
    int32_t first_tag = PYIB_TAG_NONE;
    for (int32_t i = 0; i < length; i++) {
        int32_t item_tag = pyib_list_tag_ptrs[list][i];
        double item = pyib_list_value_ptrs[list][i];
        if (item_tag == PYIB_TAG_ARRAY && pyib_array_size(item) != 1 && length > 1) {
            fail(status, message, -1, "The truth value of an array with more than one element is "
                                      "ambiguous. Use a.any() or a.all()");
            return 0;
        }
        int here = order_group(item_tag);
        if (i == 0) {
            group = here;
            first = item;
            first_tag = item_tag;
            if (here == 0 && length > 1) {
                char text[200];
                snprintf(text, sizeof text, "'<' not supported between instances of '%s' and '%s'",
                         pyib_type_name(pyib_list_value_ptrs[list][1], pyib_list_tag_ptrs[list][1]),
                         pyib_type_name(item, item_tag));
                fail(status, message, -2, text);
                return 0;
            }
            continue;
        }
        if (here == 0 || here != group) {
            char text[200];
            snprintf(text, sizeof text, "'<' not supported between instances of '%s' and '%s'",
                     pyib_type_name(item, item_tag), pyib_type_name(first, first_tag));
            fail(status, message, -2, text);
            return 0;
        }
    }
    return 0;
}

/* `min(items)`/`max(items)`: ordered, and not empty. */
static double extreme_check(double items, int32_t tag, int32_t *status, double *message, const char *name) {
    if (tag == PYIB_TAG_LIST && pyib_list_lengths[pyib_list_index(items)] == 0) {
        char text[64];
        snprintf(text, sizeof text, "%s() iterable argument is empty", name);
        fail(status, message, -1, text);
        return 0;
    }
    return pyib_value_order_check(items, tag, status, message);
}
double pyib_value_min_check(double items, int32_t tag, int32_t *status, double *message) {
    return extreme_check(items, tag, status, message, "min");
}
double pyib_value_max_check(double items, int32_t tag, int32_t *status, double *message) {
    return extreme_check(items, tag, status, message, "max");
}

/* ------------------------------------------------------------- subscript */

/* `v[i]` for the kinds the emitted fast paths (list, tuple, bytes, str, dict,
 * array) do not cover: a range computes its element, and everything else is
 * CPython's TypeError. pyib has no `__getitem__`, so an object lands here
 * too. The result's tag is written to `*out_tag`. */
double pyib_value_getitem(double value, int32_t tag, double index, int32_t index_tag,
                          int32_t *out_tag, int32_t *status, double *message) {
    *status = 0;
    *out_tag = PYIB_TAG_NONE;
    if (tag == PYIB_TAG_RANGE) {
        if (index_tag != PYIB_TAG_INT && index_tag != PYIB_TAG_BOOL) {
            fail_type(status, message, "range indices must be integers or slices, not %s",
                      index, index_tag);
            return 0;
        }
        double length = pyib_range_length(value);
        double position = index < 0 ? index + length : index;
        if (position < 0 || position >= length) {
            fail(status, message, -3, "range object index out of range");
            return 0;
        }
        int32_t id = pyib_range_index(value);
        *out_tag = PYIB_TAG_INT;
        return pyib_range_starts[id] + position * pyib_range_steps[id];
    }
    fail_type(status, message, "'%s' object is not subscriptable", value, tag);
    return 0;
}

/* CPython's `slice.indices(length)` for a positive or negative step. */
static void slice_bounds(double length, double start, int32_t start_none, double end,
                         int32_t end_none, double step, double *lo, double *hi) {
    if (step > 0) {
        *lo = start_none ? 0 : (start < 0 ? fmax(start + length, 0) : fmin(start, length));
        *hi = end_none ? length : (end < 0 ? fmax(end + length, 0) : fmin(end, length));
    } else {
        *lo = start_none ? length - 1 : (start < 0 ? fmax(start + length, -1) : fmin(start, length - 1));
        *hi = end_none ? -1 : (end < 0 ? fmax(end + length, -1) : fmin(end, length - 1));
    }
}

/* `v[a:b:c]` for the kinds without an emitted slice: a range slices to a
 * range, a dict's key lookup fails on the slice, and the rest are not
 * subscriptable. */
double pyib_value_getslice(double value, int32_t tag, double start, int32_t start_none,
                           double end, int32_t end_none, double step, int32_t step_none,
                           int32_t *out_tag, int32_t *status, double *message) {
    *status = 0;
    *out_tag = PYIB_TAG_NONE;
    if (tag == PYIB_TAG_RANGE) {
        double by = step_none ? 1 : step;
        if (by == 0) {
            fail(status, message, -1, "slice step cannot be zero");
            return 0;
        }
        double lo, hi;
        slice_bounds(pyib_range_length(value), start, start_none, end, end_none, by, &lo, &hi);
        int32_t id = pyib_range_index(value);
        double first = pyib_range_starts[id], stride = pyib_range_steps[id];
        *out_tag = PYIB_TAG_RANGE;
        return pyib_range_new(first + lo * stride, first + hi * stride, stride * by);
    }
    if (tag == PYIB_TAG_DICT) {
        /* The slice is the key. A Counter reads a missing key as 0; a
         * defaultdict would store a slice key, which pyib cannot hold, so it
         * fails like a plain dict (tests/fuzz_type_matrix.py KNOWN). */
        if (pyib_dict_class(value) == PYIB_TYPE_COUNTER) {
            *out_tag = PYIB_TAG_INT;
            return 0;
        }
        char text[128];
        char a[32], b[32], c[32];
        snprintf(a, sizeof a, start_none ? "None" : "%.17g", start);
        snprintf(b, sizeof b, end_none ? "None" : "%.17g", end);
        snprintf(c, sizeof c, step_none ? "None" : "%.17g", step);
        snprintf(text, sizeof text, "slice(%s, %s, %s)", a, b, c);
        fail(status, message, -4, text);
        return 0;
    }
    fail_type(status, message, "'%s' object is not subscriptable", value, tag);
    return 0;
}

/* ------------------------------------------------------------ membership */

/* The TypeErrors of `needle in container` that the emitted membership tests
 * cannot see: a str container wants a str needle, bytes wants bytes or an
 * int, and a kind that is not a container at all is not iterable. Returns 0;
 * the test itself is the emitter's. */
double pyib_value_contains_check(double container, int32_t tag, double needle, int32_t needle_tag,
                                 int32_t *out_tag, int32_t *status, double *message) {
    *status = 0;
    *out_tag = PYIB_TAG_BOOL;
    switch (tag) {
    case PYIB_TAG_STRING:
        if (needle_tag != PYIB_TAG_STRING)
            fail_type(status, message, "'in <string>' requires string as left operand, not %s",
                      needle, needle_tag);
        return 0;
    case PYIB_TAG_BYTES:
        if (needle_tag != PYIB_TAG_BYTES && needle_tag != PYIB_TAG_INT && needle_tag != PYIB_TAG_BOOL)
            fail_type(status, message, "a bytes-like object is required, not '%s'", needle, needle_tag);
        return 0;
    case PYIB_TAG_NONE: case PYIB_TAG_INT: case PYIB_TAG_FLOAT: case PYIB_TAG_BOOL:
    case PYIB_TAG_BIGINT: case PYIB_TAG_COMPLEX: case PYIB_TAG_OBJECT:
        fail_type(status, message, "argument of type '%s' is not iterable", container, tag);
        return 0;
    default:
        return 0;
    }
}

/* ------------------------------------------------------- bytes arithmetic */

static const char *const operator_symbols[] = {
    "+", "-", "*", "/", "//", "%", "**", "<<", ">>", "&", "|", "^", "@",
};

/* `a <op> b` that no emitted arithmetic handles: bytes `+` concatenates and
 * `*` repeats, two Counters add or subtract, and everything else is CPython's
 * TypeError -- `None + None`, `{} * 2`, `range(3) + range(3)`. */
double pyib_value_binary_fallback(double lhs, int32_t lhs_tag, double rhs, int32_t rhs_tag,
                               int32_t op, int32_t *out_tag, int32_t *status, double *message) {
    *status = 0;
    double counted = pyib_counter_binary(lhs, lhs_tag, rhs, rhs_tag, op == 0 ? 0 : op == 1 ? 1 : 2);
    if (counted >= 0) { *out_tag = PYIB_TAG_DICT; return counted; }
    *out_tag = PYIB_TAG_BYTES;
    int lhs_int = lhs_tag == PYIB_TAG_INT || lhs_tag == PYIB_TAG_BOOL;
    int rhs_int = rhs_tag == PYIB_TAG_INT || rhs_tag == PYIB_TAG_BOOL;
    if (op == 0 && lhs_tag == PYIB_TAG_BYTES && rhs_tag == PYIB_TAG_BYTES)
        return pyib_list_concat(lhs, rhs);
    if (op == 2 && lhs_tag == PYIB_TAG_BYTES && rhs_int) return pyib_list_repeat(lhs, (int32_t)rhs);
    if (op == 2 && rhs_tag == PYIB_TAG_BYTES && lhs_int) return pyib_list_repeat(rhs, (int32_t)lhs);
    char text[256];
    if (op == 0 && lhs_tag == PYIB_TAG_BYTES) {
        snprintf(text, sizeof text, "can't concat %s to bytes", pyib_type_name(rhs, rhs_tag));
    } else if (op == 0 && (lhs_tag == PYIB_TAG_LIST || lhs_tag == PYIB_TAG_TUPLE)) {
        snprintf(text, sizeof text, "can only concatenate %s (not \"%s\") to %s",
                 pyib_type_name(lhs, lhs_tag), pyib_type_name(rhs, rhs_tag), pyib_type_name(lhs, lhs_tag));
    } else if (op == 0 && lhs_tag == PYIB_TAG_STRING) {
        snprintf(text, sizeof text, "can only concatenate str (not \"%s\") to str",
                 pyib_type_name(rhs, rhs_tag));
    } else if (op == 2 && (lhs_tag == PYIB_TAG_BYTES || rhs_tag == PYIB_TAG_BYTES)) {
        double other = lhs_tag == PYIB_TAG_BYTES ? rhs : lhs;
        int32_t other_tag = lhs_tag == PYIB_TAG_BYTES ? rhs_tag : lhs_tag;
        snprintf(text, sizeof text, "can't multiply sequence by non-int of type '%s'",
                 pyib_type_name(other, other_tag));
    } else {
        const char *symbol = op >= 0 && op < (int32_t)(sizeof operator_symbols / sizeof *operator_symbols)
                                 ? operator_symbols[op] : "?";
        snprintf(text, sizeof text, "unsupported operand type(s) for %s: '%s' and '%s'", symbol,
                 pyib_type_name(lhs, lhs_tag), pyib_type_name(rhs, rhs_tag));
    }
    *out_tag = PYIB_TAG_NONE;
    fail(status, message, -2, text);
    return 0;
}

/* ----------------------------------------------------------- class repr */

/* What `<class '...'>` shows: `int`, `numpy.ndarray`, `__main__.Point`. */
const char *pyib_class_display_name(double class_payload, char *buffer, size_t size) {
    const char *builtin = pyib_builtin_type_name(class_payload);
    if (builtin) {
        switch ((int32_t)class_payload) {
        case PYIB_TYPE_NDARRAY: return "numpy.ndarray";
        case PYIB_TYPE_DEFAULTDICT: return "collections.defaultdict";
        case PYIB_TYPE_COUNTER: return "collections.Counter";
        case PYIB_TYPE_ORDEREDDICT: return "collections.OrderedDict";
        }
        return builtin;
    }
    int32_t index = (int32_t)class_payload;
    if (index >= 0 && index < class_capacity && class_names[index]) {
        snprintf(buffer, size, "%s.%s", class_modules[index], class_names[index]);
        return buffer;
    }
    return "object";
}

/* `tuple(v)`: an exact tuple is itself, any other iterable a fresh tuple of
 * its elements, and anything else CPython's TypeError. */
double pyib_value_tuple_of(double value, int32_t tag, int32_t *status, double *message) {
    *status = 0;
    if (tag == PYIB_TAG_TUPLE && pyib_tuple_type_id(value) < 0) return value;
    double items = pyib_value_iter_copy(value, tag, status, message);
    if (*status != 0) return 0;
    return pyib_tuple_finish(items);
}

/* NumPy's scalar type names, for the TypeError iterating a scalar raises. */
static const char *numpy_scalar_name(double value) {
    switch (pyib_array_dtype(value)) {
    case PYIB_DTYPE_F64: return "numpy.float64";
    case PYIB_DTYPE_F32: return "numpy.float32";
    case PYIB_DTYPE_F16: return "numpy.float16";
    case PYIB_DTYPE_I64: return "numpy.int64";
    case PYIB_DTYPE_I8: return "numpy.int8";
    case PYIB_DTYPE_BOOL: return "numpy.bool";
    default: return "numpy.generic";
    }
}

/* `needle in container` for the kinds with no emitted test: a range answers
 * arithmetically (a float matches when it equals a member, as iteration
 * would find it), an array is `(a == needle).any()` for a number and False
 * for anything that is not one, and a NumPy scalar is not iterable. */
double pyib_value_contains(double container, int32_t tag, double needle, int32_t needle_tag,
                           int32_t *out_tag, int32_t *status, double *message) {
    *status = 0;
    *out_tag = PYIB_TAG_BOOL;
    if (needle_tag == PYIB_TAG_ARRAY && pyib_array_is_scalar(needle)) {
        needle = pyib_array_scalar_value(needle);
        needle_tag = PYIB_TAG_FLOAT;
    }
    bool number = needle_tag == PYIB_TAG_INT || needle_tag == PYIB_TAG_FLOAT ||
                  needle_tag == PYIB_TAG_BOOL;
    if (tag == PYIB_TAG_RANGE) {
        if (!number || needle != floor(needle)) return 0;
        int32_t id = pyib_range_index(container);
        double start = pyib_range_starts[id], end = pyib_range_ends[id], step = pyib_range_steps[id];
        bool inside = step > 0 ? (needle >= start && needle < end) : (needle <= start && needle > end);
        return inside && fmod(needle - start, step) == 0 ? 1 : 0;
    }
    if (tag == PYIB_TAG_ARRAY) {
        if (pyib_array_is_scalar(container)) {
            char text[128];
            snprintf(text, sizeof text, "argument of type '%s' is not iterable", numpy_scalar_name(container));
            fail(status, message, -2, text);
            return 0;
        }
        if (!number) return 0;
        double size = pyib_array_size(container);
        for (double i = 0; i < size; i++) {
            if (pyib_array_get(container, i) == needle) return 1;
        }
        return 0;
    }
    fail_type(status, message, "argument of type '%s' is not iterable", container, tag);
    return 0;
}

/* `sep.join(items)` needs every item to be a str; otherwise CPython's
 * TypeError naming the first one that is not. `items` is a list. */
double pyib_value_join_check(double items, int32_t tag, int32_t *status, double *message) {
    *status = 0;
    (void)tag;
    int32_t list = pyib_list_index(items);
    for (int32_t i = 0; i < pyib_list_lengths[list]; i++) {
        int32_t item_tag = pyib_list_tag_ptrs[list][i];
        if (item_tag == PYIB_TAG_STRING) continue;
        char text[160];
        snprintf(text, sizeof text, "sequence item %d: expected str instance, %s found", i,
                 pyib_type_name(pyib_list_value_ptrs[list][i], item_tag));
        fail(status, message, -2, text);
        return 0;
    }
    return items;
}
