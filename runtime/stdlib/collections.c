/* `collections.defaultdict`, `Counter` and `OrderedDict`.
 *
 * Each is an ordinary dict row with a kind beside it: the table, hashing,
 * iteration, `len` and every dict method stay the dict's own. What differs is
 * small and lives here -- what a missing key does (`defaultdict` inserts
 * `default_factory()`, `Counter` reads 0), how the row prints, what `type()`
 * says, and the handful of methods the subclasses add.
 *
 * The kind is a side column indexed by dict row, cleared when the row is
 * released (`pyib_collections_forget`), so a reused row is a plain dict until
 * a constructor here says otherwise. Only programs that import `collections`
 * ever consult it: the compiler emits the miss hook for those alone.
 *
 * A `default_factory` is a class value or a plain function. Builtin types
 * (`list`, `int`, `set`, ...) are built here; anything else is called by the
 * compiled code, which asks `pyib_defaultdict_default` first. A closure would
 * be a heap value this side column does not trace, so it is refused.
 */

#include "pyib_rt.h"
#include "arrays.h"

#include <stdio.h>
#include <stdlib.h>
#include <string.h>

enum { KIND_DICT = 0, KIND_ORDERED = 1, KIND_DEFAULT = 2, KIND_COUNTER = 3 };

static int8_t *kinds;
static double *factories;
static int32_t *factory_tags;
static int32_t capacity;

static void ensure(int32_t id) {
    if (id < capacity) return;
    int32_t grown = capacity ? capacity : 64;
    while (grown <= id) grown *= 2;
    int8_t *k = realloc(kinds, (size_t)grown);
    double *f = realloc(factories, (size_t)grown * sizeof *f);
    int32_t *t = realloc(factory_tags, (size_t)grown * sizeof *t);
    if (!k || !f || !t) { fputs("pyib: out of memory in collections\n", stderr); exit(1); }
    for (int32_t i = capacity; i < grown; i++) { k[i] = KIND_DICT; f[i] = 0; t[i] = PYIB_TAG_NONE; }
    kinds = k; factories = f; factory_tags = t; capacity = grown;
}

static int32_t kind_of_row(int32_t id) { return id >= 0 && id < capacity ? kinds[id] : KIND_DICT; }

int32_t pyib_dict_kind(double dict) { return kind_of_row(pyib_dict_index(dict)); }

void pyib_collections_forget(int32_t id) {
    if (id >= 0 && id < capacity) { kinds[id] = KIND_DICT; factory_tags[id] = PYIB_TAG_NONE; }
}

static void set_kind(double dict, int32_t kind) {
    int32_t id = pyib_dict_index(dict);
    ensure(id);
    kinds[id] = (int8_t)kind;
}

/* An OrderedDict subclass's base dict. */
void pyib_dict_mark_ordered(double dict) { set_kind(dict, KIND_ORDERED); }

/* A `collections` subclass's base row, by kind. */
void pyib_dict_set_kind(double dict, int32_t kind) { set_kind(dict, kind); }

/* `defaultdict.__init__(self, factory)` on a subclass's base row. */
void pyib_defaultdict_set_factory(double dict, double factory, int32_t tag) {
    int32_t id = pyib_dict_index(dict);
    ensure(id);
    kinds[id] = KIND_DEFAULT;
    factories[id] = factory;
    factory_tags[id] = tag;
}

static void fail(int32_t *status, double *message, int32_t kind, const char *text) {
    *status = kind;
    *message = pyib_str_new(text, (int32_t)strlen(text));
}

/* Copy `src`'s entries (a dict) or pairs (any iterable of 2-sequences) in. */
static void fill_from(double out, double src, int32_t tag, int32_t *status, double *message) {
    if (tag == PYIB_TAG_NONE) return;
    if (tag == PYIB_TAG_DICT) { pyib_dict_update(out, src); return; }
    double pairs = pyib_dict_from(src, tag, status, message);
    if (*status == 0) pyib_dict_update(out, pairs);
}

