/* pyib runtime.
 *
 * Ordinary C compiled once by `build.rs` into `libpyib_rt.a`, embedded in the
 * pyib binary, and linked into every program pyib compiles. It exists so that
 * runtime behaviour -- string comparison, the string table, string methods --
 * stops being written as LLVM builder calls inside the emitter, where it could
 * only be tested end-to-end by running a compiled program and diffing stdout.
 *
 * The boundary is a C ABI, so the emitter's only knowledge of this file is the
 * signature table in `src/runtime_api.rs`. That table also expands to Rust
 * `extern "C"` declarations, so a function listed there but missing here is a
 * link error in `cargo build`, not a miscompile discovered later.
 *
 * VALUES. The emitter represents a Python value as a `{ double, i32 }` pair --
 * payload and tag. Functions here take and return the payload as `double` even
 * when it is logically an integer id, because that is what the emitter already
 * has in hand at the call site; converting at the boundary would mean a
 * fptoui/uitofp round trip in generated code for no benefit.
 */

#ifndef PYIB_RT_H
#define PYIB_RT_H

#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>

/* ---------------------------------------------------------------- strings */

/* The string table. Every `TAG_STRING` value is an index into these two
 * parallel arrays: a NUL-terminated byte buffer and its length in bytes.
 *
 * Ids are not canonical. The same text can be interned as a compile-time
 * constant *and* rebuilt at runtime, so equal ids imply equal contents but
 * unequal ids imply nothing -- which is why comparison is by content.
 *
 * Compile-time constants occupy ids `0..count` and point at static globals in
 * the generated module, so they are not owned by the table. Runtime strings are
 * malloc'd copies appended above that watermark. Strings are immutable, so
 * buffers are never mutated in place, and nothing is freed -- see DESIGN.md on
 * regions for where that is headed.
 *
 * These are defined here and referenced from generated code as externals, so
 * the runtime and the compiled program share one table.
 */
extern char **pyib_string_ptrs;
extern int32_t *pyib_string_lengths;
/* Character counts, filled lazily; -1 means not yet counted. */
extern int32_t *pyib_string_char_lengths;
extern int32_t pyib_next_string_id;
extern int32_t pyib_string_table_capacity;
/* Ids `0..pyib_string_constant_count` are the compile-time constants, whose
 * buffers the table borrows from static globals rather than owning. Reclamation
 * has to know where they stop; nothing else does. */
extern int32_t pyib_string_constant_count;

/* Report an id that is not a live table entry, and exit.
 *
 * Reaching this is a bug in pyib, not in the compiled program: an id only
 * becomes a table index after the emitter has decided the value's tag, so an
 * out-of-range one means the tag was wrong. `kind` names the table.
 *
 * `cold` measured as making no difference to size, and is kept because it states
 * something true about the function rather than because it bought anything. What
 * checking costs is the compare inside each inlined copy of an accessor, not the
 * layout of the failure path; DESIGN.md records what else was tried. */
#if defined(__GNUC__) || defined(__clang__)
#define PYIB_COLD __attribute__((cold))
#else
#define PYIB_COLD
#endif
PYIB_COLD _Noreturn void pyib_trap_bad_id(const char *kind, int32_t id, int32_t live);
PYIB_COLD _Noreturn void pyib_trap_stack_overflow(const char *unit, int32_t slot,
                                                  int32_t capacity);
PYIB_COLD _Noreturn void pyib_trap_stack_underflow(const char *unit, int32_t slot,
                                                   int32_t capacity);
/* Unlike the three above, this one *is* reachable from Python source: it is a
 * `math` argument the compiled program cannot answer for. */
PYIB_COLD _Noreturn void pyib_trap_math(const char *what);

/* Frame regions -- MEMORY.md Layer 0, implemented in `regions.c`.
 *
 * `enter` returns a mark, `exit` frees everything tracked since it. The mark
 * travels in the generated code rather than on a stack here, so a frame left by
 * an exception leaks its region instead of unbalancing everyone else's. */
int32_t pyib_region_enter(void);
void pyib_region_track(double id, int32_t tag);
void pyib_region_exit(int32_t mark);

/* What a region exit costs each table. Defined beside the table they empty, so
 * the column layout stays that file's business and `regions.c` only decides
 * *when*. Not in `RUNTIME_API`: generated code never calls one directly. */
