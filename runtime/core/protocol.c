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
#include "builtin_attrs.h"
#include "sync.h"
#include "vm_table.h"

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
static const char **class_docs;
static int32_t class_capacity;

static void ensure_class_capacity(int32_t index) {
    if (index < class_capacity) return;
    int32_t capacity = class_capacity ? class_capacity : 16;
    while (capacity <= index) capacity *= 2;
    const char **modules = realloc(class_modules, (size_t)capacity * sizeof *modules);
    const char **names = realloc(class_names, (size_t)capacity * sizeof *names);
    const char **docs = realloc(class_docs, (size_t)capacity * sizeof *docs);
    if (!modules || !names || !docs) { fprintf(stderr, "pyib: out of memory registering classes\n"); exit(1); }
    for (int32_t i = class_capacity; i < capacity; i++) modules[i] = names[i] = docs[i] = NULL;
    class_modules = modules;
    class_names = names;
    class_docs = docs;
    class_capacity = capacity;
}

void pyib_register_class_name(int32_t index, const char *module, const char *qualname) {
    if (index < 0) return;
    ensure_class_capacity(index);
    class_modules[index] = module;
    class_names[index] = qualname;
}

void pyib_register_class_doc(int32_t index, const char *doc) {
    if (index < 0) return;
    ensure_class_capacity(index);
    class_docs[index] = doc;
}

static int32_t object_class(double value) {
    double index = pyib_instance_class(value, PYIB_TAG_OBJECT);
    return index >= 0 && index < class_capacity ? (int32_t)index : -1;
}

static const char *simple_tail(const char *qualname) {
    if (!qualname) return "";
    const char *dot = strrchr(qualname, '.');
    return dot ? dot + 1 : qualname;
}

double pyib_class_meta_attr(double value, int32_t tag, int32_t attr, int32_t *out_tag) {
    *out_tag = PYIB_TAG_NONE;
    if (tag == PYIB_TAG_EXC_CLASS) {
        int32_t code = (int32_t)value;
        const char *text = NULL;
        if (attr == 0 || attr == 1) {
            text = code > 0 && code < pyib_exc_class_count ? pyib_exc_class_names[code] : "BaseException";
        } else if (attr == 2) {
            text = "builtins";
        }
        if (text) {
            *out_tag = PYIB_TAG_STRING;
            return pyib_str_new(text, (int32_t)strlen(text));
        }
        return 0.0;
    }
    int32_t cid = -1;
    if (tag == PYIB_TAG_CLASS) {
        cid = (int32_t)value;
    } else if (tag == PYIB_TAG_OBJECT) {
        cid = object_class(value);
    }
    if (cid >= PYIB_BUILTIN_TYPE_BASE) {
        if (attr == 3) return 0.0;
        *out_tag = PYIB_TAG_STRING;
        return pyib_builtin_type_attr((double)cid, attr);
    }
    if (cid >= 0 && cid < class_capacity && class_names[cid]) {
        const char *text = NULL;
        if (attr == 0) text = simple_tail(class_names[cid]);
        else if (attr == 1) text = class_names[cid];
        else if (attr == 2) text = class_modules[cid] ? class_modules[cid] : "__main__";
        else if (attr == 3) text = class_docs[cid];
        if (text) {
            *out_tag = PYIB_TAG_STRING;
            return pyib_str_new(text, (int32_t)strlen(text));
        }
    }
    return 0.0;
}

static const char *numpy_scalar_name(double value);
/* A dict subclass instance's dict (`$base`), or NaN; defined with the
 * attribute registry below. Every entry here that takes a dict takes one. */
double pyib_dict_base(double value, int32_t tag);
double pyib_builtin_base(double value, int32_t tag, int32_t *base_tag);