/* `d.copy()`: a new dict with the same entries and, for a defaultdict,
 * Counter or OrderedDict, the same kind and factory -- `Counter.copy()` is a
 * Counter. */
double pyib_dict_copy(double dict) {
    double out = pyib_dict_new();
    pyib_dict_update(out, dict);
    int32_t from = pyib_dict_index(dict);
    int32_t kind = kind_of_row(from);
    if (kind != KIND_DICT) {
        int32_t id = pyib_dict_index(out);
        ensure(id);
        kinds[id] = (int8_t)kind;
        factories[id] = factories[from];
        factory_tags[id] = factory_tags[from];
    }
    return out;
}

/* ------------------------------------------------------------ defaultdict */

/* `defaultdict(default_factory=None, mapping_or_pairs=None)`. */
double pyib_defaultdict_new(double factory, int32_t factory_tag, double src, int32_t src_tag,
                            int32_t *status, double *message) {
    *status = 0;
    if (factory_tag == PYIB_TAG_CLOSURE) {
        fputs("pyib: a defaultdict factory that captures variables is not supported; "
              "use a class, a builtin type or a top-level function\n", stderr);
        exit(1);
    }
    if (factory_tag != PYIB_TAG_NONE && factory_tag != PYIB_TAG_CLASS &&
        factory_tag != PYIB_TAG_FUNCTION) {
        fail(status, message, -2, "first argument must be callable or None");
        return 0;
    }
    double out = pyib_dict_new();
    int32_t id = pyib_dict_index(out);
    ensure(id);
    kinds[id] = KIND_DEFAULT;
    factories[id] = factory;
    factory_tags[id] = factory_tag;
    fill_from(out, src, src_tag, status, message);
    return out;
}

/* `d.default_factory`. */
double pyib_defaultdict_factory(double dict, int32_t *out_tag) {
    int32_t id = pyib_dict_index(dict);
    if (kind_of_row(id) != KIND_DEFAULT) { *out_tag = PYIB_TAG_NONE; return 0; }
    *out_tag = factory_tags[id];
    return factories[id];
}

/* What a missing key reads in a dict of this kind, without the compiled code
 * having to call anything. `*out_tag` says how it went:
 *   a value tag  -- the value (a Counter's 0, or a builtin type's empty value,
 *                   already inserted for a defaultdict);
 *   -1           -- a defaultdict whose factory the compiled code must call
 *                   (`pyib_defaultdict_factory`) and then store;
 *   -2           -- no default: a plain dict, an OrderedDict, or a
 *                   defaultdict whose factory is None. KeyError. */
double pyib_dict_missing(double dict, double key, int32_t key_tag, int32_t *out_tag) {
    int32_t id = pyib_dict_index(dict);
    int32_t kind = kind_of_row(id);
    if (kind == KIND_COUNTER) { *out_tag = PYIB_TAG_INT; return 0; }
    if (kind != KIND_DEFAULT || factory_tags[id] == PYIB_TAG_NONE) { *out_tag = -2; return 0; }
    if (factory_tags[id] != PYIB_TAG_CLASS) { *out_tag = -1; return 0; }
    double value = 0;
    int32_t tag;
    switch ((int32_t)factories[id]) {
    case PYIB_TYPE_LIST: value = pyib_list_new(); tag = PYIB_TAG_LIST; break;
    case PYIB_TYPE_TUPLE: value = pyib_list_new(); tag = PYIB_TAG_TUPLE; break;
    case PYIB_TYPE_DICT: value = pyib_dict_new(); tag = PYIB_TAG_DICT; break;
    case PYIB_TYPE_SET: value = pyib_set_new(); tag = PYIB_TAG_SET; break;
    case PYIB_TYPE_INT: tag = PYIB_TAG_INT; break;
    case PYIB_TYPE_FLOAT: tag = PYIB_TAG_FLOAT; break;
    case PYIB_TYPE_BOOL: tag = PYIB_TAG_BOOL; break;
    case PYIB_TYPE_STR: value = pyib_str_new("", 0); tag = PYIB_TAG_STRING; break;
    case PYIB_TYPE_OBJECT: value = pyib_object_new(PYIB_TYPE_OBJECT, 0); tag = PYIB_TAG_OBJECT; break;
    case PYIB_TYPE_COMPLEX: case PYIB_TYPE_FROZENSET: case PYIB_TYPE_BYTES: case PYIB_TYPE_RANGE: case PYIB_TYPE_SLICE:
    case PYIB_TYPE_NONE: case PYIB_TYPE_NDARRAY: case PYIB_TYPE_FUNCTION:
        fprintf(stderr, "pyib: defaultdict(%s) is not supported\n",
                pyib_builtin_type_name(factories[id]));
        exit(1);
    default:
        /* A user class: constructed by the compiled code. */
        *out_tag = -1;
        return 0;
    }
    pyib_dict_store(dict, key, key_tag, value, tag);
    *out_tag = tag;
    return value;
}