void pyib_list_release(int32_t id);
void pyib_dict_release(int32_t id);
void pyib_str_release(int32_t id);

/* An id payload as a table index -- strings here, and the list/dict/exception
 * tables further down, which are all indexed the same way. The emitter converts
 * with fptoui, so ids are unsigned; they are dense and small, and never
 * negative.
 *
 * Shared rather than repeated per file: four translation units index these
 * tables now, and a cast that disagreed between them would corrupt quietly.
 *
 * `live` is the table's id watermark. Checking against it is what keeps a wrong
 * tag from becoming an arbitrary read inside the user's binary -- the single
 * biggest hazard in having the runtime be C, and the reason this is a checked
 * accessor rather than a bare cast. See DESIGN.md, *The runtime stays C*.
 * A program whose tables were never allocated has `live == 0`, so a tag that
 * cannot occur in it traps here rather than dereferencing a null table. */
static inline int32_t pyib_id_index(double id, const char *kind, int32_t live) {
    int32_t index = (int32_t)(uint32_t)id;
    /* One unsigned compare rather than `index < 0 || index >= live`: a payload
     * too large for int32 wraps to a negative index, and reading that as
     * unsigned puts it above any watermark. Halves the check, and this inlines
     * into every caller of the runtime, so the halving is worth having. */
    if ((uint32_t)index >= (uint32_t)live) {
        pyib_trap_bad_id(kind, index, live);
    }
    return index;
}

static inline const char *pyib_str_buffer(double id) {
    return pyib_string_ptrs[pyib_id_index(id, "string", pyib_next_string_id)];
}

static inline int32_t pyib_str_length(double id) {
    return pyib_string_lengths[pyib_id_index(id, "string", pyib_next_string_id)];
}

/* Install the compile-time constants. `data` and `lengths` are static arrays in
 * the generated module; the table borrows the pointers rather than copying. */
void pyib_str_table_init(const char *const *data, const int32_t *lengths, int32_t count);

/* Copy `length` bytes into a fresh NUL-terminated buffer, append it, and return
 * the new id. The one allocation point for runtime strings. */
double pyib_str_new(const char *data, int32_t length);

/* String buffers and list columns are allocated by the pool in runtime/pool.h,
 * which the files that use it include directly -- its fast paths are inline, so
 * it is a header rather than a set of declarations here.
 *
 * `bytes` of storage for a string buffer, from the size-classed pool in
 * strings.c rather than from `malloc`. Every buffer that will be handed to
 * `pyib_str_adopt` has to come from here -- the pool tags each block with its
 * size class so that `pyib_str_release` can return it, and a `malloc`ed buffer
 * would be freed by reading four bytes that were never written.
 *
 * In `RUNTIME_API` because generated code allocates string buffers too: the
 * emitter builds substrings, `os.getcwd` and pathlib results in place. */
char *pyib_str_alloc(int32_t bytes);

/* Append a buffer the table takes ownership of, without copying it. Internal to
 * the runtime -- not in `RUNTIME_API`, because generated code has no business
 * handing raw pointers across. A builder that has already sized and filled its
 * output uses this so the operation stays at one allocation; handing the same
 * buffer to `pyib_str_new` would copy it into a second. */
double pyib_str_adopt(char *buffer, int32_t length);

/* Characters, not bytes -- what `len()` wants. The table stores bytes, so this
 * counts UTF-8 lead bytes. See the definition for why the field is bytes. */
int32_t pyib_str_char_count(double id);

/* The `index`-th character as a fresh one-character string. `index` counts
 * characters and must already be in range. */
double pyib_str_char_at(double subject, int32_t index);

/* Content equality. Equal ids short-circuit; otherwise length then memcmp. */
bool pyib_string_eq(double lhs, double rhs);

/* Three-way lexicographic ordering for `<` `<=` `>` `>=`. Bytes compare
 * unsigned, so this is ASCII-only -- consistent with the byte-based `len()`. */
int32_t pyib_string_cmp(double lhs, double rhs);

/* --------------------------------------------------------- string methods */
/* All of these are ASCII-only and take/return string ids as doubles. */

bool pyib_str_startswith(double subject, double affix);
bool pyib_str_endswith(double subject, double affix);
double pyib_str_lower(double subject);
double pyib_str_upper(double subject);
/* `left`/`right` select strip / lstrip / rstrip. The `_ws` form trims ASCII
 * whitespace; the `_chars` form trims any byte appearing in `chars`. */