/* `type(v).__name__`, as CPython's messages spell it. */
const char *pyib_type_name(double value, int32_t tag) {
    switch (tag) {
    case PYIB_TAG_INT: case PYIB_TAG_BIGINT: return "int";
    case PYIB_TAG_FLOAT: return "float";
    case PYIB_TAG_BOOL: return "bool";
    case PYIB_TAG_NONE: return "NoneType";
    case PYIB_TAG_NOTIMPLEMENTED: return "NotImplementedType";
    case PYIB_TAG_STRING: return "str";
    case PYIB_TAG_LIST: return "list";
    case PYIB_TAG_TUPLE: return "tuple";
    case PYIB_TAG_DICT: {
        const char *name = pyib_builtin_type_name(pyib_dict_class(value));
        return name ? name : "dict";
    }
    case PYIB_TAG_SET: return pyib_set_is_frozen(value) ? "frozenset" : "set";
    case PYIB_TAG_BYTES: return "bytes";
    case PYIB_TAG_BYTEARRAY: return "bytearray";
    case PYIB_TAG_MEMORYVIEW: return "memoryview";
    case PYIB_TAG_MODULE: return "module";
    case PYIB_TAG_RANGE: return "range";
    case PYIB_TAG_PATH: return "PosixPath";
    case PYIB_TAG_ARRAY: return pyib_array_is_scalar(value) ? numpy_scalar_name(value) : "numpy.ndarray";
    case PYIB_TAG_GENERATOR: return "generator";
    case PYIB_TAG_FUNCTION: case PYIB_TAG_CLOSURE: return "function";
    case PYIB_TAG_CLASS: case PYIB_TAG_EXC_CLASS: return "type";
    case PYIB_TAG_SLICE: return "slice";
    case PYIB_TAG_FILE: case PYIB_TAG_WFILE: return "_io.TextIOWrapper";
    case PYIB_TAG_PATTERN: return "re.Pattern";
    case PYIB_TAG_MATCH: return "re.Match";
    case PYIB_TAG_EXCEPTION: {
        int32_t code = pyib_exc_codes[pyib_exc_index(value)];
        return code > 0 && code < pyib_exc_class_count ? pyib_exc_class_names[code] : "BaseException";
    }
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
    /* A dict subclass without `__repr__` shows as its dict, as in CPython. */
    int32_t base_tag = 0;
    double base = pyib_builtin_base(value, PYIB_TAG_OBJECT, &base_tag);
    int32_t index = object_class(value);
    /* An OrderedDict subclass shows as `Name({...})`, or `Name()` when empty. */
    if (!isnan(base) && base_tag == PYIB_TAG_DICT && pyib_dict_kind(base) >= 1 && index >= 0 && class_names[index]) {
        char text[256];
        int32_t base_kind = pyib_dict_kind(base);
        if (base_kind != 2 && pyib_dict_lengths[pyib_dict_index(base)] == 0) {
            snprintf(text, sizeof text, "%s()", class_names[index]);
            return pyib_str_new(text, (int32_t)strlen(text));
        }
        /* The row's own repr is `OrderedDict({...})`; the class name takes
         * the place of `OrderedDict`. */
        double inner = pyib_repr_of(base, base_tag);
        const char *text_of = pyib_str_buffer(inner);
        int32_t inner_length = pyib_str_length(inner);
        /* The row's own repr names its kind (`OrderedDict(...)`,
         * `Counter(...)`, `defaultdict(...)`); the class name replaces it. */
        const char *prefix = base_kind == 3 ? "Counter" : base_kind == 2 ? "defaultdict" : "OrderedDict";
        int32_t prefix_length = (int32_t)strlen(prefix);
        int32_t skip = inner_length > prefix_length
            && memcmp(text_of, prefix, (size_t)prefix_length) == 0 ? prefix_length : -1;
        int32_t name_length = (int32_t)strlen(class_names[index]);
        int32_t body_length = skip >= 0 ? inner_length - skip : inner_length + 2;
        char *buffer = malloc((size_t)name_length + (size_t)body_length + 1);
        if (!buffer) { fputs("pyib: out of memory in repr\n", stderr); exit(1); }
        memcpy(buffer, class_names[index], (size_t)name_length);
        if (skip >= 0) {
            memcpy(buffer + name_length, text_of + skip, (size_t)body_length);
        } else {
            buffer[name_length] = '(';
            memcpy(buffer + name_length + 1, text_of, (size_t)inner_length);
            buffer[name_length + 1 + inner_length] = ')';
        }
        double out = pyib_str_new(buffer, name_length + body_length);
        free(buffer);
        return out;
    }
    if (!isnan(base)) return pyib_repr_of(base, base_tag);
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

/* ------------------------------------------------------- callable names */

/* The qualified names of functions (by the compile-time index a function or
 * closure value carries), of generator functions (by the generator `kind`),
 * and of user exception classes (by class code), registered at start-up like
 * the class names above. A value of these kinds has no text of its own, and
 * without the names `repr` had nothing to print but the payload as a number. */
typedef struct { const char **names; int32_t capacity; } name_table;
static name_table callable_tables[3];

void pyib_register_callable_name(int32_t table, int32_t index, const char *qualname) {
    if (table < 0 || table > 2 || index < 0) return;
    name_table *names = &callable_tables[table];
    if (index >= names->capacity) {
        int32_t capacity = names->capacity ? names->capacity : 16;
        while (capacity <= index) capacity *= 2;
        const char **grown = realloc(names->names, (size_t)capacity * sizeof *grown);
        if (!grown) { fprintf(stderr, "pyib: out of memory registering names\n"); exit(1); }
        for (int32_t i = names->capacity; i < capacity; i++) grown[i] = NULL;
        names->names = grown;
        names->capacity = capacity;
    }
    names->names[index] = qualname;
}

static const char *callable_name(int32_t table, int32_t index) {
    const name_table *names = &callable_tables[table];
    return index >= 0 && index < names->capacity ? names->names[index] : NULL;
}

typedef struct {
    const char *module;
    const char *name;
    const char *qualname;
    const char *doc;
} PyibCallableMeta;

static PyibCallableMeta *callable_meta = NULL;
static int32_t callable_meta_cap = 0;

void pyib_register_callable_meta(int32_t index, const char *module, const char *name,
                                 const char *qualname, const char *doc) {
    if (index < 0) return;
    if (index >= callable_meta_cap) {
        int32_t capacity = callable_meta_cap ? callable_meta_cap : 16;
        while (capacity <= index) capacity *= 2;
        PyibCallableMeta *grown = realloc(callable_meta, (size_t)capacity * sizeof *grown);
        if (!grown) { fprintf(stderr, "pyib: out of memory registering callable metadata\n"); exit(1); }
        for (int32_t i = callable_meta_cap; i < capacity; i++) {
            grown[i].module = NULL;
            grown[i].name = NULL;
            grown[i].qualname = NULL;
            grown[i].doc = NULL;
        }
        callable_meta = grown;
        callable_meta_cap = capacity;
    }
    callable_meta[index].module = module;
    callable_meta[index].name = name;
    callable_meta[index].qualname = qualname;
    callable_meta[index].doc = doc;
}

double pyib_callable_attr(double value, int32_t tag, int32_t attr, int32_t *out_tag) {
    *out_tag = PYIB_TAG_NONE;
    int32_t index = (int32_t)value;
    if (tag == PYIB_TAG_CLOSURE) {
        int32_t row = pyib_list_index(value);
        index = pyib_list_lengths[row] > 0 ? (int32_t)pyib_list_value_ptrs[row][0] : -1;
    }
    if (index < 0 || index >= callable_meta_cap) return 0.0;
    const PyibCallableMeta *meta = &callable_meta[index];
    const char *text = NULL;
    if (attr == 0) text = meta->name;
    else if (attr == 1) text = meta->qualname;
    else if (attr == 2) text = meta->module ? meta->module : "__main__";
    else if (attr == 3) text = meta->doc;
    if (text) {
        *out_tag = PYIB_TAG_STRING;
        return pyib_str_new(text, (int32_t)strlen(text));
    }
    return 0.0;
}

int32_t pyib_gen_kind_of(double id);

/* What `<class '...'>` names for an exception class code: a builtin by its
 * name, a user class by its module and qualified name. */
static const char *exception_class_display(int32_t code) {
    const char *user = callable_name(2, code);
    if (user) return user;
    return code > 0 && code < pyib_exc_class_count ? pyib_exc_class_names[code] : "BaseException";
}

/* The text of a value with no rendering of its own, as CPython's repr spells
 * it: `<function f at 0x...>`, `<generator object g at 0x...>`,
 * `<class 'KeyError'>`, and `<T object at 0x...>` for the rest. The address
 * is made from the payload, unique while the value lives. Writes into `out`. */
const char *pyib_opaque_repr(double value, int32_t tag, char *out, size_t size) {
    unsigned long long address = 0x7f0000000000ULL + (unsigned long long)fabs(value) * 16ULL;
    switch (tag) {
    case PYIB_TAG_EXC_CLASS:
        snprintf(out, size, "<class '%s'>", exception_class_display((int32_t)value));
        return out;
    case PYIB_TAG_FUNCTION: case PYIB_TAG_CLOSURE: {
        int32_t index = (int32_t)value;
        if (tag == PYIB_TAG_CLOSURE) {
            int32_t row = pyib_list_index(value);
            index = pyib_list_lengths[row] > 0 ? (int32_t)pyib_list_value_ptrs[row][0] : -1;
        }
        const char *name = callable_name(0, index);
        snprintf(out, size, "<function %s at 0x%llx>", name ? name : "<unknown>", address);
        return out;
    }
    case PYIB_TAG_GENERATOR: {
        const char *name = callable_name(1, pyib_gen_kind_of(value));
        snprintf(out, size, "<generator object %s at 0x%llx>", name ? name : "<unknown>", address);
        return out;
    }
    default:
        snprintf(out, size, "<%s object at 0x%llx>", pyib_type_name(value, tag), address);
        return out;
    }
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
    if (tag == PYIB_TAG_OBJECT) {
        int32_t base_tag = 0;
        double base = pyib_builtin_base(value, tag, &base_tag);
        if (!isnan(base)) return pyib_value_len(base, base_tag, status, message);
    }
    switch (tag) {
    case PYIB_TAG_STRING: return (double)pyib_str_char_count(value);
    case PYIB_TAG_LIST: case PYIB_TAG_TUPLE: case PYIB_TAG_BYTES: case PYIB_TAG_BYTEARRAY:
        return (double)pyib_list_lengths[pyib_list_index(value)];
    case PYIB_TAG_MEMORYVIEW:
        return (double)pyib_mv_len(value, status, message);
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
    if (tag == PYIB_TAG_OBJECT) {
        int32_t base_tag = 0;
        double base = pyib_builtin_base(value, tag, &base_tag);
        if (!isnan(base)) return base_tag == PYIB_TAG_LIST ? base : pyib_iterable_to_list(base, base_tag);
    }
    switch (tag) {
    /* A list is walked where it lies, as the counted loop always has. */
    case PYIB_TAG_LIST:
        return value;
    case PYIB_TAG_MEMORYVIEW:
        return pyib_mv_copy_list(value, status, message);
    case PYIB_TAG_TUPLE: case PYIB_TAG_BYTES: case PYIB_TAG_BYTEARRAY: case PYIB_TAG_SET:
    case PYIB_TAG_RANGE: case PYIB_TAG_DICT: case PYIB_TAG_STRING: case PYIB_TAG_ENUM:
        return pyib_iterable_to_list(value, tag);
    /* An enum class iterates its members; any other class is CPython's
     * TypeError, where pyib_iterable_to_list would trap. */
    case PYIB_TAG_CLASS: {
        double members = pyib_enum_class_members(value);
        if (members >= 0) return members;
        fail_type(status, message, "'%s' object is not iterable", value, tag);
        return pyib_list_new();
    }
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

/* `for x in v` when v's kind is unknown at compile time: the value the
 * counted loop walks, its tag (`*out_tag`), and the bounds the loop counts
 * between. The kinds the loop walks natively stay where they lie -- a list,
 * tuple or bytes by index, a str by character, a dict by key (its size-change
 * check needs the dict itself), a range between its own bounds; every other
 * iterable becomes the list `pyib_value_iter_list` makes, and what is not
 * iterable is its TypeError. One call per loop, so the loop's per-element
 * dispatch (`pyib_value_iter_item`) only ever sees those six tags. */
double pyib_value_iter_begin(double value, int32_t tag, double *start, double *end, double *step,
                             int32_t *out_tag, int32_t *status, double *message) {
    *status = 0;
    *start = 0;
    *step = 1;
    *out_tag = tag;
    switch (tag) {
    case PYIB_TAG_LIST: case PYIB_TAG_TUPLE: case PYIB_TAG_BYTES: case PYIB_TAG_BYTEARRAY:
        *end = (double)pyib_list_lengths[pyib_list_index(value)];
        return value;
    case PYIB_TAG_DICT:
        *end = (double)pyib_dict_lengths[pyib_dict_index(value)];
        return value;
    case PYIB_TAG_STRING:
        *end = (double)pyib_str_char_count(value);
        return value;
    case PYIB_TAG_RANGE: {
        int32_t id = pyib_range_index(value);
        *start = pyib_range_starts[id];
        *end = pyib_range_ends[id];
        *step = pyib_range_steps[id];
        return value;
    }
    default: {
        double list = pyib_value_iter_list(value, tag, status, message);
        *out_tag = PYIB_TAG_LIST;
        *end = *status == 0 ? (double)pyib_list_lengths[pyib_list_index(list)] : 0;
        return list;
    }
    }
}

/* The element at the counted loop's position `at`, for an iterable
 * `pyib_value_iter_begin` handed back: a str's character, a dict's key, a
 * sequence's element, and for a range the position itself, which is already
 * the number. Any other tag never left `iter_begin`, and is the TypeError it
 * would have raised rather than a read of the wrong table. */
double pyib_value_iter_item(double value, int32_t tag, double at, int32_t *out_tag, int32_t *status,
                            double *message) {
    *status = 0;
    int32_t index = (int32_t)at;
    switch (tag) {
    case PYIB_TAG_LIST: case PYIB_TAG_TUPLE: case PYIB_TAG_BYTES: case PYIB_TAG_BYTEARRAY: {
        int32_t row = pyib_list_index(value);
        *out_tag = pyib_list_tag_ptrs[row][index];
        return pyib_list_value_ptrs[row][index];
    }
    case PYIB_TAG_STRING:
        *out_tag = PYIB_TAG_STRING;
        return pyib_str_char_at(value, index);
    case PYIB_TAG_DICT: {
        int32_t row = pyib_dict_index(value);
        *out_tag = pyib_dict_key_tags[row][index];
        return pyib_dict_key_values[row][index];
    }
    case PYIB_TAG_RANGE:
        *out_tag = PYIB_TAG_INT;
        return at;
    default:
        *out_tag = PYIB_TAG_NONE;
        fail_type(status, message, "'%s' object is not iterable", value, tag);
        return 0;
    }
}

/* ------------------------------------------------------ exception matching */

/* Whether the exception instance `exc` is caught by `except cls:`, for a
 * `cls` of any kind. A class matches along the exception's parent chain; a
 * tuple matches when any element does, and every element must be a class
 * (CPython checks them all before matching, so `(KeyError, 42)` is the
 * TypeError even for a KeyError); anything else -- `except 42`, a list, a
 * class that is not an exception -- is CPython's TypeError, raised in place of
 * the exception being handled. */
double pyib_value_exc_match(double exc, double cls, int32_t cls_tag, int32_t *status, double *message) {
    *status = 0;
    static const char *const not_class = "catching classes that do not inherit from BaseException is not allowed";
    int32_t code = pyib_exc_codes[pyib_exc_index(exc)];
    if (cls_tag == PYIB_TAG_EXC_CLASS) {
        for (int32_t at = code; at > 0 && at < pyib_exc_class_count; at = pyib_exc_parents[at]) {
            if (at == (int32_t)cls) return 1;
        }
        return 0;
    }
    if (cls_tag == PYIB_TAG_TUPLE) {
        int32_t row = pyib_list_index(cls);
        int32_t length = pyib_list_lengths[row];
        for (int32_t i = 0; i < length; i++) {
            if (pyib_list_tag_ptrs[row][i] != PYIB_TAG_EXC_CLASS) {
                fail(status, message, -2, not_class);
                return 0;
            }
        }
        for (int32_t i = 0; i < length; i++) {
            int32_t want = (int32_t)pyib_list_value_ptrs[row][i];
            for (int32_t at = code; at > 0 && at < pyib_exc_class_count; at = pyib_exc_parents[at]) {
                if (at == want) return 1;
            }
        }
        return 0;
    }
    fail(status, message, -2, not_class);
    return 0;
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
    case PYIB_TAG_BYTES: case PYIB_TAG_BYTEARRAY: return 3;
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
    if (tag == PYIB_TAG_OBJECT) {
        int32_t base_tag = 0;
        double list_base = pyib_builtin_base(value, tag, &base_tag);
        if (!isnan(list_base) && base_tag == PYIB_TAG_LIST)
            return pyib_value_getitem(list_base, base_tag, index, index_tag, out_tag, status, message);
        double base = pyib_dict_base(value, tag);
        if (!isnan(base)) {
            int32_t found = pyib_dict_find(base, index, index_tag);
            if (found < 0 && pyib_dict_kind(base) >= 2) {
                /* A Counter reads 0; a defaultdict with a builtin factory
                 * stores and returns a fresh default. */
                int32_t missing_tag = -2;
                double missing = pyib_dict_missing(base, index, index_tag, &missing_tag);
                if (missing_tag >= 0) { *out_tag = missing_tag; return missing; }
                if (missing_tag == -1) {
                    fail(status, message, -2, "a defaultdict subclass whose factory is a function is not supported");
                    return 0;
                }
            }
            if (found < 0) {
                /* KeyError(key): a str key travels as itself, which is what
                 * the exception's repr then quotes once. */
                *status = -4;
                *message = index_tag == PYIB_TAG_STRING ? index : pyib_str_of(index, index_tag);
                return 0;
            }
            int32_t id = pyib_dict_index(base);
            *out_tag = pyib_dict_value_tags[id][found];
            return pyib_dict_values[id][found];
        }
    }
    *out_tag = PYIB_TAG_NONE;
    if (tag == PYIB_TAG_DICT) {
        int32_t found = pyib_dict_find(value, index, index_tag);
        if (found < 0) {
            *status = -4;
            *message = index_tag == PYIB_TAG_STRING ? index : pyib_str_of(index, index_tag);
            return 0;
        }
        int32_t id = pyib_dict_index(value);
        *out_tag = pyib_dict_value_tags[id][found];
        return pyib_dict_values[id][found];
    }
    /* Reached for a list subclass's base list (an ordinary list subscript is
     * emitted inline). */
    if (tag == PYIB_TAG_LIST || tag == PYIB_TAG_BYTEARRAY || tag == PYIB_TAG_BYTES) {
        if (index_tag != PYIB_TAG_INT && index_tag != PYIB_TAG_BOOL) {
            fail_type(status, message, "list indices must be integers or slices, not %s", index, index_tag);
            return 0;
        }
        int32_t row = pyib_list_index(value);
        double length = (double)pyib_list_lengths[row];
        double position = index < 0 ? index + length : index;
        if (position < 0 || position >= length) {
            fail(status, message, -3, "list index out of range");
            return 0;
        }
        *out_tag = pyib_list_tag_ptrs[row][(int32_t)position];
        return pyib_list_value_ptrs[row][(int32_t)position];
    }
    if (tag == PYIB_TAG_MEMORYVIEW) {
        return pyib_mv_getitem(value, index, index_tag, out_tag, status, message);
    }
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
    /* A list subclass slices its base list, and the slice is a plain list. */
    if (tag == PYIB_TAG_OBJECT) {
        int32_t base_tag = 0;
        double base = pyib_builtin_base(value, tag, &base_tag);
        if (!isnan(base) && base_tag == PYIB_TAG_LIST) {
            double by = step_none ? 1 : step;
            if (by == 0) {
                fail(status, message, -1, "slice step cannot be zero");
                return 0;
            }
            int32_t row = pyib_list_index(base);
            double lo, hi;
            slice_bounds((double)pyib_list_lengths[row], start, start_none, end, end_none, by, &lo, &hi);
            double out = pyib_list_new();
            for (double at = lo; by > 0 ? at < hi : at > hi; at += by) {
                row = pyib_list_index(base);
                pyib_list_append(out, pyib_list_value_ptrs[row][(int32_t)at], pyib_list_tag_ptrs[row][(int32_t)at]);
            }
            *out_tag = PYIB_TAG_LIST;
            return out;
        }
    }
    if (tag == PYIB_TAG_MEMORYVIEW) {
        double by = step_none ? 1 : step;
        if (by == 0) {
            fail(status, message, -1, "slice step cannot be zero");
            return 0;
        }
        int32_t len = pyib_mv_len(value, status, message);
        if (*status != 0) return 0;
        double lo, hi;
        slice_bounds((double)len, start, start_none, end, end_none, by, &lo, &hi);
        *out_tag = PYIB_TAG_MEMORYVIEW;
        return pyib_mv_slice(value, (int32_t)lo, (int32_t)hi, (int32_t)by, status, message);
    }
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
    case PYIB_TAG_BYTEARRAY:
    case PYIB_TAG_MEMORYVIEW:
        if (needle_tag != PYIB_TAG_BYTES && needle_tag != PYIB_TAG_BYTEARRAY
            && needle_tag != PYIB_TAG_MEMORYVIEW
            && needle_tag != PYIB_TAG_INT && needle_tag != PYIB_TAG_BOOL)
            fail_type(status, message, "a bytes-like object is required, not '%s'", needle, needle_tag);
        return 0;
    case PYIB_TAG_OBJECT:
        if (!isnan(pyib_dict_base(container, tag))) return 0;
        {
            int32_t base_tag = 0;
            if (!isnan(pyib_builtin_base(container, tag, &base_tag))) return 0;
        }
        fail_type(status, message, "argument of type '%s' is not a container or iterable", container, tag);
        return 0;
    case PYIB_TAG_NONE: case PYIB_TAG_NOTIMPLEMENTED: case PYIB_TAG_INT: case PYIB_TAG_FLOAT: case PYIB_TAG_BOOL:
    case PYIB_TAG_BIGINT: case PYIB_TAG_COMPLEX:
        fail_type(status, message, "argument of type '%s' is not a container or iterable", container, tag);
        return 0;
    default:
        return 0;
    }
}

/* ---------------------------------------------------------------- unary */

/* `-v` (op 0) and `~v` (op 1) on a value whose kind the compiler could not
 * settle: an int (inline or BigInt) or a bool negates or inverts as an int, a
 * float, complex or ndarray negates, and everything else is CPython's
 * TypeError. The emitted fallback used to negate any payload as a number. */
double pyib_value_unary(double value, int32_t tag, int32_t op, int32_t *out_tag, int32_t *status,
                        double *message) {
    *status = 0;
    switch (tag) {
    case PYIB_TAG_INT: case PYIB_TAG_BOOL: case PYIB_TAG_BIGINT: {
        double negated = pyib_int_binary(0.0, PYIB_TAG_INT, value, tag, 1, out_tag);
        if (op == 0) return negated;
        int32_t negated_tag = *out_tag;
        double inverted = pyib_int_binary(negated, negated_tag, 1.0, PYIB_TAG_INT, 1, out_tag);
        if (negated_tag == PYIB_TAG_BIGINT) pyib_bigint_release(negated);
        return inverted;
    }
    case PYIB_TAG_FLOAT:
        if (op == 0) { *out_tag = PYIB_TAG_FLOAT; return -value; }
        break;
    case PYIB_TAG_COMPLEX:
        if (op == 0) { *out_tag = PYIB_TAG_COMPLEX; return pyib_complex_neg(value); }
        break;
    case PYIB_TAG_ARRAY:
        if (op == 0) { *out_tag = PYIB_TAG_ARRAY; return pyib_array_unary(value, 0); }
        break;
    case PYIB_TAG_DICT:
        if (op == 0) {
            double negated = pyib_counter_negate(value, tag);
            if (negated >= 0) { *out_tag = PYIB_TAG_DICT; return negated; }
        }
        break;
    default:
        break;
    }
    *out_tag = PYIB_TAG_NONE;
    fail_type(status, message, op == 0 ? "bad operand type for unary -: '%s'" : "bad operand type for unary ~: '%s'",
              value, tag);
    return 0;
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
    /* `x += y` on a list subclass instance: `list.__iadd__` extends the base
     * in place and the result is the instance itself. Anything else is `+`. */
    if (op == 64) {
        op = 0;
        int32_t base_tag = 0;
        double base = lhs_tag == PYIB_TAG_OBJECT ? pyib_builtin_base(lhs, lhs_tag, &base_tag) : NAN;
        if (!isnan(base) && base_tag == PYIB_TAG_LIST) {
            double items = pyib_value_iter_list(rhs, rhs_tag, status, message);
            if (*status != 0) return 0;
            int32_t row = pyib_list_index(items);
            int32_t count = pyib_list_lengths[row];
            for (int32_t i = 0; i < count; i++) {
                row = pyib_list_index(items);
                pyib_list_append(base, pyib_list_value_ptrs[row][i], pyib_list_tag_ptrs[row][i]);
            }
            *out_tag = PYIB_TAG_OBJECT;
            return lhs;
        }
    }
    /* `x *= n` on a list subclass instance: `list.__imul__` repeats the base
     * in place and the result is the instance itself. */
    if (op == 65) {
        op = 2;
        int32_t base_tag = 0;
        double base = lhs_tag == PYIB_TAG_OBJECT ? pyib_builtin_base(lhs, lhs_tag, &base_tag) : NAN;
        if (!isnan(base) && base_tag == PYIB_TAG_LIST && (rhs_tag == PYIB_TAG_INT || rhs_tag == PYIB_TAG_BOOL)) {
            double repeated = pyib_list_repeat(base, (int32_t)fmax(rhs, 0));
            int32_t target = pyib_list_index(base);
            pyib_list_lengths[target] = 0;
            int32_t row = pyib_list_index(repeated);
            int32_t count = pyib_list_lengths[row];
            for (int32_t i = 0; i < count; i++) {
                row = pyib_list_index(repeated);
                pyib_list_append(base, pyib_list_value_ptrs[row][i], pyib_list_tag_ptrs[row][i]);
            }
            *out_tag = PYIB_TAG_OBJECT;
            return lhs;
        }
    }
    /* Complex arithmetic on a value the compiler could not settle: the
     * emitted complex ops need both kinds known, so an untyped `z + z` or
     * `z * 2` arrives here. An int, bool or float operand joins as a real. */
    if ((lhs_tag == PYIB_TAG_COMPLEX || rhs_tag == PYIB_TAG_COMPLEX) && op >= 0 && op <= 3) {
        double re[2] = {0, 0}, im[2] = {0, 0};
        int real_parts = 1;
        for (int side = 0; side < 2; side++) {
            double value = side ? rhs : lhs;
            int32_t tag = side ? rhs_tag : lhs_tag;
            if (tag == PYIB_TAG_COMPLEX) { re[side] = pyib_complex_real(value); im[side] = pyib_complex_imag(value); }
            else if (tag == PYIB_TAG_INT || tag == PYIB_TAG_BOOL || tag == PYIB_TAG_FLOAT) { re[side] = value; im[side] = 0; }
            else real_parts = 0;
        }
        double divisor = re[1] * re[1] + im[1] * im[1];
        if (real_parts && !(op == 3 && divisor == 0)) {
            *out_tag = PYIB_TAG_COMPLEX;
            switch (op) {
            case 0: return pyib_complex_new(re[0] + re[1], im[0] + im[1]);
            case 1: return pyib_complex_new(re[0] - re[1], im[0] - im[1]);
            case 2: return pyib_complex_new(re[0] * re[1] - im[0] * im[1], re[0] * im[1] + im[0] * re[1]);
            default: return pyib_complex_new((re[0] * re[1] + im[0] * im[1]) / divisor,
                                             (im[0] * re[1] - re[0] * im[1]) / divisor);
            }
        }
    }
    /* A list subclass instance concatenates and repeats as its base list, and
     * the result is a plain list, as `list.__add__` gives. */
    for (int side = 0; side < 2; side++) {
        double *value = side ? &rhs : &lhs;
        int32_t *tag = side ? &rhs_tag : &lhs_tag;
        if (*tag != PYIB_TAG_OBJECT) continue;
        int32_t base_tag = 0;
        double base = pyib_builtin_base(*value, *tag, &base_tag);
        if (!isnan(base) && base_tag == PYIB_TAG_LIST) { *value = base; *tag = PYIB_TAG_LIST; }
    }
    {
        int left_int = lhs_tag == PYIB_TAG_INT || lhs_tag == PYIB_TAG_BOOL;
        int right_int = rhs_tag == PYIB_TAG_INT || rhs_tag == PYIB_TAG_BOOL;
        *out_tag = PYIB_TAG_LIST;
        if (op == 0 && lhs_tag == PYIB_TAG_LIST && rhs_tag == PYIB_TAG_LIST) return pyib_list_concat(lhs, rhs);
        if (op == 2 && lhs_tag == PYIB_TAG_LIST && right_int) return pyib_list_repeat(lhs, (int32_t)fmax(rhs, 0));
        if (op == 2 && rhs_tag == PYIB_TAG_LIST && left_int) return pyib_list_repeat(rhs, (int32_t)fmax(lhs, 0));
    }
    *out_tag = PYIB_TAG_BYTES;
    int lhs_int = lhs_tag == PYIB_TAG_INT || lhs_tag == PYIB_TAG_BOOL;
    int rhs_int = rhs_tag == PYIB_TAG_INT || rhs_tag == PYIB_TAG_BOOL;
    int lhs_bytes_like = lhs_tag == PYIB_TAG_BYTES || lhs_tag == PYIB_TAG_BYTEARRAY;
    int rhs_bytes_like = rhs_tag == PYIB_TAG_BYTES || rhs_tag == PYIB_TAG_BYTEARRAY;
    if (op == 0 && lhs_bytes_like && rhs_bytes_like) {
        *out_tag = lhs_tag;
        return pyib_list_concat(lhs, rhs);
    }
    if (op == 2 && lhs_bytes_like && rhs_int) {
        *out_tag = lhs_tag;
        return pyib_list_repeat(lhs, (int32_t)rhs);
    }
    if (op == 2 && rhs_bytes_like && lhs_int) {
        *out_tag = rhs_tag;
        return pyib_list_repeat(rhs, (int32_t)lhs);
    }
    char text[256];
    if (op == 0 && lhs_bytes_like) {
        snprintf(text, sizeof text, "can't concat %s to %s",
                 pyib_type_name(rhs, rhs_tag), pyib_type_name(lhs, lhs_tag));
    } else if (op == 0 && (lhs_tag == PYIB_TAG_LIST || lhs_tag == PYIB_TAG_TUPLE)) {
        snprintf(text, sizeof text, "can only concatenate %s (not \"%s\") to %s",
                 pyib_type_name(lhs, lhs_tag), pyib_type_name(rhs, rhs_tag), pyib_type_name(lhs, lhs_tag));
    } else if (op == 0 && lhs_tag == PYIB_TAG_STRING) {
        snprintf(text, sizeof text, "can only concatenate str (not \"%s\") to str",
                 pyib_type_name(rhs, rhs_tag));
    } else if (op == 2 && (lhs_bytes_like || rhs_bytes_like)) {
        double other = lhs_bytes_like ? rhs : lhs;
        int32_t other_tag = lhs_bytes_like ? rhs_tag : lhs_tag;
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
    if (tag == PYIB_TAG_OBJECT) {
        double base = pyib_dict_base(container, tag);
        if (!isnan(base)) return pyib_dict_find(base, needle, needle_tag) >= 0 ? 1 : 0;
        int32_t base_tag = 0;
        base = pyib_builtin_base(container, tag, &base_tag);
        if (!isnan(base)) return pyib_list_find(base, needle, needle_tag) >= 0 ? 1 : 0;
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
            snprintf(text, sizeof text, "argument of type '%s' is not a container or iterable", numpy_scalar_name(container));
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
    if (tag == PYIB_TAG_MEMORYVIEW) {
        int32_t len = pyib_mv_len(container, status, message);
        if (*status != 0) return 0;
        if (number) {
            for (int32_t i = 0; i < len; i++) {
                if ((double)pyib_mv_byte_at(container, i) == needle) return 1;
            }
            return 0;
        }
        return 0;
    }
    fail_type(status, message, "argument of type '%s' is not a container or iterable", container, tag);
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

/* ------------------------------------------------------- f(**kwargs) */

/* A call's `**mapping`, bound at run time against a signature the compiler
 * knows: the mapping is copied, each parameter takes its key out of the
 * copy, and what is left over is the callee's own `**kwargs` -- or CPython's
 * TypeError when it has none. `function` is the callee's display name
 * (`C.__init__`), as CPython's messages spell it. */
/* A str id's text, NUL-terminated in `out`: the table's buffers carry a
 * length and need not end in NUL. */
static const char *str_text(double id, char *out, size_t size) {
    int32_t length = pyib_str_length(id);
    if (length < 0) length = 0;
    if ((size_t)length >= size) length = (int32_t)size - 1;
    memcpy(out, pyib_str_buffer(id), (size_t)length);
    out[length] = '\0';
    return out;
}

double pyib_kwargs_copy(double mapping, int32_t tag, double function, int32_t *status, double *message) {
    *status = 0;
    if (tag == PYIB_TAG_OBJECT && !isnan(pyib_dict_base(mapping, tag))) {
        mapping = pyib_dict_base(mapping, tag);
        tag = PYIB_TAG_DICT;
    }
    if (tag != PYIB_TAG_DICT) {
        char text[512], fname[160];
        snprintf(text, sizeof text, "%s() argument after ** must be a mapping, not %s",
                 str_text(function, fname, sizeof fname), pyib_type_name(mapping, tag));
        fail(status, message, -2, text);
        return 0;
    }
    int32_t id = pyib_dict_index(mapping);
    for (int32_t i = 0; i < pyib_dict_lengths[id]; i++) {
        if (pyib_dict_key_tags[id][i] != PYIB_TAG_STRING) {
            fail(status, message, -2, "keywords must be strings");
            return 0;
        }
    }
    double copy = pyib_dict_new();
    pyib_dict_update(copy, mapping);
    return copy;
}

/* The value of `key` in the working copy, removed from it; `*out_tag` -1 when
 * the key is absent. `mode` 1 (positional) and 3 (keyword-only) make an
 * absent key the "missing argument" TypeError, and 2 makes a present one
 * "multiple values". */
double pyib_kwargs_take(double copy, double key, double function, int32_t mode,
                        int32_t *out_tag, int32_t *status, double *message) {
    *status = 0;
    int32_t id = pyib_dict_index(copy);
    int32_t found = pyib_dict_find(copy, key, PYIB_TAG_STRING);
    char text[512], fname[160], kname[160];
    if (found < 0) {
        *out_tag = -1;
        if (mode == 1 || mode == 3) {
            snprintf(text, sizeof text, "%s() missing 1 required %s argument: '%s'",
                     str_text(function, fname, sizeof fname), mode == 1 ? "positional" : "keyword-only",
                     str_text(key, kname, sizeof kname));
            fail(status, message, -2, text);
        }
        return 0;
    }
    if (mode == 2) {
        snprintf(text, sizeof text, "%s() got multiple values for argument '%s'",
                 str_text(function, fname, sizeof fname), str_text(key, kname, sizeof kname));
        fail(status, message, -2, text);
        *out_tag = -1;
        return 0;
    }
    double value = pyib_dict_values[id][found];
    *out_tag = pyib_dict_value_tags[id][found];
    pyib_dict_remove_at(copy, found);
    return value;
}

/* Leftover keys when the callee takes no `**kwargs`. */
double pyib_kwargs_finish(double copy, int32_t tag, double function, int32_t *status, double *message) {
    *status = 0;
    (void)tag;
    int32_t id = pyib_dict_index(copy);
    if (pyib_dict_lengths[id] == 0) return 0;
    char text[512], fname[160], kname[160];
    snprintf(text, sizeof text, "%s() got an unexpected keyword argument '%s'",
             str_text(function, fname, sizeof fname), str_text(pyib_dict_key_values[id][0], kname, sizeof kname));
    fail(status, message, -2, text);
    return 0;
}

/* `{**source}` / `f(**source)` merging into `dict`: a dict's entries, or
 * CPython's TypeError for anything that is not a mapping. */
double pyib_dict_merge(double dict, double source, int32_t tag, int32_t *status, double *message) {
    *status = 0;
    if (tag == PYIB_TAG_OBJECT && !isnan(pyib_dict_base(source, tag))) {
        source = pyib_dict_base(source, tag);
        tag = PYIB_TAG_DICT;
    }
    if (tag != PYIB_TAG_DICT) {
        fail_type(status, message, "'%s' object is not a mapping", source, tag);
        return 0;
    }
    pyib_dict_update(dict, source);
    return 0;
}

/* --------------------------------------------------- attributes by name */

/* Each class's attribute slot names (its layout, as the compiler assigned
 * it) and the order `__dict__` lists them in -- CPython's insertion order as
 * far as the compiler can see it, the `__init__` chain's assignments first.
 * Registered at start-up, like the class names above. */
static const char *const **slot_names;
static const int32_t **slot_orders;
static int32_t *slot_counts;
static int32_t slot_capacity;

void pyib_register_class_slots(int32_t index, int32_t count, const char *const *names,
                               const int32_t *order) {
    if (index < 0) return;
    if (index >= slot_capacity) {
        int32_t capacity = slot_capacity ? slot_capacity : 16;
        while (capacity <= index) capacity *= 2;
        slot_names = realloc(slot_names, (size_t)capacity * sizeof *slot_names);
        slot_orders = realloc(slot_orders, (size_t)capacity * sizeof *slot_orders);
        slot_counts = realloc(slot_counts, (size_t)capacity * sizeof *slot_counts);
        if (!slot_names || !slot_orders || !slot_counts) {
            fprintf(stderr, "pyib: out of memory registering attributes\n");
            exit(1);
        }
        for (int32_t i = slot_capacity; i < capacity; i++) {
            slot_names[i] = NULL; slot_orders[i] = NULL; slot_counts[i] = 0;
        }
        slot_capacity = capacity;
    }
    slot_names[index] = names;
    slot_orders[index] = order;
    slot_counts[index] = count;
}

static int32_t slot_named(int32_t class_index, const char *name, int32_t length) {
    if (class_index < 0 || class_index >= slot_capacity) return -1;
    for (int32_t i = 0; i < slot_counts[class_index]; i++) {
        const char *candidate = slot_names[class_index][i];
        if ((int32_t)strlen(candidate) == length && memcmp(candidate, name, (size_t)length) == 0) return i;
    }
    return -1;
}

/* The instance's slot row, or -1 for a value that is not an instance. */
static int32_t instance_slots(double value, int32_t tag, int32_t *class_index) {
    if (tag != PYIB_TAG_OBJECT) return -1;
    int32_t row = pyib_id_index_checked(value, "object", pyib_next_object_id, pyib_object_gens);
    *class_index = pyib_object_class[row];
    return pyib_slots_index(pyib_object_attrs[row]);
}

/* The `$dict` of dynamically named attributes, created on first use when
 * `create`; NAN when the class has no such slot or it is still empty. */
static double dynamic_dict(int32_t slots, int32_t class_index, bool create) {
    int32_t at = slot_named(class_index, "$dict", 5);
    if (at < 0) return NAN;
    if (pyib_slot_tags[slots][at] == PYIB_TAG_DICT) return pyib_slot_values[slots][at];
    if (!create) return NAN;
    double dict = pyib_dict_new();
    pyib_slot_values[slots][at] = dict;
    pyib_slot_tags[slots][at] = PYIB_TAG_DICT;
    return dict;
}

/* Record a first assignment in `$order`: a slot's index, or a `$dict` name. */
static void note_assignment(int32_t slots, int32_t class_index, double item, int32_t item_tag) {
    int32_t at = slot_named(class_index, "$order", 6);
    if (at < 0) return;
    if (pyib_slot_tags[slots][at] != PYIB_TAG_LIST) {
        pyib_slot_values[slots][at] = pyib_list_new();
        pyib_slot_tags[slots][at] = PYIB_TAG_LIST;
    }
    pyib_list_append(pyib_slot_values[slots][at], item, item_tag);
}

/* Called by an attribute store about to fill slot `at` for the first time. */
void pyib_object_note_slot(double object, int32_t at) {
    int32_t class_index = -1;
    int32_t slots = instance_slots(object, PYIB_TAG_OBJECT, &class_index);
    if (slots >= 0) note_assignment(slots, class_index, at, PYIB_TAG_INT);
}

/* Whether a builtin value's type has the attribute `name` (`dir()` of the
 * type, generated from CPython by runtime/gen_builtin_attrs.py): 1 or 0, or -1
 * when the value is not one of the builtin types the table covers. */
static int builtin_has_attribute(double value, int32_t tag, const char *name, int32_t length) {
    if (tag == PYIB_TAG_OBJECT) return -1;
    const char *type = pyib_type_name(value, tag);
    for (size_t t = 0; t < sizeof pyib_builtin_attrs / sizeof *pyib_builtin_attrs; t++) {
        if (strcmp(pyib_builtin_attrs[t].type, type) != 0) continue;
        const char *const *names = pyib_builtin_attrs[t].names;
        int low = 0, high = pyib_builtin_attrs[t].count - 1;
        while (low <= high) {
            int mid = low + (high - low) / 2;
            int order = strncmp(names[mid], name, (size_t)length);
            if (order == 0) order = names[mid][length] == '\0' ? 0 : 1;
            if (order == 0) return 1;
            if (order < 0) low = mid + 1; else high = mid - 1;
        }
        return 0;
    }
    return -1;
}

/* The value of a builtin number's data attribute (`real`, `imag`,
 * `numerator`, `denominator`); false when `name` is not one pyib can produce. */
static bool number_attribute(double value, int32_t tag, const char *name, int32_t length,
                             double *out, int32_t *out_tag) {
    bool integral = tag == PYIB_TAG_INT || tag == PYIB_TAG_BIGINT || tag == PYIB_TAG_BOOL;
    if (!integral && tag != PYIB_TAG_FLOAT) return false;
    bool real = length == 4 && memcmp(name, "real", 4) == 0;
    bool imag = length == 4 && memcmp(name, "imag", 4) == 0;
    bool numerator = integral && length == 9 && memcmp(name, "numerator", 9) == 0;
    bool denominator = integral && length == 11 && memcmp(name, "denominator", 11) == 0;
    if (real || numerator) {
        /* `True.real` is the int 1. */
        *out = value;
        *out_tag = tag == PYIB_TAG_BOOL ? PYIB_TAG_INT : tag;
        return true;
    }
    if (imag || denominator) {
        *out = denominator ? 1 : 0;
        *out_tag = tag == PYIB_TAG_FLOAT ? PYIB_TAG_FLOAT : PYIB_TAG_INT;
        return true;
    }
    return false;
}

static void attribute_error(int32_t *status, double *message, double value, int32_t tag, double name) {
    char text[256], nbuf[160];
    snprintf(text, sizeof text, "'%s' object has no attribute '%s'", pyib_type_name(value, tag),
             str_text(name, nbuf, sizeof nbuf));
    fail(status, message, -5, text);
}

/* `getattr(obj, name[, default])` for an instance attribute named at run
 * time: its slot, then its `$dict`, then the default or AttributeError.
 * (Class attributes, methods and properties by a run-time name are not
 * found here; a literal name never reaches this.) A builtin value answers
 * from its type's attribute table: a number's data attributes have values,
 * and any other attribute it has stops by name. */
typedef struct {
    int32_t class_id;
    const char *name;
    int32_t name_len;
    int32_t thunk_index;
} PyibObjectMethodEntry;

static PyibObjectMethodEntry *object_methods = NULL;
static int32_t object_method_count = 0;
static int32_t object_method_cap = 0;

void pyib_clear_object_methods(void) {
    object_method_count = 0;
}

void pyib_register_object_method(int32_t class_id, const char *name, int32_t name_len, int32_t thunk_index) {
    if (object_method_count == object_method_cap) {
        int32_t next_cap = object_method_cap == 0 ? 32 : object_method_cap * 2;
        PyibObjectMethodEntry *grown = realloc(object_methods, (size_t)next_cap * sizeof(*grown));
        if (!grown) abort();
        object_methods = grown;
        object_method_cap = next_cap;
    }
    object_methods[object_method_count].class_id = class_id;
    object_methods[object_method_count].name = name;
    object_methods[object_method_count].name_len = name_len;
    object_methods[object_method_count].thunk_index = thunk_index;
    object_method_count += 1;
}

static int32_t find_object_method(int32_t class_id, const char *text, int32_t length) {
    for (int32_t i = 0; i < object_method_count; ++i) {
        if (object_methods[i].class_id == class_id
            && object_methods[i].name_len == length
            && memcmp(object_methods[i].name, text, (size_t)length) == 0) {
            return object_methods[i].thunk_index;
        }
    }
    return -1;
}

double *pyib_class_dict_rows = NULL;
int32_t pyib_class_dict_count = 0;

static void ensure_class_dict_slot(int32_t class_index) {
    if (class_index < 0) return;
    pyib_table_lock();
    if (class_index >= pyib_class_dict_count) {
        int32_t old_count = pyib_class_dict_count;
        int32_t next = class_index + 1;
        pyib_vm_col_ensure((void **)&pyib_class_dict_rows, sizeof(double), old_count, next);
        for (int32_t i = old_count; i < next; i++) {
            pyib_class_dict_rows[i] = NAN;
        }
        __atomic_store_n(&pyib_class_dict_count, next, __ATOMIC_RELEASE);
    }
    if (isnan(pyib_class_dict_rows[class_index])) {
        pyib_class_dict_rows[class_index] = pyib_dict_new();
    }
    pyib_table_unlock();
}

void pyib_class_dict_merge(int32_t class_index, double dict_id) {
    if (class_index < 0) return;
    ensure_class_dict_slot(class_index);
    double dst = pyib_class_dict_rows[class_index];
    int32_t id = pyib_dict_index(dict_id);
    int32_t n = pyib_dict_lengths[id];
    for (int32_t i = 0; i < n; i++) {
        pyib_dict_store(dst, pyib_dict_key_values[id][i], pyib_dict_key_tags[id][i],
                        pyib_dict_values[id][i], pyib_dict_value_tags[id][i]);
    }
}

double pyib_class_dict_get(int32_t class_index, const char *name, int32_t len, int32_t *out_tag) {
    *out_tag = PYIB_TAG_UNSET;
    int32_t count = __atomic_load_n(&pyib_class_dict_count, __ATOMIC_ACQUIRE);
    if (class_index < 0 || class_index >= count) return 0.0;
    double dict = pyib_class_dict_rows[class_index];
    if (isnan(dict)) return 0.0;
    double key = pyib_str_new(name, len);
    double val = 0.0;
    int32_t tag = PYIB_TAG_UNSET;
    if (!pyib_dict_lookup(dict, key, PYIB_TAG_STRING, &val, &tag)) return 0.0;
    *out_tag = tag;
    return val;
}

void pyib_class_dict_set(int32_t class_index, const char *name, int32_t len, double val, int32_t tag) {
    if (class_index < 0) return;
    ensure_class_dict_slot(class_index);
    double key = pyib_str_new(name, len);
    pyib_dict_store(pyib_class_dict_rows[class_index], key, PYIB_TAG_STRING, val, tag);
}

static double lookup_function_attr(double function, int32_t tag, double name, int32_t *out_tag, int32_t *found);

double pyib_object_getattr(double value, int32_t tag, double name, int32_t name_tag, int32_t has_default,
                           double fallback, int32_t fallback_tag, int32_t *out_tag,
                           int32_t *status, double *message) {
    *status = 0;
    *out_tag = PYIB_TAG_NONE;
    if (name_tag != PYIB_TAG_STRING) {
        fail_type(status, message, "attribute name must be string, not '%s'", name, name_tag);
        return 0;
    }
    const char *text = pyib_str_buffer(name);
    int32_t length = pyib_str_length(name);
    if (tag == PYIB_TAG_MODULE) {
        if (length == 8 && memcmp(text, "__name__", 8) == 0) {
            *out_tag = PYIB_TAG_STRING;
            return value;
        }
    }
    if (tag == PYIB_TAG_MEMORYVIEW) {
        int32_t id = pyib_mv_index(value);
        if (length == 8 && memcmp(text, "readonly", 8) == 0) {
            *out_tag = PYIB_TAG_BOOL;
            return (pyib_mv_flags[id] & 1) ? 1.0 : 0.0;
        }
        if (length == 6 && memcmp(text, "nbytes", 6) == 0) {
            *out_tag = PYIB_TAG_INT;
            return (double)pyib_mv_lengths[id];
        }
        if (length == 8 && memcmp(text, "itemsize", 8) == 0) {
            *out_tag = PYIB_TAG_INT;
            return 1.0;
        }
        if (length == 4 && memcmp(text, "ndim", 4) == 0) {
            *out_tag = PYIB_TAG_INT;
            return 1.0;
        }
        if (length == 6 && memcmp(text, "format", 6) == 0) {
            *out_tag = PYIB_TAG_STRING;
            return pyib_str_new("B", 1);
        }
        if (length == 3 && memcmp(text, "obj", 3) == 0) {
            *out_tag = pyib_mv_target_tags[id];
            return pyib_mv_targets[id];
        }
        if (length == 5 && memcmp(text, "shape", 5) == 0) {
            double out = pyib_list_new_reserved(1);
            pyib_list_append(out, (double)pyib_mv_lengths[id], PYIB_TAG_INT);
            *out_tag = PYIB_TAG_TUPLE;
            return out;
        }
        if (length == 7 && memcmp(text, "strides", 7) == 0) {
            double out = pyib_list_new_reserved(1);
            pyib_list_append(out, 1.0, PYIB_TAG_INT);
            *out_tag = PYIB_TAG_TUPLE;
            return out;
        }
    }
    int32_t class_index = -1;
    int32_t slots = instance_slots(value, tag, &class_index);
    if (slots >= 0) {
        if (length == 8 && memcmp(text, "__dict__", 8) == 0
            && slot_named(class_index, "$dict", 5) >= 0) {
            double out = pyib_object_dict(value, tag, status, message);
            if (*status == 0) *out_tag = PYIB_TAG_DICT;
            return out;
        }
        int32_t at = slot_named(class_index, text, length);
        if (at >= 0 && pyib_slot_tags[slots][at] != PYIB_TAG_UNSET) {
            *out_tag = pyib_slot_tags[slots][at];
            return pyib_slot_values[slots][at];
        }
        double dict = dynamic_dict(slots, class_index, false);
        if (!isnan(dict)) {
            int32_t found = pyib_dict_find(dict, name, PYIB_TAG_STRING);
            if (found >= 0) {
                int32_t id = pyib_dict_index(dict);
                *out_tag = pyib_dict_value_tags[id][found];
                return pyib_dict_values[id][found];
            }
        }
        int32_t thunk = find_object_method(class_index, text, length);
        if (thunk >= 0) {
            double closure = pyib_list_new_reserved(2);
            pyib_list_append(closure, (double)thunk, PYIB_TAG_INT);
            pyib_list_append(closure, value, PYIB_TAG_OBJECT);
            *out_tag = PYIB_TAG_CLOSURE;
            return closure;
        }
    }
    int32_t meta_attr = -1;
    if (length == 8 && memcmp(text, "__name__", 8) == 0) meta_attr = 0;
    else if (length == 12 && memcmp(text, "__qualname__", 12) == 0) meta_attr = 1;
    else if (length == 10 && memcmp(text, "__module__", 10) == 0) meta_attr = 2;
    else if (length == 7 && memcmp(text, "__doc__", 7) == 0) meta_attr = 3;
    if (tag == PYIB_TAG_FUNCTION || tag == PYIB_TAG_CLOSURE) {
        int32_t found = 0;
        double custom = lookup_function_attr(value, tag, name, out_tag, &found);
        if (found) return custom;
        if (meta_attr >= 0) {
            return pyib_callable_attr(value, tag, meta_attr, out_tag);
        }
    }
    if (meta_attr >= 0) {
        if (tag == PYIB_TAG_CLASS || tag == PYIB_TAG_EXC_CLASS) {
            return pyib_class_meta_attr(value, tag, meta_attr, out_tag);
        }
        if (tag == PYIB_TAG_OBJECT && (meta_attr == 2 || meta_attr == 3)) {
            return pyib_class_meta_attr(value, tag, meta_attr, out_tag);
        }
    }
    if (builtin_has_attribute(value, tag, text, length) == 1) {
        double out;
        if (number_attribute(value, tag, text, length, &out, out_tag)) return out;
        /* A method of a builtin value by a run-time name would be a bound
         * method, which has no value form here. Answering the default instead
         * would be a wrong answer, so stop by name. */
        fprintf(stderr, "pyib: getattr of '%s' attribute '%.*s' by a run-time name is not supported\n",
                pyib_type_name(value, tag), (int)length, text);
        exit(1);
    }
    if (has_default) {
        *out_tag = fallback_tag;
        return fallback;
    }
    attribute_error(status, message, value, tag, name);
    return 0;
}

/* `setattr(obj, name, value)` with a run-time name: the slot when the class
 * laid one out for it, the `$dict` otherwise. */
double pyib_object_setattr(double object, int32_t tag, double name, int32_t name_tag, double value,
                           int32_t value_tag, int32_t *status, double *message) {
    *status = 0;
    if (name_tag != PYIB_TAG_STRING) {
        fail_type(status, message, "attribute name must be string, not '%s'", name, name_tag);
        return 0;
    }
    int32_t class_index = -1;
    int32_t slots = instance_slots(object, tag, &class_index);
    if (slots < 0) {
        char text[256];
        snprintf(text, sizeof text, "setting an attribute on a '%s' is not supported", pyib_type_name(object, tag));
        fail(status, message, -5, text);
        return 0;
    }
    int32_t at = slot_named(class_index, pyib_str_buffer(name), pyib_str_length(name));
    if (at >= 0) {
        if (pyib_slot_tags[slots][at] == PYIB_TAG_UNSET) note_assignment(slots, class_index, at, PYIB_TAG_INT);
        pyib_slot_values[slots][at] = value;
        pyib_slot_tags[slots][at] = value_tag;
        return 0;
    }
    double dict = dynamic_dict(slots, class_index, true);
    if (isnan(dict)) {
        attribute_error(status, message, object, tag, name);
        return 0;
    }
    if (pyib_dict_find(dict, name, PYIB_TAG_STRING) < 0) note_assignment(slots, class_index, name, PYIB_TAG_STRING);
    pyib_dict_store(dict, name, PYIB_TAG_STRING, value, value_tag);
    return 0;
}

/* `hasattr(obj, name)` with a run-time name. */
double pyib_object_hasattr(double value, int32_t tag, double name, int32_t name_tag) {
    if (name_tag == PYIB_TAG_STRING) {
        int found = builtin_has_attribute(value, tag, pyib_str_buffer(name), pyib_str_length(name));
        if (found >= 0) return found;
    }
    int32_t out_tag, status = 0;
    double message = 0;
    pyib_object_getattr(value, tag, name, name_tag, 0, 0, PYIB_TAG_NONE, &out_tag, &status, &message);
    return status == 0 ? 1 : 0;
}

/* `obj.__dict__`: a fresh dict of the attributes that are set, slots in the
 * registered order and then the dynamically named ones. (A copy: writing to
 * it does not write the instance.) */
double pyib_object_dict(double value, int32_t tag, int32_t *status, double *message) {
    *status = 0;
    int32_t class_index = -1;
    int32_t slots = instance_slots(value, tag, &class_index);
    if (slots < 0) {
        fail_type(status, message, "'%s' object has no attribute '__dict__'", value, tag);
        return 0;
    }
    if (slot_named(class_index, "$dict", 5) < 0) {
        char text[256];
        snprintf(text, sizeof text, "'%s' object has no attribute '__dict__'", pyib_type_name(value, tag));
        fail(status, message, -5, text);
        return 0;
    }
    double out = pyib_dict_new();
    int32_t count = class_index < slot_capacity ? slot_counts[class_index] : 0;
    double dynamic = dynamic_dict(slots, class_index, false);
    /* First-assignment order, as recorded; then anything set some other way. */
    int32_t order_at = slot_named(class_index, "$order", 6);
    if (order_at >= 0 && pyib_slot_tags[slots][order_at] == PYIB_TAG_LIST) {
        int32_t list = pyib_list_index(pyib_slot_values[slots][order_at]);
        for (int32_t k = 0; k < pyib_list_lengths[list]; k++) {
            double item = pyib_list_value_ptrs[list][k];
            if (pyib_list_tag_ptrs[list][k] == PYIB_TAG_INT) {
                int32_t at = (int32_t)item;
                if (pyib_slot_tags[slots][at] == PYIB_TAG_UNSET) continue;
                const char *name = slot_names[class_index][at];
                double key = pyib_str_new(name, (int32_t)strlen(name));
                pyib_dict_store(out, key, PYIB_TAG_STRING, pyib_slot_values[slots][at], pyib_slot_tags[slots][at]);
            } else if (!isnan(dynamic)) {
                int32_t found = pyib_dict_find(dynamic, item, PYIB_TAG_STRING);
                if (found < 0) continue;
                int32_t id = pyib_dict_index(dynamic);
                pyib_dict_store(out, item, PYIB_TAG_STRING, pyib_dict_values[id][found], pyib_dict_value_tags[id][found]);
            }
        }
    }
    for (int32_t k = 0; k < count; k++) {
        int32_t at = slot_orders[class_index] ? slot_orders[class_index][k] : k;
        const char *name = slot_names[class_index][at];
        if (name[0] == '$' || pyib_slot_tags[slots][at] == PYIB_TAG_UNSET) continue;
        double key = pyib_str_new(name, (int32_t)strlen(name));
        if (pyib_dict_find(out, key, PYIB_TAG_STRING) >= 0) continue;
        pyib_dict_store(out, key, PYIB_TAG_STRING, pyib_slot_values[slots][at], pyib_slot_tags[slots][at]);
    }
    if (!isnan(dynamic)) pyib_dict_update(out, dynamic);
    return out;
}

/* ------------------------------------------------------- f(*args) */

/* Element `index` of a call's `*args` tuple, `*out_tag` -1 when the tuple
 * is shorter. */
double pyib_args_take(double tuple, int32_t index, int32_t *out_tag) {
    int32_t list = pyib_list_index(tuple);
    if (index < 0 || index >= pyib_list_lengths[list]) { *out_tag = -1; return 0; }
    *out_tag = pyib_list_tag_ptrs[list][index];
    return pyib_list_value_ptrs[list][index];
}

/* The `*args` tuple must be a sequence: anything iterable becomes a tuple
 * (CPython's "argument after * must be an iterable" otherwise). */
double pyib_args_tuple(double value, int32_t tag, double function, int32_t *status, double *message) {
    *status = 0;
    if (tag == PYIB_TAG_TUPLE || tag == PYIB_TAG_LIST) return value;
    int32_t inner = 0;
    double items = pyib_value_iter_list(value, tag, &inner, message);
    if (inner != 0) {
        char text[256], fname[160];
        snprintf(text, sizeof text, "%s() argument after * must be an iterable, not %s",
                 str_text(function, fname, sizeof fname), pyib_type_name(value, tag));
        fail(status, message, -2, text);
        return 0;
    }
    return items;
}

/* The elements from `from` on, as a tuple: the callee's own `*args`. */
double pyib_args_rest(double tuple, int32_t from) {
    int32_t list = pyib_list_index(tuple);
    double out = pyib_list_new();
    for (int32_t i = from < 0 ? 0 : from; i < pyib_list_lengths[list]; i++) {
        pyib_list_append(out, pyib_list_value_ptrs[list][i], pyib_list_tag_ptrs[list][i]);
    }
    return pyib_tuple_finish(out);
}

/* More positional arguments than the callee has room for (and no `*args`). */
double pyib_args_count_check(double tuple, int32_t room, int32_t limit, int32_t explicit_count,
                             double function, int32_t *status, double *message) {
    *status = 0;
    int32_t length = pyib_list_lengths[pyib_list_index(tuple)];
    if (length <= room) return 0;
    char text[256], fname[160];
    int32_t given = explicit_count + length;
    snprintf(text, sizeof text, "%s() takes %d positional argument%s but %d %s given",
             str_text(function, fname, sizeof fname), limit, limit == 1 ? "" : "s", given,
             given == 1 ? "was" : "were");
    fail(status, message, -2, text);
    return 0;
}

/* One parameter's sources: `tuple_tag`/`dict_tag` are -1 when that source
 * did not supply it. Both is "multiple values"; neither, with no default, is
 * "missing" (`kind` 1 positional, 3 keyword-only). */
double pyib_bind_check(int32_t tuple_tag, int32_t dict_tag, int32_t has_default, int32_t kind,
                       double function, double key, int32_t *status, double *message) {
    *status = 0;
    char text[512], fname[160], kname[160];
    if (tuple_tag != -1 && dict_tag != -1) {
        snprintf(text, sizeof text, "%s() got multiple values for argument '%s'",
                 str_text(function, fname, sizeof fname), str_text(key, kname, sizeof kname));
        fail(status, message, -2, text);
    } else if (tuple_tag == -1 && dict_tag == -1 && !has_default) {
        snprintf(text, sizeof text, "%s() missing 1 required %s argument: '%s'",
                 str_text(function, fname, sizeof fname), kind == 1 ? "positional" : "keyword-only",
                 str_text(key, kname, sizeof kname));
        fail(status, message, -2, text);
    }
    return 0;
}

/* The builtin value a dict or list subclass instance keeps in its `$base`
 * slot, with its tag; NaN for anything else. */
double pyib_builtin_base(double value, int32_t tag, int32_t *base_tag) {
    int32_t class_index = -1;
    int32_t slots = instance_slots(value, tag, &class_index);
    if (slots < 0) return NAN;
    int32_t at = slot_named(class_index, "$base", 5);
    if (at < 0) return NAN;
    int32_t held = pyib_slot_tags[slots][at];
    if (held != PYIB_TAG_DICT && held != PYIB_TAG_LIST) return NAN;
    *base_tag = held;
    return pyib_slot_values[slots][at];
}

/* `bool(obj)` for an instance: a dict or list subclass is false when its
 * base is empty (CPython's `__len__` fallback); any other instance is true. */
double pyib_object_base_truth(double object) {
    int32_t base_tag = 0;
    double base = pyib_builtin_base(object, PYIB_TAG_OBJECT, &base_tag);
    if (isnan(base)) return 1;
    if (base_tag == PYIB_TAG_LIST) return pyib_list_lengths[pyib_list_index(base)] != 0;
    return pyib_dict_lengths[pyib_dict_index(base)] != 0;
}

/* An instance's `$base` with its tag, or the value itself. */
double pyib_builtin_base_or_self(double value, int32_t tag, int32_t *out_tag) {
    *out_tag = tag;
    if (tag != PYIB_TAG_OBJECT) return value;
    double base = pyib_builtin_base(value, tag, out_tag);
    if (isnan(base)) { *out_tag = tag; return value; }
    return base;
}

/* `del container[key]` for everything but a class's own `__delitem__`: a
 * list's element (IndexError past either end), a dict's key (KeyError), a
 * dict or list subclass instance's base, or CPython's TypeError. */
double pyib_value_delitem(double container, int32_t tag, double key, int32_t key_tag, int32_t *status,
                          double *message) {
    *status = 0;
    if (tag == PYIB_TAG_OBJECT) {
        int32_t base_tag = 0;
        double base = pyib_builtin_base(container, tag, &base_tag);
        if (!isnan(base)) return pyib_value_delitem(base, base_tag, key, key_tag, status, message);
    }
    if (tag == PYIB_TAG_LIST || tag == PYIB_TAG_BYTEARRAY) {
        if (key_tag != PYIB_TAG_INT && key_tag != PYIB_TAG_BOOL) {
            fail_type(status, message,
                      tag == PYIB_TAG_BYTEARRAY
                          ? "bytearray indices must be integers or slices, not %s"
                          : "list indices must be integers or slices, not %s",
                      key, key_tag);
            return 0;
        }
        double length = (double)pyib_list_lengths[pyib_list_index(container)];
        double position = key < 0 ? key + length : key;
        if (position < 0 || position >= length) {
            fail(status, message, -3,
                 tag == PYIB_TAG_BYTEARRAY
                     ? "bytearray index out of range"
                     : "list assignment index out of range");
            return 0;
        }
        pyib_list_delete_at(container, (int32_t)position);
        return 0;
    }
    if (tag == PYIB_TAG_DICT) {
        int32_t found = pyib_dict_find(container, key, key_tag);
        if (found < 0) {
            *status = -4;
            *message = key_tag == PYIB_TAG_STRING ? key : pyib_str_of(key, key_tag);
            return 0;
        }
        pyib_dict_remove_at(container, found);
        return 0;
    }
    if (tag == PYIB_TAG_TUPLE || tag == PYIB_TAG_STRING || tag == PYIB_TAG_BYTES || tag == PYIB_TAG_RANGE
        || tag == PYIB_TAG_OBJECT || tag == PYIB_TAG_SET) {
        fail_type(status, message, "'%s' object doesn't support item deletion", container, tag);
        return 0;
    }
    fail_type(status, message, "'%s' object does not support item deletion", container, tag);
    return 0;
}

/* `round(x)`'s operand when its type was not known at compile time: a
 * number as itself, a NumPy scalar as the Python number it holds (so its
 * `str` matches; `repr` would be `np.float64(...)` in NumPy), anything else
 * CPython's TypeError. */
double pyib_value_round_operand(double value, int32_t tag, int32_t *out_tag, int32_t *status, double *message) {
    *status = 0;
    *out_tag = tag;
    if (tag == PYIB_TAG_INT || tag == PYIB_TAG_FLOAT || tag == PYIB_TAG_BOOL) return value;
    if (tag == PYIB_TAG_ARRAY && pyib_array_is_scalar(value)) {
        int32_t dtype = pyib_array_dtype(value);
        *out_tag = dtype == PYIB_DTYPE_I64 || dtype == PYIB_DTYPE_I8 ? PYIB_TAG_INT
                 : dtype == PYIB_DTYPE_BOOL ? PYIB_TAG_BOOL : PYIB_TAG_FLOAT;
        return pyib_array_scalar_value(value);
    }
    char text[160];
    const char *name = tag == PYIB_TAG_ARRAY ? "numpy.ndarray" : pyib_type_name(value, tag);
    snprintf(text, sizeof text, "type %s doesn't define __round__ method", name);
    fail(status, message, -2, text);
    return 0;
}

/* Attributes set on functions (`wrapper.calls = 0`, `fn.is_tagged = True`):
 * one dict, pinned as a root, keyed by "tag:payload:name". A function's
 * payload is its index; a closure's is its row, so a closure that dies and
 * whose row is reused would see the old attributes -- the cost of keeping
 * them outside the closure. */
static double function_attrs = -1;
static int32_t function_attrs_pin = -1;

static double function_attr_key(double function, int32_t tag, double name) {
    char text[320];
    int length = snprintf(text, sizeof text, "%d:%.17g:%.*s", tag, function,
                          (int)pyib_str_length(name), pyib_str_buffer(name));
    if (length < 0 || length >= (int)sizeof text) length = (int)sizeof text - 1;
    return pyib_str_new(text, length);
}

void pyib_function_attr_set(double function, int32_t tag, double name, double value, int32_t value_tag) {
    if (function_attrs < 0) {
        function_attrs = pyib_dict_new();
        function_attrs_pin = pyib_gc_pin(function_attrs, PYIB_TAG_DICT);
    }
    pyib_dict_store(function_attrs, function_attr_key(function, tag, name), PYIB_TAG_STRING, value, value_tag);
}

static double lookup_function_attr(double function, int32_t tag, double name, int32_t *out_tag, int32_t *found) {
    *found = 0;
    if (function_attrs >= 0) {
        int32_t at = pyib_dict_find(function_attrs, function_attr_key(function, tag, name), PYIB_TAG_STRING);
        if (at >= 0) {
            int32_t id = pyib_dict_index(function_attrs);
            *out_tag = pyib_dict_value_tags[id][at];
            *found = 1;
            return pyib_dict_values[id][at];
        }
    }
    return 0;
}

/* `f.name`, or CPython's AttributeError. */
double pyib_function_attr_get(double function, int32_t tag, double name, int32_t *out_tag, int32_t *status,
                              double *message) {
    *status = 0;
    *out_tag = PYIB_TAG_NONE;
    int32_t found = 0;
    double custom = lookup_function_attr(function, tag, name, out_tag, &found);
    if (found) return custom;
    const char *text_buf = pyib_str_buffer(name);
    int32_t text_len = pyib_str_length(name);
    int32_t meta_attr = -1;
    if (text_len == 8 && memcmp(text_buf, "__name__", 8) == 0) meta_attr = 0;
    else if (text_len == 12 && memcmp(text_buf, "__qualname__", 12) == 0) meta_attr = 1;
    else if (text_len == 10 && memcmp(text_buf, "__module__", 10) == 0) meta_attr = 2;
    else if (text_len == 7 && memcmp(text_buf, "__doc__", 7) == 0) meta_attr = 3;
    if (meta_attr >= 0) {
        return pyib_callable_attr(function, tag, meta_attr, out_tag);
    }
    char text[256];
    snprintf(text, sizeof text, "'function' object has no attribute '%.*s'",
             (int)text_len, text_buf);
    fail(status, message, -5, text);
    return 0;
}

/* The tag of an instance's `$base` (DICT or LIST), or NONE without one. */
int32_t pyib_builtin_base_tag(double value, int32_t tag) {
    int32_t base_tag = PYIB_TAG_NONE;
    if (isnan(pyib_builtin_base(value, tag, &base_tag))) return PYIB_TAG_NONE;
    return base_tag;
}

/* An OrderedDict subclass's instance: its base dict is an OrderedDict row. */
void pyib_ordered_base_init(double object) {
    double base = pyib_dict_base(object, PYIB_TAG_OBJECT);
    if (!isnan(base)) pyib_dict_mark_ordered(base);
}

/* ------------------------------------------------------------- __index__ */

static double (*pyib_object_index)(double value, int32_t *out_tag) = NULL;

void pyib_register_object_index(double (*fn)(double value, int32_t *out_tag)) {
    pyib_object_index = fn;
}

double pyib_value_index(double value, int32_t tag, int32_t allow_none,
                        int32_t *out_tag, int32_t *status, double *message) {
    *status = 0;
    *out_tag = tag;
    if (allow_none && tag == PYIB_TAG_NONE) return 0.0;
    if (tag == PYIB_TAG_INT || tag == PYIB_TAG_BIGINT) return value;
    if (tag == PYIB_TAG_BOOL) {
        *out_tag = PYIB_TAG_INT;
        return value;
    }
    if (tag == PYIB_TAG_OBJECT && pyib_object_index != NULL) {
        int32_t res_tag = PYIB_TAG_UNSET;
        double res = pyib_object_index(value, &res_tag);
        if (pyib_exception_pending()) return 0.0;
        if (res_tag != PYIB_TAG_UNSET) {
            if (res_tag == PYIB_TAG_INT || res_tag == PYIB_TAG_BIGINT) {
                *out_tag = res_tag;
                return res;
            }
            if (res_tag == PYIB_TAG_BOOL) {
                *out_tag = PYIB_TAG_INT;
                return res;
            }
            fail_type(status, message, "__index__ returned non-int (type %s)", res, res_tag);
            *out_tag = PYIB_TAG_NONE;
            return 0.0;
        }
    }
    fail_type(status, message, "'%s' object cannot be interpreted as an integer", value, tag);
    *out_tag = PYIB_TAG_NONE;
    return 0.0;
}

/* A `collections` subclass's instance: its base row takes the kind (1
 * OrderedDict, 2 defaultdict with no factory yet, 3 Counter). */
void pyib_kinded_base_init(double object, int32_t kind) {
    double base = pyib_dict_base(object, PYIB_TAG_OBJECT);
    if (!isnan(base)) pyib_dict_set_kind(base, kind);
}

/* A new instance of a list subclass: its `$base` starts as an empty list. */
void pyib_list_base_init(double object) {
    int32_t class_index = -1;
    int32_t slots = instance_slots(object, PYIB_TAG_OBJECT, &class_index);
    if (slots < 0) return;
    int32_t at = slot_named(class_index, "$base", 5);
    if (at < 0) return;
    pyib_slot_values[slots][at] = pyib_list_new();
    pyib_slot_tags[slots][at] = PYIB_TAG_LIST;
}

/* `list.__init__(self, iterable=())` for a list subclass: the base is
 * cleared, then takes the iterable's elements, as CPython's does. */
double pyib_list_base_update(double object, double source, int32_t source_tag, int32_t *status,
                             double *message) {
    *status = 0;
    int32_t base_tag = 0;
    double base = pyib_builtin_base(object, PYIB_TAG_OBJECT, &base_tag);
    if (isnan(base) || base_tag != PYIB_TAG_LIST) {
        fail(status, message, -2, "list.__init__ needs a list subclass instance");
        return 0;
    }
    if (source_tag == PYIB_TAG_NONE) return 0;
    double items = pyib_value_iter_list(source, source_tag, status, message);
    if (*status != 0) return 0;
    int32_t row = pyib_list_index(items);
    int32_t count = pyib_list_lengths[row];
    /* Read before clearing: `list.__init__(self, self)` empties the source. */
    double copy = pyib_list_new_reserved(count);
    for (int32_t i = 0; i < count; i++)
        pyib_list_append(copy, pyib_list_value_ptrs[row][i], pyib_list_tag_ptrs[row][i]);
    pyib_list_lengths[pyib_list_index(base)] = 0;
    int32_t copied = pyib_list_index(copy);
    for (int32_t i = 0; i < count; i++)
        pyib_list_append(base, pyib_list_value_ptrs[copied][i], pyib_list_tag_ptrs[copied][i]);
    return 0;
}

/* The base list for a list method called on a list subclass instance. */
double pyib_list_base_for(double value, int32_t tag, double name, int32_t *status, double *message) {
    *status = 0;
    int32_t base_tag = 0;
    double base = pyib_builtin_base(value, tag, &base_tag);
    if (isnan(base) || base_tag != PYIB_TAG_LIST) {
        attribute_error(status, message, value, tag, name);
        return 0;
    }
    return base;
}

double pyib_dict_base(double value, int32_t tag) {
    int32_t class_index = -1;
    int32_t slots = instance_slots(value, tag, &class_index);
    if (slots < 0) return NAN;
    int32_t at = slot_named(class_index, "$base", 5);
    if (at < 0 || pyib_slot_tags[slots][at] != PYIB_TAG_DICT) return NAN;
    return pyib_slot_values[slots][at];
}

/* A new instance of a dict subclass: its `$base` starts as an empty dict, so
 * dict methods work before (and without) `dict.__init__`. */
void pyib_dict_base_init(double object) {
    int32_t class_index = -1;
    int32_t slots = instance_slots(object, PYIB_TAG_OBJECT, &class_index);
    if (slots < 0) return;
    int32_t at = slot_named(class_index, "$base", 5);
    if (at < 0) return;
    pyib_slot_values[slots][at] = pyib_dict_new();
    pyib_slot_tags[slots][at] = PYIB_TAG_DICT;
}

/* `dict.__init__(self, source=(), **kwargs)` for a dict subclass: the base
 * takes `source`'s entries or pairs, then the keywords. */
double pyib_dict_base_update(double object, double source, int32_t source_tag, double keywords,
                             int32_t keywords_tag, int32_t *status, double *message) {
    *status = 0;
    double base = pyib_dict_base(object, PYIB_TAG_OBJECT);
    if (isnan(base)) {
        fail(status, message, -2, "dict.__init__ needs a dict subclass instance");
        return 0;
    }
    if (source_tag == PYIB_TAG_OBJECT && !isnan(pyib_dict_base(source, source_tag))) {
        source = pyib_dict_base(source, source_tag);
        source_tag = PYIB_TAG_DICT;
    }
    /* `Counter.__init__` counts its source; `defaultdict.__init__` takes the
     * factory first (a source after it is not modelled here). */
    int32_t kind = pyib_dict_kind(base);
    if (kind == 3) {
        if (source_tag != PYIB_TAG_NONE) {
            pyib_collections_update(base, source, source_tag, 1, status, message);
            if (*status != 0) return 0;
        }
        if (keywords_tag == PYIB_TAG_DICT) pyib_collections_update(base, keywords, keywords_tag, 1, status, message);
        return 0;
    }
    if (kind == 2) {
        if (source_tag != PYIB_TAG_NONE && source_tag != PYIB_TAG_CLASS && source_tag != PYIB_TAG_FUNCTION) {
            fail(status, message, -2, "first argument must be callable or None");
            return 0;
        }
        pyib_defaultdict_set_factory(base, source, source_tag);
        if (keywords_tag == PYIB_TAG_DICT) pyib_dict_update(base, keywords);
        return 0;
    }
    if (source_tag != PYIB_TAG_NONE) {
        if (source_tag == PYIB_TAG_DICT) {
            pyib_dict_update(base, source);
        } else {
            double pairs = pyib_dict_from(source, source_tag, status, message);
            if (*status != 0) return 0;
            pyib_dict_update(base, pairs);
        }
    }
    if (keywords_tag == PYIB_TAG_DICT) pyib_dict_update(base, keywords);
    return 0;
}

/* `obj[key] = value` with no emitted store: a dict subclass's base dict, or
 * CPython's TypeError. */
double pyib_value_setitem(double container, int32_t tag, double key, int32_t key_tag, double value,
                          int32_t value_tag, int32_t *status, double *message) {
    *status = 0;
    if (tag == PYIB_TAG_OBJECT) {
        int32_t base_tag = 0;
        double list = pyib_builtin_base(container, tag, &base_tag);
        if (!isnan(list) && base_tag == PYIB_TAG_LIST) {
            if (key_tag != PYIB_TAG_INT && key_tag != PYIB_TAG_BOOL) {
                fail_type(status, message, "list indices must be integers or slices, not %s", key, key_tag);
                return 0;
            }
            int32_t row = pyib_list_index(list);
            double length = (double)pyib_list_lengths[row];
            double position = key < 0 ? key + length : key;
            if (position < 0 || position >= length) {
                fail(status, message, -3, "list assignment index out of range");
                return 0;
            }
            pyib_list_value_ptrs[row][(int32_t)position] = value;
            pyib_list_tag_ptrs[row][(int32_t)position] = value_tag;
            return 0;
        }
    }
    if (tag == PYIB_TAG_BYTEARRAY) {
        if (key_tag != PYIB_TAG_INT && key_tag != PYIB_TAG_BOOL) {
            fail_type(status, message, "bytearray indices must be integers or slices, not %s", key, key_tag);
            return 0;
        }
        if (value_tag != PYIB_TAG_INT && value_tag != PYIB_TAG_BOOL) {
            fail_type(status, message, "'%s' object cannot be interpreted as an integer", value, value_tag);
            return 0;
        }
        if (value < 0 || value > 255) {
            fail(status, message, -1, "byte must be in range(0, 256)");
            return 0;
        }
        int32_t row = pyib_list_index(container);
        double length = (double)pyib_list_lengths[row];
        double position = key < 0 ? key + length : key;
        if (position < 0 || position >= length) {
            fail(status, message, -3, "bytearray index out of range");
            return 0;
        }
        pyib_list_value_ptrs[row][(int32_t)position] = value;
        pyib_list_tag_ptrs[row][(int32_t)position] = PYIB_TAG_INT;
        return 0;
    }
    if (tag == PYIB_TAG_MEMORYVIEW) {
        pyib_mv_setitem(container, key, key_tag, value, value_tag, status, message);
        return 0;
    }
    double base = tag == PYIB_TAG_OBJECT ? pyib_dict_base(container, tag) : NAN;
    if (tag == PYIB_TAG_DICT) base = container;
    if (isnan(base)) {
        fail_type(status, message, "'%s' object does not support item assignment", container, tag);
        return 0;
    }
    pyib_dict_store(base, key, key_tag, value, value_tag);
    return 0;
}

/* The base dict for a dict method called on a dict subclass instance (a
 * method its class does not define), or AttributeError naming `name`. */
double pyib_dict_base_for(double value, int32_t tag, double name, int32_t *status, double *message) {
    *status = 0;
    double base = pyib_dict_base(value, tag);
    if (isnan(base)) {
        attribute_error(status, message, value, tag, name);
        return 0;
    }
    return base;
}