/* ---------------------------------------------------------------- Counter */

/* Add `amount` to the count of `key`, reading a missing count as 0. Counts
 * are ints unless a float was added. */
static void count_add(double counter, double key, int32_t key_tag, double amount, int32_t amount_tag) {
    int32_t id = pyib_dict_index(counter);
    int32_t found = pyib_dict_find(counter, key, key_tag);
    if (pyib_exception_pending()) return;
    double current = 0;
    int32_t tag = PYIB_TAG_INT;
    if (found >= 0) { current = pyib_dict_values[id][found]; tag = pyib_dict_value_tags[id][found]; }
    int32_t result_tag = (tag == PYIB_TAG_FLOAT || amount_tag == PYIB_TAG_FLOAT) ? PYIB_TAG_FLOAT : PYIB_TAG_INT;
    pyib_dict_store(counter, key, key_tag, current + amount, result_tag);
}

/* `c.update(src)` (`sign` 1) and `c.subtract(src)` (`sign` -1): a mapping's
 * counts, or one per element of an iterable. */
void pyib_counter_update(double counter, double src, int32_t tag, int32_t sign,
                         int32_t *status, double *message) {
    *status = 0;
    if (tag == PYIB_TAG_NONE) return;
    if (tag == PYIB_TAG_DICT) {
        int32_t s = pyib_dict_index(src);
        for (int32_t i = 0; i < pyib_dict_lengths[s]; i++) {
            int32_t vtag = pyib_dict_value_tags[s][i];
            if (vtag != PYIB_TAG_INT && vtag != PYIB_TAG_FLOAT && vtag != PYIB_TAG_BOOL) {
                fail(status, message, -2, "Counter counts must be numbers here");
                return;
            }
            count_add(counter, pyib_dict_key_values[s][i], pyib_dict_key_tags[s][i],
                      sign * pyib_dict_values[s][i], vtag);
            if (pyib_exception_pending()) return;
        }
        return;
    }
    double items = pyib_value_iter_list(src, tag, status, message);
    if (*status != 0) return;
    int32_t list = pyib_list_index(items);
    for (int32_t i = 0; i < pyib_list_lengths[list]; i++) {
        count_add(counter, pyib_list_value_ptrs[list][i], pyib_list_tag_ptrs[list][i], sign, PYIB_TAG_INT);
        if (pyib_exception_pending()) return;
    }
}

/* `Counter(iterable_or_mapping=None)`. */
double pyib_counter_new(double src, int32_t tag, int32_t *status, double *message) {
    *status = 0;
    double out = pyib_dict_new();
    set_kind(out, KIND_COUNTER);
    pyib_counter_update(out, src, tag, 1, status, message);
    return out;
}