double pyib_str_strip_ws(double subject, bool left, bool right);
double pyib_str_strip_chars(double subject, double chars, bool left, bool right);
double pyib_str_replace(double subject, double from, double to);
/* Number of non-overlapping occurrences, as a number payload. */
double pyib_str_count(double subject, double needle);
/* Byte offset of the first occurrence, or -1. The caller raises ValueError. */
double pyib_str_find(double subject, double needle);

/* Concatenation, and the number rendering `str(n)` and f-strings share. */
double pyib_str_concat(double lhs, double rhs);
double pyib_str_from_number(double value);

/* Every number pyib renders goes through here, whether it is becoming a string
 * or being printed straight out -- one definition so the two cannot drift.
 * Writes a NUL-terminated shortest-round-trip rendering and returns its length
 * in bytes, never more than 24 of them: sign, seventeen digits, point,
 * exponent marker, its sign and three digits. The buffer is round rather than
 * snug because callers `malloc` it. Not in `src/runtime_api.rs`, since the
 * emitter calls `pyib_str_from_number` and never this directly. */
#define PYIB_NUMBER_BUFFER 32
int32_t pyib_format_number(char *out, double value);

/* The same for a Python `int`, which needs no shortest-form search: the value
 * is integral, so its digits are its digits. Split out from the above because
 * the two now render differently -- `42` against `42.0` -- which is the whole
 * observable point of having separate tags. */
int32_t pyib_format_int(char *out, double value);

/* ------------------------------------------------------------------- math */

/* `math.factorial`, exactly, or a trap.
 *
 * Here rather than in the emitter because it is a loop, and here rather than in
 * libm because libm has no such function -- `tgamma` is the float version and
 * rounds. It is also the one `math` member that can leave the range a double
 * counts exactly in: 19! is already past 2^53. Refusing there is the bargain
 * `emit_integer_range_check` makes for `*`, applied to the same arithmetic
 * under a different name.
 *
 * A negative or non-integral argument is a ValueError in CPython; the runtime
 * cannot raise one, so it traps with a message that says which. */
double pyib_math_factorial(double n);

/* One substitution into a constant template: `prefix + str(arg) + suffix`. The
 * halves are pointers into the generated module, not string ids; `extra_chars`
 * is their combined length in characters. See the definition for why both. */
double pyib_str_format(const char *prefix, int32_t prefix_len, double arg, const char *suffix,
                       int32_t suffix_len, int32_t extra_chars);

/* The two that cross into the list tables: `split` returns a fresh list of
 * pieces, `join` consumes one. Declared after the id tables below in spirit --
 * they are here because they are string methods. */
double pyib_str_split(double subject, double separator);
double pyib_str_join(double separator, double items);

/* `int(s)` / `float(s)`. Writes the value through `out` and returns whether the
 * whole string was a valid literal; a partial parse is a ValueError in CPython,
 * which the emitter raises on a false return. */
bool pyib_str_parse_number(double subject, bool want_int, double *out);

/* Install the ids of "None", "True" and "False". Called once from `main`
 * alongside `pyib_str_table_init`; `pyib_str_of` needs them to render a None or
 * a bool as a table id rather than as text. */
void pyib_str_wellknown_init(int32_t none_id, int32_t true_id, int32_t false_id);

/* `str(x)` for a tag only known at runtime, as a string id. The compile-time
 * cases stay in the emitter, where the dispatch folds to one arm. */
double pyib_str_of(double value, int32_t tag);

/* ------------------------------------------------------------------- tags */

/* The tag half of a value. These must agree with `src/compiler/types.rs`; the
 * `tags_match_the_runtime_header` test in `src/runtime_api.rs` asserts it, so a
 * renumbering on either side fails `cargo test` rather than silently sending a
 * value down the wrong arm here. */