/* Entry indices of `counter` by count, highest first; ties keep insertion
 * order -- `sorted(items, key=count, reverse=True)`, which is what CPython's
 * `most_common` is (and `heapq.nlargest` is documented equal to). */
static int32_t *by_count(int32_t id, int32_t length) {
    int32_t *order = malloc((size_t)(length ? length : 1) * sizeof *order);
    int32_t *scratch = malloc((size_t)(length ? length : 1) * sizeof *scratch);
    if (!order || !scratch) { fputs("pyib: out of memory in Counter\n", stderr); exit(1); }
    for (int32_t i = 0; i < length; i++) order[i] = i;
    for (int32_t width = 1; width < length; width *= 2) {
        for (int32_t lo = 0; lo < length; lo += 2 * width) {
            int32_t mid = lo + width < length ? lo + width : length;
            int32_t hi = lo + 2 * width < length ? lo + 2 * width : length;
            int32_t i = lo, j = mid, out = lo;
            while (i < mid && j < hi) {
                /* Right only when strictly larger: stable. */
                int32_t a = order[i], b = order[j];
                if (pyib_value_cmp(pyib_dict_values[id][b], pyib_dict_value_tags[id][b],
                                   pyib_dict_values[id][a], pyib_dict_value_tags[id][a]) > 0)
                    scratch[out++] = order[j++];
                else
                    scratch[out++] = order[i++];
            }
            while (i < mid) scratch[out++] = order[i++];
            while (j < hi) scratch[out++] = order[j++];
        }
        memcpy(order, scratch, (size_t)length * sizeof *order);
    }
    free(scratch);
    return order;
}

/* `c.most_common(n=None)`: a list of `(key, count)` tuples. */
double pyib_counter_most_common(double counter, double n, int32_t n_tag) {
    int32_t id = pyib_dict_index(counter);
    int32_t length = pyib_dict_lengths[id];
    int32_t take = length;
    if (n_tag == PYIB_TAG_INT || n_tag == PYIB_TAG_BOOL) {
        take = n < 0 ? 0 : (n < length ? (int32_t)n : length);
    }
    int32_t *order = by_count(id, length);
    double out = pyib_list_new();
    for (int32_t k = 0; k < take; k++) {
        int32_t i = order[k];
        double pair = pyib_list_new();
        pyib_list_append(pair, pyib_dict_key_values[id][i], pyib_dict_key_tags[id][i]);
        pyib_list_append(pair, pyib_dict_values[id][i], pyib_dict_value_tags[id][i]);
        pyib_list_append(out, pair, PYIB_TAG_TUPLE);
    }
    free(order);
    return out;
}

/* `c.total()`. */
double pyib_counter_total(double counter, int32_t *out_tag) {
    int32_t id = pyib_dict_index(counter);
    double sum = 0;
    *out_tag = PYIB_TAG_INT;
    for (int32_t i = 0; i < pyib_dict_lengths[id]; i++) {
        sum += pyib_dict_values[id][i];
        if (pyib_dict_value_tags[id][i] == PYIB_TAG_FLOAT) *out_tag = PYIB_TAG_FLOAT;
    }
    return sum;
}

/* `list(c.elements())`: each key repeated by its count, in insertion order;
 * counts below one contribute nothing. */
double pyib_counter_elements(double counter) {
    int32_t id = pyib_dict_index(counter);
    double out = pyib_list_new();
    for (int32_t i = 0; i < pyib_dict_lengths[id]; i++) {
        double key = pyib_dict_key_values[id][i];
        int32_t key_tag = pyib_dict_key_tags[id][i];
        for (double k = 0; k < pyib_dict_values[id][i]; k++) pyib_list_append(out, key, key_tag);
    }
    return out;
}

/* ------------------------------------------------------------ OrderedDict */