#define PYIB_TAG_FLOAT 0
#define PYIB_TAG_BOOL 1
#define PYIB_TAG_RANGE 2
#define PYIB_TAG_SLICE 3
#define PYIB_TAG_STRING 4
#define PYIB_TAG_LIST 5
#define PYIB_TAG_DICT 6
#define PYIB_TAG_TUPLE 7
#define PYIB_TAG_EXCEPTION 8
#define PYIB_TAG_EXC_CLASS 9
#define PYIB_TAG_NONE 10
#define PYIB_TAG_OBJECT 11
#define PYIB_TAG_PATH 12
#define PYIB_TAG_CLASS 13
#define PYIB_TAG_FILE 14
#define PYIB_TAG_GENERATOR 15
#define PYIB_TAG_ARGPARSER 16
#define PYIB_TAG_UNSET 17
/* A Python `int`. The payload is a `double` like PYIB_TAG_FLOAT's -- the split
 * is of *type*, not of storage, which is what keeps mixed arithmetic free. See
 * `TAG_INT` in src/compiler/types.rs. */
#define PYIB_TAG_INT 18

/* ----------------------------------------------------------- id tables */

/* The list and dict tables are defined in `containers.c`, like the string table
 * above, and the generated module declares them as externals. Both are
 * two-level and indexed the same way: `pyib_list_value_ptrs[id][index]` is one
 * element's payload and `pyib_list_tag_ptrs[id][index]` its tag. Lists and
 * tuples share the list tables; the tag on the value is what tells them apart.
 *
 * The exception columns further down are still the other way round -- defined by
 * the module, declared here -- because `exceptions.rs` has not moved yet. That
 * asymmetry is temporary; DESIGN.md stages the rest.
 */
extern double **pyib_list_value_ptrs;
extern int32_t **pyib_list_tag_ptrs;
extern int32_t *pyib_list_lengths;
extern int32_t *pyib_list_capacities;
extern int32_t pyib_list_table_capacity;

extern double **pyib_dict_key_values;
extern int32_t **pyib_dict_key_tags;
extern double **pyib_dict_values;
extern int32_t **pyib_dict_value_tags;
extern int32_t *pyib_dict_lengths;
extern int32_t *pyib_dict_capacities;
extern int32_t pyib_dict_table_capacity;

/* Exception instances: parallel columns indexed by instance id. `messages` and
 * `args` hold a string id and a tuple id respectively. Still defined by the
 * generated module. */
extern int32_t *pyib_exc_codes;
extern int32_t *pyib_exc_messages;
extern int32_t *pyib_exc_args;

/* The id watermark for each table: one past the highest id handed out, so an id
 * is live exactly when it is below. These are what `pyib_id_index` checks
 * against. Ids are never reused, so these only grow. */
extern int32_t pyib_next_list_id;
extern int32_t pyib_next_dict_id;
extern int32_t pyib_next_exc_id;

/* Allocate a fresh empty container and return its id. Grows the outer table
 * when the id is past its end. */
int32_t pyib_list_new(void);
int32_t pyib_dict_new(void);

/* Make room to write at `index`, growing the element buffers if needed. `id` is
 * the container's payload, so it goes through the checked accessor. */
void pyib_list_reserve(double id, int32_t index);
void pyib_dict_reserve(double id, int32_t index);

/* Append one tagged value, growing the buffers if needed. */
void pyib_list_append(double id, double value, int32_t tag);

/* An instance's attribute storage: `count` slots, every one PYIB_TAG_UNSET.
 *
 * The columns are indexed by the returned id and by the slot `assign_attribute_slots`
 * fixed at compile time. There is no key column and no probe table -- attribute
 * names are static, so nothing ever looks one up by name at run time. */
extern double **pyib_slot_values;
extern int32_t **pyib_slot_tags;
extern int32_t pyib_next_slots_id;
int32_t pyib_slots_new(int32_t count);
void pyib_slots_release(int32_t id);
void pyib_slots_free_all(void);

/* Scans, both by `pyib_deep_equal`, which is what makes them agree with `==`.
 * `count` backs `xs.count(x)` and `x in xs`; `find` backs `xs.index(x)` and
 * returns -1 when absent, leaving the ValueError to the caller the way
 * `pyib_str_find` does. */
double pyib_list_count(double id, double needle, int32_t needle_tag);
double pyib_list_find(double id, double needle, int32_t needle_tag);

/* Index of `key`, or -1 -- the same 32 bits as the `u32::MAX` sentinel the
 * emitter compares against. A probe of the dict's index table, not a scan. */
int32_t pyib_dict_find(double id, double key, int32_t key_tag);