/* `OrderedDict(mapping_or_pairs=None)`. */
double pyib_ordereddict_new(double src, int32_t tag, int32_t *status, double *message) {
    *status = 0;
    double out = pyib_dict_new();
    set_kind(out, KIND_ORDERED);
    fill_from(out, src, tag, status, message);
    return out;
}

/* `od.move_to_end(key, last=True)`. */
void pyib_ordereddict_move_to_end(double dict, double key, int32_t key_tag, double last,
                                  int32_t *status, double *message) {
    *status = 0;
    int32_t id = pyib_dict_index(dict);
    int32_t found = pyib_dict_find(dict, key, key_tag);
    if (pyib_exception_pending()) return;
    if (found < 0) {
        /* KeyError(key): the message is the key's repr, which is what
         * `str(KeyError(key))` shows. */
        *status = -4;
        *message = pyib_repr_of(key, key_tag);
        return;
    }
    double value = pyib_dict_values[id][found];
    int32_t value_tag = pyib_dict_value_tags[id][found];
    double stored_key = pyib_dict_key_values[id][found];
    int32_t stored_tag = pyib_dict_key_tags[id][found];
    pyib_dict_remove_at(dict, found);
    if (last != 0) {
        pyib_dict_store(dict, stored_key, stored_tag, value, value_tag);
        return;
    }
    /* To the front: rebuild with the key first. */
    double rest = pyib_dict_new();
    pyib_dict_update(rest, dict);
    while (pyib_dict_lengths[pyib_dict_index(dict)] > 0) pyib_dict_remove_at(dict, 0);
    pyib_dict_store(dict, stored_key, stored_tag, value, value_tag);
    pyib_dict_update(dict, rest);
    pyib_dict_release(rest);
}

/* `d.popitem()` / `od.popitem(last=True)`: the last (or first) pair, removed. */
double pyib_dict_popitem(double dict, double last, int32_t *status, double *message) {
    *status = 0;
    int32_t id = pyib_dict_index(dict);
    int32_t length = pyib_dict_lengths[id];
    if (length == 0) {
        fail(status, message, -4, kind_of_row(id) == KIND_ORDERED ? "dictionary is empty"
                                                                  : "popitem(): dictionary is empty");
        return 0;
    }
    int32_t at = last != 0 ? length - 1 : 0;
    double pair = pyib_list_new();
    pyib_list_append(pair, pyib_dict_key_values[id][at], pyib_dict_key_tags[id][at]);
    pyib_list_append(pair, pyib_dict_values[id][at], pyib_dict_value_tags[id][at]);
    pyib_dict_remove_at(dict, at);
    return pair;
}

/* ------------------------------------------------------- type and repr */

double pyib_dict_class(double dict) {
    switch (pyib_dict_kind(dict)) {
    case KIND_ORDERED: return PYIB_TYPE_ORDEREDDICT;
    case KIND_DEFAULT: return PYIB_TYPE_DEFAULTDICT;
    case KIND_COUNTER: return PYIB_TYPE_COUNTER;
    default: return PYIB_TYPE_DICT;
    }
}

/* The text around a dict's `{...}`, by kind: `*open` before it, `*close` after,
 * and whether an empty one prints only `open` + `close` (`Counter()`). The
 * defaultdict's factory is rendered by the caller between `open` and the
 * braces, through `*factory`/`*factory_tag`. Returns the kind. */
int32_t pyib_dict_repr_frame(double dict, const char **open, const char **close,
                             double *factory, int32_t *factory_tag) {
    int32_t id = pyib_dict_index(dict);
    int32_t kind = kind_of_row(id);
    *open = ""; *close = "";
    switch (kind) {
    case KIND_ORDERED: *open = "OrderedDict("; *close = ")"; break;
    case KIND_COUNTER: *open = "Counter("; *close = ")"; break;
    case KIND_DEFAULT:
        *open = "defaultdict(";
        *close = ")";
        *factory = factories[id];
        *factory_tag = factory_tags[id];
        break;
    }
    return kind;
}