/* Insert or overwrite `key`. The only way an entry enters a dict, which is what
 * lets the index table and the hash column be maintained in one place -- the
 * emitter used to write the columns itself. Insertion order is preserved: a new
 * key appends, an existing one is updated where it already sits. */
void pyib_dict_store(double id, double key, int32_t key_tag, double value, int32_t value_tag);

/* Hash agreeing with `pyib_deep_equal`; see the note above the definition in
 * equal.c. Exposed for the test that checks the two agree. */
int32_t pyib_hash_value(double value, int32_t tag);

/* Three-way ordering agreeing with `pyib_deep_equal`: two strings by content,
 * anything else by payload. Backs `sort`, and `<`/`>` on a runtime tag. */
int32_t pyib_value_cmp(double lhs, int32_t lhs_tag, double rhs, int32_t rhs_tag);

/* `xs.sort()` and `xs.reverse()`, both in place. The sort is stable, which
 * matters because the ordering above calls `1` and `True` equal. */
void pyib_list_sort(double id);
void pyib_list_reverse(double id);

/* Whole-list scans. Both report a tag through `out_tag`: `min_max` because the
 * winner may be a string, and `sum` because summing ints gives an int and
 * summing anything else gives a float -- a distinction the caller cannot make
 * for itself, since it depends on every element. */
double pyib_list_sum(double id, int32_t *out_tag);
double pyib_list_min_max(double id, bool want_max, int32_t *out_tag);

/* Build a fresh list: a copy (optionally reversed), or a dict's key, value or
 * item column. The caller tags the result, which is what lets one copy serve
 * both `list(xs)` and `tuple(xs)`. */
int32_t pyib_list_copy(double id, bool reverse);
void pyib_list_extend(double list, double source);
int32_t pyib_dict_keys_or_values(double id, bool want_keys);
int32_t pyib_dict_items(double id);

/* Shift to open or close a gap at `index`, backing `insert` / `remove` / `pop`.
 * The index is the caller's, already checked -- see the note at the definition. */
void pyib_list_insert_at(double id, int32_t index, double value, int32_t tag);
void pyib_list_delete_at(double id, int32_t index);

/* Release every buffer and reset the table to empty. Only reachable from the
 * emitter's end-of-unit cleanup, which runs when nothing can still hold an id. */
void pyib_list_free_all(void);
void pyib_dict_free_all(void);

/* Named for the tables above, so a trap message says which one. */
static inline int32_t pyib_list_index(double id) {
    return pyib_id_index(id, "list", pyib_next_list_id);
}

static inline int32_t pyib_dict_index(double id) {
    return pyib_id_index(id, "dict", pyib_next_dict_id);
}

static inline int32_t pyib_exc_index(double id) {
    return pyib_id_index(id, "exception", pyib_next_exc_id);
}

/* Class names by code, for `repr()` and the uncaught-exception report. The
 * table is program-specific -- user-defined subclasses get codes appended after
 * the builtins -- so the generated module emits it and this reads it. Code 0 is
 * unused; a code at or past the count renders as "BaseException". */
extern const char *const pyib_exc_class_names[];
extern const int32_t pyib_exc_class_count;

/* ------------------------------------------------------- print and equal */

/* Print one value with no separator and no trailing newline.
 *
 * `repr` selects repr() semantics over str(): strings are quoted, a Path shows
 * as `PosixPath('...')`, and an exception as `ValueError('boom')`. CPython uses
 * repr() for container elements and str() at the top level, so the recursion
 * into elements below always passes 1 while `print()` passes 0.
 *
 * Recursion happens here rather than in the emitter because an element's tag is
 * only known at runtime -- emitting the nested dispatch inline would not
 * terminate. */
void pyib_print_value(double value, int32_t tag, int32_t repr);

/* Structural equality, the `==` Python means: `[1, 2] == [1, 2]` is true for
 * two distinct lists, and nesting is unbounded.
 *
 * Floats, ints and bools compare across their three tags, so `1 == True` and
 * `1 == 1.0`. Everything
 * else must carry the same tag, so `None == 0` and `[1] == (1,)` are both
 * false. Strings and paths compare by content, sequences element-wise, dicts
 * key-by-key regardless of order; anything else compares by payload, which is
 * identity -- Python's default `__eq__`. */
bool pyib_deep_equal(double lhs, int32_t lhs_tag, double rhs, int32_t rhs_tag);

#endif /* PYIB_RT_H */