/* The order a Counter prints its entries in: by count, as `most_common`. The
 * caller frees it. NULL for any other kind, which prints in table order. */
int32_t *pyib_dict_repr_order(double dict) {
    int32_t id = pyib_dict_index(dict);
    if (kind_of_row(id) != KIND_COUNTER) return NULL;
    return by_count(id, pyib_dict_lengths[id]);
}

/* `d.update(src)` in a program that imports `collections`: a Counter adds
 * counts, any other dict takes `src`'s entries (a dict) or pairs. */
void pyib_collections_update(double dict, double src, int32_t tag, int32_t sign,
                             int32_t *status, double *message) {
    *status = 0;
    if (pyib_dict_kind(dict) == KIND_COUNTER) {
        pyib_counter_update(dict, src, tag, sign, status, message);
        return;
    }
    fill_from(dict, src, tag, status, message);
}

/* `a + b` / `a - b` on two Counters, as CPython's `__add__`/`__sub__`: a new
 * Counter keeping only the positive results, `a`'s keys first. `op` 0 is +,
 * 1 is -. NaN-free counts are assumed numbers. Returns -1 (not a Counter
 * pair, or another operator) for the caller's TypeError. */
/* `-c` on a Counter: each count negated, keeping those that come out
 * positive, as `Counter.__neg__` does. -1 when `c` is not a Counter. */
double pyib_counter_negate(double c, int32_t tag) {
    if (tag != PYIB_TAG_DICT || pyib_dict_kind(c) != KIND_COUNTER) return -1;
    double out = pyib_dict_new();
    set_kind(out, KIND_COUNTER);
    int32_t ic = pyib_dict_index(c);
    for (int32_t i = 0; i < pyib_dict_lengths[ic]; i++) {
        double count = -pyib_dict_values[ic][i];
        if (count > 0)
            pyib_dict_store(out, pyib_dict_key_values[ic][i], pyib_dict_key_tags[ic][i], count,
                            pyib_dict_value_tags[ic][i]);
    }
    return out;
}

double pyib_counter_binary(double a, int32_t a_tag, double b, int32_t b_tag, int32_t op) {
    if (a_tag != PYIB_TAG_DICT || b_tag != PYIB_TAG_DICT || (op != 0 && op != 1)) return -1;
    if (pyib_dict_kind(a) != KIND_COUNTER || pyib_dict_kind(b) != KIND_COUNTER) return -1;
    double out = pyib_dict_new();
    set_kind(out, KIND_COUNTER);
    int32_t ia = pyib_dict_index(a), ib = pyib_dict_index(b);
    double sign = op == 0 ? 1 : -1;
    for (int32_t i = 0; i < pyib_dict_lengths[ia]; i++) {
        double key = pyib_dict_key_values[ia][i];
        int32_t key_tag = pyib_dict_key_tags[ia][i];
        int32_t found = pyib_dict_find(b, key, key_tag);
        double other = found >= 0 ? pyib_dict_values[ib][found] : 0;
        bool floaty = pyib_dict_value_tags[ia][i] == PYIB_TAG_FLOAT ||
                      (found >= 0 && pyib_dict_value_tags[ib][found] == PYIB_TAG_FLOAT);
        double count = pyib_dict_values[ia][i] + sign * other;
        if (count > 0) pyib_dict_store(out, key, key_tag, count, floaty ? PYIB_TAG_FLOAT : PYIB_TAG_INT);
    }
    for (int32_t i = 0; i < pyib_dict_lengths[ib]; i++) {
        double key = pyib_dict_key_values[ib][i];
        int32_t key_tag = pyib_dict_key_tags[ib][i];
        if (pyib_dict_find(a, key, key_tag) >= 0) continue;
        double count = sign * pyib_dict_values[ib][i];
        if (count > 0) pyib_dict_store(out, key, key_tag, count, pyib_dict_value_tags[ib][i]);
    }
    return out;
}
