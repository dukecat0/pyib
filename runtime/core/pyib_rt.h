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
/* For the `memcpy` in `pyib_hash_double` below -- the type pun a double's bits
 * have to go through to be mixed. */
#include <string.h>

/* The id encoding -- an index and a generation in one payload -- lives in its
 * own header now that it is widening. Every runtime file sees it through this
 * include, and the table columns it declares are grown beside the existing ones
 * in strings.c and containers.c. */
#include "pyib_id.h"
#include "gc_debt.h"

/* The array table -- runtime/arrays.c. Its own header because it is checked on
 * its own against numpy (tests/fuzz_numpy_arrays.py), which a header pulling in
 * the whole runtime would prevent. */
#include "arrays.h"
#include "numpy_dtype.h"

/* Source-compatible C extension calls use copied values; capi/pyib_capi.h
 * owns the C embedding API. Failures at this Python boundary terminate. */
double pyib_capi_call(double module, int32_t module_tag, double name,
                      int32_t name_tag, double arguments, int32_t arguments_tag,
                      int32_t *out_tag);
double pyib_capi_call_keywords(double module, int32_t module_tag, double name,
                               int32_t name_tag, double arguments, int32_t arguments_tag,
                               double keywords, int32_t keywords_tag, int32_t *out_tag);
double pyib_capi_call_numpy(double module, int32_t module_tag, double name,
                            int32_t name_tag, double arguments, int32_t arguments_tag,
                            double keywords, int32_t keywords_tag, int32_t *out_tag);
double pyib_capi_scalar_operand(double value, int32_t tag, int32_t *out_tag);
double pyib_capi_call_numpy_typed(double module, int32_t module_tag, double name,
                                 int32_t name_tag, double arguments, int32_t arguments_tag,
                                 double keywords, int32_t keywords_tag, double array_dtypes,
                                 int32_t dtypes_tag, int32_t *out_tag);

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
 * copies appended above that watermark. Strings are immutable, so buffers are
 * never mutated in place; a runtime string's buffer *and* its row are given
 * back when the region that made it ends, and the row is handed out again with
 * a new generation. A constant's is not -- `pyib_str_release` refuses ids below
 * the watermark, which is what keeps a `.rodata` address out of the pool.
 *
 * These are defined here and referenced from generated code as externals, so
 * the runtime and the compiled program share one table.
 */
extern char **pyib_string_ptrs;
extern int32_t *pyib_string_lengths;
/* Character counts, filled lazily; -1 means not yet counted. */
extern int32_t *pyib_string_char_lengths;
/* Content hashes, filled lazily by `pyib_hash_value`; 0 means not yet hashed.
 *
 * The licence is the paragraph above: a buffer is never mutated in place, so a
 * row's hash is a property of the row for as long as that occupant lives. A
 * released row is reset to 0 and the next occupant hashes itself.
 *
 * 0 as the "not yet" mark rather than a fourth column of flags. A string whose
 * hash really is 0 is stored as 1 instead, which is still a function of the
 * content alone -- the obligation `pyib_hash_value` carries is that equal
 * values hash alike, and both of them take the same detour. */
extern uint32_t *pyib_string_hashes;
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

/* Frame regions -- DESIGN.md#memory Layer 0, implemented in `regions.c`.
 *
 * `enter` returns a mark, `exit` frees everything tracked since it. The mark
 * travels in the generated code rather than on a stack here, so a frame left by
 * an exception leaks its region instead of unbalancing everyone else's. */
int32_t pyib_region_enter(void);
void pyib_region_track(double id, int32_t tag);
/* A list whose *elements* the frame owns too, so the exit frees them before the
 * list itself.
 *
 * DESIGN.md#memory's second open leak. A region frees a container's row and buffers
 * and never its elements, because an element is ordinarily owned by the site
 * that made it -- but `"a:b".split(":")` builds its pieces itself, so nothing
 * else names them and nothing else can free them. The compiler decides which
 * containers those are: `escape::deep_owned` proves that every element read out
 * of one dies with the region, and only then is this the call that tracks it.
 *
 * The value still arrives under `PYIB_TAG_LIST` for the collector, which marks
 * a list by walking its elements and so keeps them exactly as long as the
 * region does. The difference is only what the *exit* frees. */
void pyib_region_track_deep(double id);
/* An instance, tracked by the id of its attribute storage rather than by its
 * own. The slots table is the runtime's; the object table is the module's, so
 * this is the form of an instance `regions.c` can free without naming a column
 * only a program with a class in it emits. */
void pyib_region_exit(int32_t mark);

/* What a region exit costs each table. Defined beside the table they empty, so
 * the column layout stays that file's business and `regions.c` only decides
 * *when*. Not in `RUNTIME_API`: generated code never calls one directly.
 *
 * Each takes a *packed* id, and each does two things with it: free the row's
 * buffers, and hand the row back -- generation bumped, index pushed onto the
 * table's free list. Stage 3 did only the first. */
void pyib_list_release(double packed);
void pyib_dict_release(double packed);
void pyib_str_release(double packed);
void pyib_register_exception_state(const int32_t *state);
bool pyib_exception_pending(void);
double pyib_list_imul(double list, double count);
double pyib_list_iadd(double a, double b, int32_t tag);
double pyib_set_inplace(double lhs, double rhs, int32_t rhs_tag, int32_t op);
/* Private regex table lifecycle. Trace callbacks visit retained tagged values. */
void pyib_re_gc_begin(void);
double pyib_re_compile(double pattern, int32_t flags);
double pyib_re_search(double pattern, double subject);
double pyib_re_start(double match, double which, int32_t is_name);
double pyib_re_pattern_source(double pattern);
double pyib_re_group(double match, double which, int32_t is_name);
double pyib_re_group_count(double pattern);
void pyib_re_gc_trace(double value, int32_t tag,
                       void (*visit)(void *, double, int32_t), void *context);
int32_t pyib_re_gc_sweep(void);

/* ------------------------------------------------------------------- ids */

/* The id layout -- 32 bits of index under 21 of generation, in one double -- is
 * in runtime/pyib_id.h, along with the helpers that pack and unpack it. This
 * file's job is the *checked* accessor below: turning a payload into a row
 * index and refusing the ones that do not name a live occupant. DESIGN.md#memory
 * Layer 1. */

/* An id payload as a table index, checked against the table's watermark and,
 * for a table that recycles rows, its generation column.
 *
 * `live` is the table's id watermark. Checking against it is what keeps a wrong
 * tag from becoming an arbitrary read inside the user's binary -- the single
 * biggest hazard in having the runtime be C, and the reason this is a checked
 * accessor rather than a bare cast. See DESIGN.md, *The runtime stays C*. A
 * program whose tables were never allocated has `live == 0`, so a tag that
 * cannot occur in it traps here rather than dereferencing a null table.
 *
 * The generation compare is the one the pre-widening accessor did, done with
 * the widened helpers now: an id was issued against a specific occupant of its
 * row, and `gens[index]` says which occupant the row wears today. A table that
 * never recycles -- exceptions -- has no generation column, so `gens` is NULL
 * there and the watermark is the whole check. `||` short-circuits, so the
 * column is only read after the index is known to be in range.
 *
 * One unsigned compare rather than `index < 0 || index >= live`: the low bits
 * of a payload read as unsigned, so anything too large for the table lands
 * above its watermark in one test. Halves the check, and this inlines into
 * every caller of the runtime, so the halving is worth having. */
static inline int32_t pyib_id_index_checked(double id, const char *kind, int32_t live,
                                            const uint32_t *gens) {
    uint32_t index = pyib_id_index_of(id);
    if (index >= (uint32_t)live || (gens != NULL && gens[index] != pyib_id_gen_of(id))) {
        pyib_trap_bad_id(kind, (int32_t)index, live);
    }
    return (int32_t)index;
}

static inline int32_t pyib_str_index(double id) {
    return pyib_id_index_checked(id, "string", pyib_next_string_id, pyib_string_gens);
}

static inline const char *pyib_str_buffer(double id) {
    return pyib_string_ptrs[pyib_str_index(id)];
}

static inline int32_t pyib_str_length(double id) {
    return pyib_string_lengths[pyib_str_index(id)];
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

/* ------------------------------------------------------------ open files */

/* Files open for writing -- runtime/files.c. A `PYIB_TAG_WFILE` payload indexes
 * this table; a *read* file is not here at all, because reading slurps the
 * contents and hands back a string id.
 *
 * Deliberately not in this header's usual pattern of exposing a table's
 * columns: the column is `FILE **`, and declaring it here would put <stdio.h>
 * in every runtime file that includes this one. Nothing outside files.c has any
 * business reaching a handle, so only the three operations cross. */
double pyib_file_open_write(double path_id, int32_t append);
double pyib_file_write(double file_id, double text_id);
double pyib_file_standard(int32_t descriptor);
void pyib_file_flush(double file_id);
double pyib_file_fileno(double file_id);
double pyib_file_isatty(double file_id);
void pyib_file_writelines(double file_id, double list_id);
void pyib_file_close(double file_id);
/* Text-mode newline translation, applied to a buffer a read just filled: `\r\n`
 * and a bare `\r` become `\n`, in place, and the new length is returned. */
int32_t pyib_newline_translate(char *data, int32_t length);

/* The `index`-th character as a fresh one-character string. `index` counts
 * characters and must already be in range. */
double pyib_str_char_at(double subject, int32_t index);

/* `s[start:end:step]`, over characters -- the one shape every slice lowers
 * to. Bounds are CPython's: negatives wrap once then clamp into range,
 * omitted bounds mean the walk's natural end (`*_none` flags), and a zero
 * step is the ValueError that arrives here as a trap. See strings.c. */
double pyib_str_slice(double subject, double start, bool start_none,
                      double end, bool end_none,
                      double step, bool step_none);

/* Content equality. Equal ids short-circuit; otherwise length then memcmp. */
bool pyib_string_eq(double lhs, double rhs);

/* Three-way lexicographic ordering for `<` `<=` `>` `>=`. Bytes compare
 * unsigned. For valid UTF-8 this also orders Unicode code points. */
int32_t pyib_string_cmp(double lhs, double rhs);

/* --------------------------------------------------------- string methods */
/* UTF-8 operations take/return string handles as doubles. */

bool pyib_str_startswith(double subject, double affix);
bool pyib_str_endswith(double subject, double affix);
/* Exact UTF-8 affix removal. Returns a fresh string even on a miss. */
double pyib_str_removeprefix(double subject, double affix);
double pyib_str_removesuffix(double subject, double affix);
double pyib_str_casefold(double subject);
double pyib_str_isidentifier(double subject);
double pyib_str_expandtabs(double subject, int32_t tabsize);
double pyib_str_translate(double subject, double table, int32_t table_tag);
double pyib_str_search_range(double subject, double needle, double start, double end, int32_t mode);
double pyib_str_lower(double subject);
double pyib_str_upper(double subject);
double pyib_str_title(double subject);
double pyib_str_capitalize(double subject);
double pyib_str_swapcase(double subject);
double pyib_str_isalpha(double subject);
double pyib_str_isdecimal(double subject);
double pyib_str_isdigit(double subject);
double pyib_str_isnumeric(double subject);
double pyib_str_isalnum(double subject);
double pyib_str_isspace(double subject);
double pyib_str_islower(double subject);
double pyib_str_isupper(double subject);
double pyib_str_istitle(double subject);
double pyib_str_isascii(double subject);
double pyib_str_isprintable(double subject);
int32_t pyib_next_code_point(const char *s, int32_t length, int32_t at, uint32_t *cp);
bool pyib_cp_is(uint32_t cp, int32_t which);
uint32_t pyib_cp_simple_case(uint32_t cp, bool upper);
bool pyib_code_point_printable(uint32_t cp);
/* `left`/`right` select strip / lstrip / rstrip. The `_ws` form trims ASCII
 * whitespace; the `_chars` form trims any byte appearing in `chars`. */
double pyib_str_strip_ws(double subject, bool left, bool right);
double pyib_str_strip_chars(double subject, double chars, bool left, bool right);
double pyib_str_replace_count(double subject, double from, double to, int32_t limit);
double pyib_str_split_full(double subject, double separator, bool has_separator, int32_t limit, bool reverse);
double pyib_str_replace(double subject, double from, double to);
/* Splitting around a separator: `partition`/`rpartition` return a 3-piece list
 * id the emitter tags `TAG_TUPLE`; `splitlines` drops (or keeps, with
 * `keepends`) each line terminator; `rsplit` is `split` scanned from the right. */
double pyib_str_partition(double subject, double sep);
double pyib_str_rpartition(double subject, double sep);
double pyib_str_splitlines(double subject, bool keepends);
/* Iterating a read-open file: the snapshot split on newlines, ends kept. */
double pyib_str_file_lines(double subject);
double pyib_str_rsplit(double subject, double separator);
/* Padding family. `width` is a *character* count, so non-ASCII pads by more
 * than its byte length would suggest; the optional `pad` is a string id the
 * caller passes along with a `has_pad` flag (no sentinel id for "none"). */
double pyib_str_center(double subject, int32_t width, bool has_pad, double pad);
double pyib_str_ljust(double subject, int32_t width, bool has_pad, double pad);
double pyib_str_rjust(double subject, int32_t width, bool has_pad, double pad);
double pyib_str_zfill(double subject, int32_t width);
/* Number of non-overlapping occurrences, as a number payload. */
double pyib_str_count(double subject, double needle);
/* Internal byte offset for membership tests; public searches use character bounds. */
double pyib_str_find(double subject, double needle);

/* Concatenation, and the number rendering `str(n)` and f-strings share. */
double pyib_str_concat(double lhs, double rhs);
double pyib_str_repeat(double subject, int32_t count);
double pyib_str_from_number(double value);
/* `"%f" % v`: the fixed-point conversion, libc's `%.*f` with the precision the
 * template named (six when it named none). */
double pyib_str_percent_fixed(double value, int32_t precision);
/* `"%i" % v` / `"%d" % v`: the integer conversion, the operand truncated toward
 * zero the way `int()` converts it. */
double pyib_str_percent_int(double value);
/* `"%x"`/`"%X"`/`"%o"` and alternate `"%#x"`/`"%#X"`/`"%#o"` conversions. */
double pyib_str_percent_radix(double value, int32_t tag, int32_t conv, int32_t alt);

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
 * halves are pointers into the generated module, not string ids. */
double pyib_str_format(const char *prefix, int32_t prefix_len, double arg, const char *suffix,
                       int32_t suffix_len);

/* The two that cross into the list tables: `split` returns a fresh list of
 * pieces, `join` consumes one. Declared after the id tables below in spirit --
 * they are here because they are string methods. */
double pyib_str_split(double subject, double separator);
/* `s.split()` with no separator: runs of whitespace, empty pieces dropped. */
double pyib_str_split_whitespace(double subject);
double pyib_str_join(double separator, double items);
/* `json.loads` (runtime/json.c): the decoded value, its tag in `*out_tag`;
 * or -1 (ValueError) / -2 (TypeError) there and the message id in `*message`. */
double pyib_json_loads(double text, int32_t text_tag, int32_t *out_tag, double *message);
double pyib_json_dumps(double value, int32_t tag, double indent, int32_t indent_tag,
                       double sort_keys, double ensure_ascii, double separators, int32_t separators_tag,
                       int32_t *status, double *message);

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
double pyib_str_subclass(double text, int32_t class_index);
int32_t pyib_str_type_id(double value);
double pyib_instance_class(double value, int32_t tag);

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
/* A file open for *writing*. The payload indexes runtime/files.c's handle
 * table, where PYIB_TAG_FILE's payload is a string id -- the whole contents,
 * because reading slurps. Two tags rather than one because the payloads mean
 * different things and every reader of a file value has to know which. */
#define PYIB_TAG_WFILE 19
/* A `csv.writer` or `csv.DictWriter`. The payload indexes runtime/csv.c's
 * writer table, which holds the file it writes to and, for a DictWriter, the
 * field order -- two things, where a payload is one number. */
#define PYIB_TAG_CSVWRITER 20
/* A function held as a value. The payload is a *compile-time* index over the
 * program's plain functions, which a `CallValue` dispatch switches on -- the
 * same shape `PYIB_TAG_CLASS` uses for a class held as a value. */
#define PYIB_TAG_FUNCTION 21
/* A `set`. The payload is an id into the tables in runtime/sets.c, which are
 * laid out like CPython's `setobject.c` rather than like the dict next door --
 * a set has no insertion order to preserve, only the slot order its hashes
 * produce, and reproducing that order is what lets `print({8, 1})` agree with
 * CPython. See the header comment there. */
#define PYIB_TAG_SET 22
/* A `numpy` array. The payload is an id into the table in runtime/arrays.c, and
 * unlike every other container here the *elements* are not pyib values: they
 * are a dense buffer of one C type, which is what makes an array an array. So
 * the collector walks no elements when it marks one -- what it must walk
 * instead is the `base` link, because a view shares its base's buffer and
 * owns nothing itself. See DESIGN.md, *Arrays*. */
#define PYIB_TAG_ARRAY 23
/* A *closure*: a function value carrying the cells it captured. The payload is
 * a list id, and the list is `[function index, cell, cell, ...]` -- so as far
 * as the runtime is concerned this is a list, and every place that walks one
 * has to walk this too. The collector is where that matters: a closure held in
 * a module global is a root like any other, and marking it as nothing left its
 * row to be swept while it was still callable. See DESIGN.md, *Calling a value
 * the lattice could not settle*, and TAG_CLOSURE in src/compiler/types.rs. */
#define PYIB_TAG_CLOSURE 24
/* A Tk widget. The payload is an id into the Tcl path-name table in
 * `runtime/tcl.c` (`.`, `.w0`, ...), like a list row. `DESIGN.md#tkinter` has the
 * design; Stage 1 needs only `Tk`, `Label`, `pack` and `mainloop`. */
#define PYIB_TAG_WIDGET 25
/* A Tk variable (`StringVar` etc.). The payload is an id into the Tcl
 * variable table in `runtime/tcl.c` (`PY_VAR0`...). `DESIGN.md#roadmap` 5.1. */
#define PYIB_TAG_VAR 26
/* Display-free Tcl and variable traces. Callback names are opaque strings. */
double pyib_tcl_new(void);
void pyib_register_trace_dispatch(void *dispatch);
double pyib_var_new(double value, int32_t tag, bool has_master);
double pyib_var_get(double var);
void pyib_var_set(double var, double value, int32_t tag);
double pyib_var_trace_add(double var, double mode, int32_t mode_tag, double callback, int32_t callback_tag);
double pyib_var_trace_info(double var);
void pyib_var_trace_remove(double var, double mode, int32_t mode_tag, double command, int32_t command_tag);

/* An `enum` member. The payload is a packed `(class_index << 16) | member_index`
 * stored as a `double` (exact under 2^53). `DESIGN.md#enums` Stage 1. */
#define PYIB_TAG_ENUM 27
#define PYIB_TAG_IMAGE 28
#define PYIB_TAG_NUMPY_DTYPE 33
/* (29 is TAG_NAMESPACE on the Rust side, which never crosses the boundary.) */
/* A Python `complex`. The payload is an id into the complex table in
 * `runtime/containers.c` -- two number columns, no buffer -- so it recycles
 * exactly like a range row does. */
#define PYIB_TAG_COMPLEX 30
#define PYIB_TAG_BYTES 34
/* A heap-backed Python int. The payload is an exact generation-checked id,
 * never the integer's numeric value. Keep it out of f64 numeric fast paths. */
#define PYIB_TAG_BIGINT 35
#define PYIB_TAG_NOTIMPLEMENTED 36
#define PYIB_TAG_BYTEARRAY 37
#define PYIB_TAG_MEMORYVIEW 38
#define PYIB_TAG_MODULE 39
#include "bigint.h"
void pyib_gc_note_allocation(size_t bytes);
void pyib_gc_note_object_allocation(void);

/* A compiled regular expression. The payload indexes the pattern table in
 * `runtime/regex.c`, which holds the NFA program the Thompson simulation runs
 * -- a `re.compile` result has to outlive the call that built it. */
#define PYIB_TAG_PATTERN 31
/* One match. The payload indexes the match table beside it: the subject, the
 * pattern it came from, and the capture slots. */
#define PYIB_TAG_MATCH 32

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

/* Ranges: three flat `double` columns indexed by a row id that is the range's
 * payload -- `pyib_range_starts[id]` etc. Recycled through a free list and
 * generationed like the containers above (see containers.c). */
extern double *pyib_range_starts;
extern double *pyib_range_ends;
extern double *pyib_range_steps;
extern uint32_t *pyib_range_gens;
/* `PYIB_RANGE_LIVE` while the row is in use, otherwise the next free row (-1
 * ends the list). The column the free list is threaded through, and the one
 * thing that tells a live row from a dead one -- a range owns no buffer whose
 * NULL could say so. */
extern int32_t *pyib_range_links;
#define PYIB_RANGE_LIVE (-2)
extern int32_t pyib_next_range_id;
extern int32_t pyib_range_table_capacity;

/* Complexes: the same shape as the range table, one column more. A complex is
 * two numbers and a row -- see containers.c, *Complexes*. */
extern double *pyib_complex_res;
extern double *pyib_complex_ims;
extern uint32_t *pyib_complex_gens;
extern int32_t *pyib_complex_links;
extern int32_t pyib_next_complex_id;
extern int32_t pyib_complex_table_capacity;

/* Memoryviews: lightweight views over bytes/bytearray list rows. */
extern double *pyib_mv_targets;
extern int32_t *pyib_mv_target_tags;
extern int32_t *pyib_mv_offsets;
extern int32_t *pyib_mv_lengths;
extern int32_t *pyib_mv_flags;
extern uint32_t *pyib_mv_gens;
extern int32_t *pyib_mv_links;
extern int32_t pyib_next_mv_id;
extern int32_t pyib_mv_table_capacity;

/* Exception instances: parallel columns indexed by instance id. Still defined
 * by the generated module.
 *
 * `messages` and `args` are `double` because they hold *ids*, and an id no
 * longer fits an `int32_t`: the encoding in pyib_id.h is a 32-bit index under a
 * 21-bit generation, exact in a double and 53 bits wide. They were `int32_t`
 * while an id was 31 bits, and the generated module kept storing doubles into
 * them after the widening while this header and its readers still said
 * `int32_t` -- so every message read back as the low half of a double's bit
 * pattern, which for a small integer is zero. `e` printed string constant 0.
 *
 * `codes` and `causes` stay `int32_t`: a class code is not an id, and a cause is
 * an exception-table index, which never recycles and so carries no generation. */
extern int32_t *pyib_exc_codes;
extern double *pyib_exc_messages;
extern double *pyib_exc_args;
extern double *pyib_exc_objects;

/* The generated module writes these columns, and the spelling here is checked
 * against `COLUMNS` in `src/runtime_api.rs` by `columns_match_the_runtime_header`
 * -- the column-side counterpart of `RUNTIME_API`'s function link guard. A
 * column cannot be a link error (C names a global without its type), so the
 * test parses these declarations instead; a width that drifts between the two
 * sides fails `cargo test` naming the column. */

/* The id watermark for each table: one past the highest *row* handed out, so a
 * row exists exactly when its index is below. These are what `pyib_id_index_checked`
 * checks against.
 *
 * The list and dict tables recycle their rows, so their watermark tracks peak
 * live rows; the exception table does not, so its is a count of every instance
 * ever raised. Neither ever comes down -- a free list hands rows back below the
 * watermark rather than lowering it. */
extern int32_t pyib_next_list_id;
extern int32_t pyib_next_dict_id;
/* The generation each exception row currently wears. Defined by the generated
 * module beside the other exception columns; `pyib_exc_index` checks against it,
 * and `collect.c` bumps it when the sweep hands a row back. */
extern int32_t *pyib_exc_gens;
extern int32_t pyib_next_exc_id;

/* Allocate a fresh empty container and return its id: a recycled row when one
 * is free, otherwise a new one past the watermark.
 *
 * A `double` rather than an `int32_t`, which is what these returned while an id
 * was a bare index. The generation has to be packed in by whoever knows it, and
 * that is the table -- handing back an index and letting the emitter build the
 * id would put the packing in the one place that must not get it wrong. */
double pyib_list_new(void);
/* The shared plain empty tuple is a runtime root until table teardown. */
extern double pyib_empty_tuple;
double pyib_tuple_empty(void);
/* Consume a freshly materialized sequence, canonicalizing an empty result. */
double pyib_tuple_finish(double value);
double pyib_tuple_from_iterable(double value, int32_t tag);
/* The same, with the element buffers already sized for `room` elements and the
 * length still zero. What a sequence literal allocates: the count is known at
 * the construction site, so one reservation replaces the `pyib_list_reserve`
 * each `pyib_list_append` would have done, and the caller writes the elements
 * itself and sets the length last. */
double pyib_list_new_reserved(int32_t room);
double pyib_tuple_new_reserved(int32_t room);
double pyib_tuple_subclass(double value, int32_t class_id, double specification);
int32_t pyib_tuple_type_id(double value);
const char *pyib_tuple_type_name(double value);
const char *pyib_tuple_field_name(double value, int32_t field);
double pyib_tuple_attr_value(double value, double name);
int32_t pyib_tuple_attr_tag(double value, double name);
double pyib_dict_new(void);
double pyib_dict_from(double value, int32_t tag, int32_t *status, double *message);
double pyib_str_encode_utf8(double text);
/* The dynamic value protocol (runtime/protocol.c). */
void pyib_register_class_name(int32_t index, const char *module, const char *qualname);
void pyib_register_class_doc(int32_t index, const char *doc);
double pyib_class_meta_attr(double value, int32_t tag, int32_t attr, int32_t *out_tag);
const char *pyib_type_name(double value, int32_t tag);
double pyib_object_default_repr(double value);
double pyib_value_len(double value, int32_t tag, int32_t *status, double *message);
double pyib_value_iter_list(double value, int32_t tag, int32_t *status, double *message);
double pyib_value_iter_copy(double value, int32_t tag, int32_t *status, double *message);
double pyib_value_iter_begin(double value, int32_t tag, double *start, double *end, double *step,
                             int32_t *out_tag, int32_t *status, double *message);
double pyib_value_iter_item(double value, int32_t tag, double at, int32_t *out_tag, int32_t *status,
                            double *message);
double pyib_value_exc_match(double exc, double cls, int32_t cls_tag, int32_t *status, double *message);
void pyib_register_callable_name(int32_t table, int32_t index, const char *qualname);
void pyib_register_callable_meta(int32_t index, const char *module, const char *name,
                                 const char *qualname, const char *doc);
double pyib_callable_attr(double value, int32_t tag, int32_t attr, int32_t *out_tag);
void pyib_register_object_index(double (*fn)(double value, int32_t *out_tag));
double pyib_value_index(double value, int32_t tag, int32_t allow_none,
                        int32_t *out_tag, int32_t *status, double *message);
const char *pyib_opaque_repr(double value, int32_t tag, char *out, size_t size);
int32_t pyib_gen_kind_of(double id);
double pyib_value_unary(double value, int32_t tag, int32_t op, int32_t *out_tag, int32_t *status, double *message);
double pyib_counter_negate(double c, int32_t tag);
double pyib_value_sum_check(double items, int32_t tag, int32_t *status, double *message);
double pyib_value_order_check(double items, int32_t tag, int32_t *status, double *message);
double pyib_value_min_check(double items, int32_t tag, int32_t *status, double *message);
double pyib_value_max_check(double items, int32_t tag, int32_t *status, double *message);
double pyib_value_tuple_of(double value, int32_t tag, int32_t *status, double *message);
double pyib_value_join_check(double items, int32_t tag, int32_t *status, double *message);
double pyib_kwargs_copy(double mapping, int32_t tag, double function, int32_t *status, double *message);
double pyib_kwargs_take(double copy, double key, double function, int32_t mode,
                        int32_t *out_tag, int32_t *status, double *message);
double pyib_kwargs_finish(double copy, int32_t tag, double function, int32_t *status, double *message);
double pyib_dict_merge(double dict, double source, int32_t tag, int32_t *status, double *message);
void pyib_register_class_slots(int32_t index, int32_t count, const char *const *names,
                               const int32_t *order);
double pyib_object_getattr(double value, int32_t tag, double name, int32_t name_tag, int32_t has_default,
                           double fallback, int32_t fallback_tag, int32_t *out_tag,
                           int32_t *status, double *message);
double pyib_object_setattr(double object, int32_t tag, double name, int32_t name_tag, double value,
                           int32_t value_tag, int32_t *status, double *message);
double pyib_object_hasattr(double value, int32_t tag, double name, int32_t name_tag);
void pyib_clear_object_methods(void);
void pyib_register_object_method(int32_t class_id, const char *name, int32_t name_len, int32_t thunk_index);
double pyib_object_dict(double value, int32_t tag, int32_t *status, double *message);
void pyib_object_note_slot(double object, int32_t at);
double pyib_dict_base(double value, int32_t tag);
double pyib_builtin_base(double value, int32_t tag, int32_t *base_tag);
void pyib_list_base_init(double object);
double pyib_object_base_truth(double object);
int32_t pyib_builtin_base_tag(double value, int32_t tag);
double pyib_math_isclose(double a, double b, double rel_tol, double abs_tol);
void pyib_function_attr_set(double function, int32_t tag, double name, double value, int32_t value_tag);
double pyib_function_attr_get(double function, int32_t tag, double name, int32_t *out_tag, int32_t *status, double *message);
double pyib_value_round_operand(double value, int32_t tag, int32_t *out_tag, int32_t *status, double *message);
double pyib_value_delitem(double container, int32_t tag, double key, int32_t key_tag, int32_t *status, double *message);
double pyib_builtin_base_or_self(double value, int32_t tag, int32_t *out_tag);
double pyib_list_base_update(double object, double source, int32_t source_tag, int32_t *status, double *message);
double pyib_list_base_for(double value, int32_t tag, double name, int32_t *status, double *message);
void pyib_dict_base_init(double object);
double pyib_dict_base_update(double object, double source, int32_t source_tag, double keywords,
                             int32_t keywords_tag, int32_t *status, double *message);
double pyib_value_setitem(double container, int32_t tag, double key, int32_t key_tag, double value,
                          int32_t value_tag, int32_t *status, double *message);
double pyib_dict_base_for(double value, int32_t tag, double name, int32_t *status, double *message);
double pyib_args_take(double tuple, int32_t index, int32_t *out_tag);
double pyib_args_tuple(double value, int32_t tag, double function, int32_t *status, double *message);
double pyib_args_rest(double tuple, int32_t from);
double pyib_args_count_check(double tuple, int32_t room, int32_t limit, int32_t explicit_count,
                             double function, int32_t *status, double *message);
double pyib_bind_check(int32_t tuple_tag, int32_t dict_tag, int32_t has_default, int32_t kind,
                       double function, double key, int32_t *status, double *message);
double pyib_issubclass(double cls, int32_t tag, double base, int32_t base_tag,
                       int32_t *status, double *message);
double pyib_value_contains(double container, int32_t tag, double needle, int32_t needle_tag,
                           int32_t *out_tag, int32_t *status, double *message);
double pyib_value_getitem(double value, int32_t tag, double index, int32_t index_tag,
                          int32_t *out_tag, int32_t *status, double *message);
double pyib_value_getslice(double value, int32_t tag, double start, int32_t start_none,
                           double end, int32_t end_none, double step, int32_t step_none,
                           int32_t *out_tag, int32_t *status, double *message);
double pyib_value_contains_check(double container, int32_t tag, double needle, int32_t needle_tag,
                                 int32_t *out_tag, int32_t *status, double *message);
double pyib_value_binary_fallback(double lhs, int32_t lhs_tag, double rhs, int32_t rhs_tag,
                               int32_t op, int32_t *out_tag, int32_t *status, double *message);
double pyib_bytes_from(double value, int32_t tag, int32_t *status, double *message);
double pyib_bytes_decode_utf8(double bytes, int32_t mode, int32_t *status, double *message);
PYIB_COLD _Noreturn void pyib_fail_status(int32_t kind, const char *value_error,
                                          int32_t value_error_length, double message);

/* Sets -- runtime/sets.c. The columns are the whole slot table, holes included,
 * so walking them 0..mask is what gives iteration its order. `pyib_set_used` is
 * the live count and doubles as the free-list link on a released row. */
extern double **pyib_set_keys;
extern int32_t **pyib_set_tags;
extern int32_t *pyib_set_masks;
extern int32_t *pyib_set_used;
extern uint32_t *pyib_set_gens;
extern int32_t pyib_next_set_id;
extern int32_t pyib_set_table_capacity;

double pyib_set_new(void);
double pyib_frozenset_new(void);
double pyib_frozenset_from_list(double list);
bool pyib_set_is_frozen(double id);
uint32_t pyib_frozenset_hash(double id);
bool pyib_set_add(double id, double key, int32_t tag);
bool pyib_set_contains(double id, double key, int32_t tag);
bool pyib_set_discard(double id, double key, int32_t tag);
int32_t pyib_set_length(double id);
void pyib_set_clear(double id);
double pyib_set_to_list(double id);
double pyib_set_from_list(double list);
void pyib_set_update(double dst, double src);
void pyib_set_update_from_list(double dst, double list);
double pyib_set_union(double a, double b);
double pyib_set_intersection(double a, double b);
double pyib_set_difference(double a, double b);
double pyib_set_symmetric_difference(double a, double b);
bool pyib_set_issubset(double a, double b);
bool pyib_set_equal(double a, double b);
void pyib_set_release(double packed);

/* Mint a range row holding start, end and step, and return its id. A range is
 * the one container-like value with no memory of its own, so unlike the two
 * above there is no release and no recycle -- the row lives for the life of
 * the program, and `pyib_range_new` is the only place a `TAG_RANGE` payload
 * comes from. */
double pyib_range_new(double start, double end, double step);
/* A slice object: a three-element list row worn with TAG_SLICE. */
double pyib_slice_new(double start, int32_t start_tag, double stop, int32_t stop_tag,
                      double step, int32_t step_tag);

/* `len(r)`: the count of numbers the range would yield, from its row. */
double pyib_range_length(double id_value);

/* Make room to write at `index`, growing the element buffers if needed. `id` is
 * the container's payload, so it goes through the checked accessor. */
void pyib_list_reserve(double id, int32_t index);
void pyib_dict_reserve(double id, int32_t index);

/* Append one tagged value, growing the buffers if needed. */
void pyib_list_append(double id, double value, int32_t tag);

/* Layer 2, in collect.c: a mark-sweep over tables that recycle rows, run only
 * at supported loop headers with a complete root set. A module body can
 * collect with no active function frame; a rooted direct module callee can
 * collect after spilling its locals. Deeper calls remain excluded.
 *
 * The compiler registers what it owns and the runtime cannot see for itself:
 * the module globals, and the object and exception tables, both of which the
 * generated module defines. `pyib_gc_root_push` spills the loop header's live
 * values just before `pyib_gc_safepoint` decides whether to collect. */
void pyib_gc_init(const double *const *global_values, const int32_t *const *global_tags,
                  int32_t count);
/* Typed, unlike the `const void *` they used to take: the element width is the
 * thing a column mismatch turns wrong, so the parameter carries it and a width
 * change that misses one of these is a compile error in collect.c rather than a
 * silent read at the wrong stride. */
void pyib_gc_register_exceptions(double *const *messages, double *const *args,
                                 const int32_t *const *causes, const int32_t *next_id,
                                 const int32_t *in_flight, const int32_t *current,
                                 int32_t *const *codes, uint32_t *const *gens,
                                 int32_t *const *links, int32_t *free_head);
void pyib_gc_register_exception_objects(double *const *objects);
/* `os.environ`: the generated module keeps its dict under an internal global,
 * so it is registered by pointer to that index rather than through the module
 * globals table. */
void pyib_gc_register_environ(const int32_t *env_dict_index);

/* The function-defaults table: one payload per function index, each the packed
 * id of the tuple its `def` built (0 where there are none). Marked as a root,
 * so the tuple -- and everything it names -- outlives the frame that made it. */
void pyib_gc_register_defaults(const double *defaults, int32_t count);
/* Generator frames. A suspended generator's locals are a pair of heap buffers
 * the *generated module* owns, in tables it also owns, so every one of these is
 * an address of one of its internal globals rather than a table this file can
 * name -- and it is the address of the global, not the table, because the
 * tables are realloc'd as they grow.
 *
 * `values` and `tags` are the per-row frame buffers; `kinds` says which
 * generator function a row belongs to, which is what selects its slot count;
 * `done` is 1 for a row whose generator has finished and whose buffers have
 * been freed. `slot_counts` has one entry per generator *kind*, the number of
 * frame slots that hold tagged locals, and `kind_count` is its length.
 *
 * The last three are what let the sweep release a row: `generations` is the
 * per-row counter a release bumps, `links` is the `state` column the free list
 * is threaded through, and `free_head` is its head, biased by one so that zero
 * means empty. They have to match `emit_release_gen_row` in
 * src/compiler/generators.rs exactly -- two implementations of one operation,
 * one in emitted code for the generator that finishes and one here for the one
 * that is abandoned. */
void pyib_gc_register_generators(double ***values, int32_t ***tags, int32_t **kinds,
                                 int32_t **done, const int32_t *next_id,
                                 const int32_t *slot_counts, int32_t kind_count,
                                 int32_t **generations, int32_t **links,
                                 int32_t *free_head);
/* Persistent roots owned by native callback registrations. */
int32_t pyib_gc_pin(double value, int32_t tag);
void pyib_gc_unpin(int32_t slot);
void pyib_gc_root_push(double value, int32_t tag);
int32_t pyib_gc_roots_mark(void);
void pyib_gc_roots_preserve(void);
void pyib_gc_roots_restore(int32_t mark);
int32_t pyib_gc_function_enter(void);
void pyib_gc_function_leave(int32_t depth);
bool pyib_gc_can_collect(bool module);
void pyib_gc_roots_reset(void);
void pyib_gc_safepoint(void);

/* Allocation trigger since the last collection. List constructors count both
 * fresh and recycled rows, since both allocate element buffers. Other tables
 * currently count their fresh-row paths. Shared with generated loop guards. */
extern int32_t pyib_gc_allocated;
/* The count at which the next collection is due.
 *
 * Shared so that a loop header can ask `allocated >= threshold` *inline*, and
 * make the two calls a safepoint costs -- a `pyib_gc_root_push` per live value,
 * then `pyib_gc_safepoint` -- only on the iteration where the answer is yes.
 * Every other iteration pays a load, a compare and a branch it does not take.
 * DESIGN.md#performance finding 1 called this the weaker fallback and took the stronger one,
 * which drops the safepoint entirely from a loop that cannot allocate; this is
 * for the loops where it can, which finding 1 leaves paying in full.
 *
 * Two values are outside the ordinary policy and both are set in collect.c: 0,
 * which `PYIB_GC_STRESS` pins it at so that every safepoint collects even
 * though the inline test cannot read the environment, and INT32_MAX, which a
 * collector that has given up takes so the test stops firing. */
extern int32_t pyib_gc_threshold;
/* Set when the collector cannot guarantee it has seen every root -- so far,
 * only when the root stack could not grow. Refusing to collect leaks, which is
 * the safe direction; the alternative is freeing something live. */
extern int32_t pyib_gc_disabled;

/* The region log, for the collector to read as a root set. A region holds rows
 * on behalf of a frame that has not exited, and at a module-body safepoint
 * there is no such frame -- but that is a fact about where safepoints go, not
 * about regions, so the collector reads the log rather than assuming it. */
/* Release one value by tag, with no region involved -- emitted at a store that
 * the compiler proved kills the slot's previous occupant. See regions.c. */
void pyib_release_value(double id, int32_t tag);

/* How an instance renders. The generated module registers a function that
 * dispatches on the object's class id and calls `__str__` or `__repr__`; this
 * file cannot, because which class implements which is a compile-time fact.
 * Registered before any module body runs. See print.c. */
void pyib_register_object_text(double (*fn)(double, int32_t));
void pyib_register_exception_text(double (*fn)(double, int32_t));
void pyib_register_tuple_text(double (*fn)(double));
void pyib_register_tuple_str(double (*fn)(double));
void pyib_register_tuple_truth(double (*fn)(double));
double pyib_tuple_text_of(double tuple);
double pyib_tuple_str_of(double tuple);
double pyib_tuple_truth_of(double tuple);
void pyib_register_object_hash_check(void (*fn)(double));
void pyib_register_object_hash(double (*fn)(double));
double pyib_value_hash(double value, int32_t tag, int32_t *status, double *message);
/* id(v): equal for two values exactly when `is` holds between them. */
double pyib_value_id(double value, int32_t tag);
/* Instance equality receives the other operand with its original tag. */
void pyib_register_object_eq(int32_t (*fn)(double, double, int32_t));
/* The rendered text of an instance, as a string id. Shared by the printer and
 * by , so both render an instance the same way. */
double pyib_object_text_of(double object, int32_t repr);
double pyib_exc_text_of(double exc, int32_t repr);

/* An enum class's member tables, registered before any module body runs.
 * `class_index` is the `ClassInfo.index` a member packs into its payload's
 * high half; `names` are string ids and `values`/`tags` the member values.
 * `kind` is 0=Enum, 1=IntEnum, 2=StrEnum, 3=Flag, 4=IntFlag -- it decides
 * whether str() renders `Color.RED` or the member's value. `DESIGN.md#enums` Stage 2.
 * See print.c. */
void pyib_register_enum(int32_t class_index, const char *class_text,
                        int32_t count, const double *names,
                        const double *values, const int32_t *tags,
                        int32_t kind);
/* `str(member)` / f"{member}" for a member whose payload reached runtime,
 * as a fresh string id. `repr` selects the `<Color.RED: 1>` form. */
double pyib_enum_text_of(double value, int32_t repr);
/* A member value iterated / listed: itself for a declared member, one single
 * per set bit for a composite (`P.R | P.W`). Fresh list id, `DESIGN.md#enums` 4. */
double pyib_enum_members_of(double value);
/* All canonical members of a registered enum class, or -1 for a non-enum. */
double pyib_enum_class_members(double class_payload);
/* The value bits of a member or composite, or -1 for a non-member: what
 * `m in rw` and member-vs-number equality answer through when the payloads
 * reached runtime. See print.c. */
double pyib_enum_mask_of(double value);
/* The registered kind behind a member payload (0=Enum, 1=IntEnum, 2=StrEnum,
 * 3=Flag, 4=IntFlag), or -1. */
int32_t pyib_enum_kind_of(double value);

int32_t pyib_region_tracked_count(void);
void pyib_region_tracked_at(int32_t index, double *out_id, int32_t *out_kind);

/* An instance's attribute storage: `count` slots, every one PYIB_TAG_UNSET.
 *
 * The columns are indexed by the returned id and by the slot `assign_attribute_slots`
 * fixed at compile time. There is no key column and no probe table -- attribute
 * names are static, so nothing ever looks one up by name at run time. */
extern double **pyib_slot_values;
extern int32_t **pyib_slot_tags;
/* How many slots each row has -- and, when negative, that the row is free and
 * this is its link in the free list. The collector reads it for both. */
extern int32_t *pyib_slot_counts;
extern int32_t pyib_next_slots_id;
/* A packed id like any other -- index and generation -- because that is what
 * the object table's `attrs` column holds, and what makes a stale attrs id trip
 * `pyib_slots_index` once its row has been recycled. */
double pyib_slots_new(int32_t count);
void pyib_slots_release(double packed);
void pyib_slots_free_all(void);

/* A class instance: the class it belongs to, and the id of its attribute
 * storage in the slots table above.
 *
 * Both columns were the generated module's, which is what kept object ids
 * monotonic -- there was nowhere to put a freed row and no generation to
 * invalidate it with. They are the runtime's now, so an instance a region
 * reclaims gives back its row as well as its storage.
 *
 * `pyib_object_class` doubles as the free list: negative means the row is free
 * and holds the encoded link to the next one, exactly as `pyib_slot_counts`
 * does. Readers must treat a negative class as "no such instance". */
extern int32_t *pyib_object_class;
extern double *pyib_object_attrs;
extern int32_t pyib_next_object_id;
double pyib_object_new(int32_t class_index, int32_t slot_count);
void pyib_object_release(double packed);
void pyib_objects_free_all(void);

/* Native local storage backend for generated local subclasses.
 * The Python Thread API remains unsupported. Foreign threads must hold the
 * recursive execution guard around every runtime operation, including GC and
 * initializer callbacks; leave it before blocking on another runtime thread.
 * Guards serialize tables, not suspended generated frames/exception state. */
void pyib_runtime_enter(void);
void pyib_runtime_leave(void);
void pyib_thread_wait_all(void);
int32_t pyib_runtime_begin_blocking(void);
void pyib_runtime_end_blocking(int32_t depth);
double pyib_thread_get_ident(void);
void pyib_thread_register_dispatch(void *fn);
double pyib_thread_start_new_thread(double fn_val, int32_t fn_tag, double args_val, int32_t args_tag);
void pyib_time_sleep(double seconds);
double pyib_thread_lock_new(void);
int32_t pyib_thread_lock_acquire(int32_t id, int32_t blocking, double timeout);
int32_t pyib_thread_lock_release(int32_t id);
int32_t pyib_thread_lock_locked(int32_t id);
double pyib_thread_rlock_new(void);
int32_t pyib_thread_rlock_acquire(int32_t id, int32_t blocking, double timeout);
int32_t pyib_thread_rlock_release(int32_t id);
int32_t pyib_thread_rlock_locked(int32_t id);
typedef int32_t (*PyibLocalInit)(double object, double arguments);
typedef void (*PyibLocalSlotsVisit)(void *context, double slots);
typedef void (*PyibLocalRetain)(void *context, double value, int32_t tag);
/* Allocate identity only. Construction must also request attrs to initialize
 * the constructing thread. Each thread's first request runs initialize once;
 * a nonzero result discards that thread's partial slots and returns NaN, so
 * callers can propagate the initializer's exception and retry on next access.
 * Construct instead preserves partial slots on failure, matching an escaping
 * receiver from __init__. Bind saves an internal tuple of already-bound init
 * arguments once, before construction; trace retains it with the object.
 * Reentrant requests during initialization return the partial slots. */
double pyib_local_new(int32_t class_index, int32_t slot_count, PyibLocalInit initialize);
double pyib_local_attrs(double object);
double pyib_local_construct(double object);
void pyib_local_bind(double object, double arguments);
double pyib_object_storage(double object);
void pyib_local_thread_clear(void);
/* Collector/object-table hooks; all accesses use the execution guard when
 * multiple foreign threads are present. Neither metadata nor idle entries root
 * their owning object. Active initializers do root their own receiver. */
void pyib_local_gc_roots(PyibLocalRetain retain, void *context);
void pyib_thread_gc_roots(PyibLocalRetain retain, void *context);
void pyib_region_trace_all(PyibLocalRetain retain, void *context);
void pyib_exec_set_tls_mode(void);
void *pyib_exec_state(void);
void pyib_local_gc_trace(double object, PyibLocalSlotsVisit visit, PyibLocalRetain retain, void *context);
void pyib_local_forget(double object);
void pyib_locals_free_all(void);

/* Scans, both by `pyib_deep_equal`, which is what makes them agree with `==`.
 * `count` backs `xs.count(x)` and `x in xs`; `find` backs `xs.index(x)` and
 * returns -1 when absent, leaving the ValueError to the caller the way
 * `pyib_str_find` does. */
double pyib_list_count(double id, double needle, int32_t needle_tag);
double pyib_list_find(double id, double needle, int32_t needle_tag);
double pyib_list_find_range(double id, double needle, int32_t needle_tag, double start, double stop);

/* Index of `key`, or -1 -- the same 32 bits as the `u32::MAX` sentinel the
 * emitter compares against. A probe of the dict's index table, not a scan. */
int32_t pyib_dict_find(double id, double key, int32_t key_tag);
int32_t pyib_dict_lookup(double id, double key, int32_t key_tag, double *out_value, int32_t *out_tag);
int32_t pyib_dict_pop_key(double id, double key, int32_t key_tag, double *out_value, int32_t *out_tag);

/* Insert or overwrite `key`. The only way an entry enters a dict, which is what
 * lets the index table and the hash column be maintained in one place -- the
 * emitter used to write the columns itself. Insertion order is preserved: a new
 * key appends, an existing one is updated where it already sits. */
void pyib_dict_store(double id, double key, int32_t key_tag, double value, int32_t value_tag);

/* `update(src)` merges every entry of `src` through `pyib_dict_store`, which is
 * how the insertion-order guarantee above is inherited. */
void pyib_dict_update(double dst, double src);

/* `setdefault(key, default)`: the existing value when `key` is there, otherwise
 * `default`, inserted first. The tag comes back through `*out_tag`, the payload
 * as the return value. */
double pyib_dict_setdefault(double id, double key, int32_t key_tag, double default_value, int32_t default_tag, int32_t *out_tag);

/* `pop`'s removal half: drop the entry at `index`, shifting the columns and
 * rebuilding the index table. An out-of-range index (the u32::MAX miss
 * sentinel, -1 as an i32) is a no-op. */
void pyib_dict_remove_at(double id, int32_t index);

/* Hash agreeing with `pyib_deep_equal`; see the note above the definition in
 * equal.c. Exposed for the test that checks the two agree. */
int32_t pyib_hash_value(double value, int32_t tag);

/* The numeric arm of that hash, and the mixer under it.
 *
 * They live here rather than in equal.c so a probe can take them without a
 * call. `pyib_hash_value` is a call into another translation unit, and on an
 * int-keyed dict -- a counter, an index, the common shape -- the call costs
 * about as much as the two multiplies inside it. `hash_at` was 20% of
 * `benchmark_dict` for that reason.
 *
 * This is a *move*, not a second copy: `hash_at`'s numeric arm calls
 * `pyib_hash_double` too, so there is still one definition of what a number
 * hashes to and the inline path cannot drift from the out-of-line one. The
 * obligation both serve is stated in equal.c: equal values must hash alike. */
static inline uint32_t pyib_hash_mix32(uint64_t bits) {
    /* splitmix64's finaliser, folded to 32 bits. Doubles holding small integers
     * differ only in a few high bits, and those are exactly what dict keys tend
     * to be, so the low bits the probe uses have to come from a mix rather than
     * from the payload directly. */
    bits ^= bits >> 30;
    bits *= 0xbf58476d1ce4e5b9ULL;
    bits ^= bits >> 27;
    bits *= 0x94d049bb133111ebULL;
    bits ^= bits >> 31;
    return (uint32_t)(bits ^ (bits >> 32));
}

static inline uint32_t pyib_hash_double(double value) {
    /* `0.0 == -0.0` while their bit patterns differ, so the sign of zero cannot
     * reach the mix. */
    if (value == 0.0) {
        value = 0.0;
    }
    uint64_t bits;
    memcpy(&bits, &value, sizeof bits);
    return pyib_hash_mix32(bits);
}

/* Floats, ints and bools compare across tags -- `True == 1` and `1 == 1.0` --
 * so none of the three may fold its tag into the hash. */
static inline bool pyib_is_numeric_tag(int32_t tag) {
    return tag == PYIB_TAG_FLOAT || tag == PYIB_TAG_INT || tag == PYIB_TAG_BOOL;
}

/* `pyib_hash_value` with the numeric case taken inline and everything else
 * handed on.
 *
 * A string takes its *cached* answer inline too, and only a row that has not
 * been hashed yet leaves the file. The cache was already what made a
 * string-keyed dict affordable -- see `hash_at` in runtime/equal.c -- but
 * reading it still cost a call and the switch inside it, once per probe, on
 * every lookup of a dict whose keys were hashed long ago. A group-by over 20M
 * records hashes 64 distinct keys and then reads that column 80M times, so the
 * call around it is the whole remaining cost. DESIGN.md#performance finding 16. */
static inline uint32_t pyib_hash_key(double value, int32_t tag) {
    if (pyib_is_numeric_tag(tag)) {
        return pyib_hash_double(value);
    }
    if (tag == PYIB_TAG_STRING) {
        uint32_t cached = pyib_string_hashes[pyib_str_index(value)];
        if (cached != 0) {
            return cached;
        }
    }
    return (uint32_t)pyib_hash_value(value, tag);
}

/* Whether two tagged values are the *same* value, cheaply and without a call.
 *
 * A true answer here implies `pyib_deep_equal` would say true: equal tags with
 * an equal payload is that function's own identity arm, and for two numbers it
 * is the whole of its numeric arm. A false answer implies nothing, so a probe
 * that misses here must still ask `pyib_deep_equal` -- two strings with the
 * same text and different ids are exactly that case, and so is a NaN, which is
 * unequal to itself and so falls through to the same answer either way. */
static inline bool pyib_same_value(double lhs, int32_t lhs_tag, double rhs, int32_t rhs_tag) {
    return lhs_tag == rhs_tag && lhs == rhs;
}

/* Three-way ordering agreeing with `pyib_deep_equal`: two strings by content,
 * anything else by payload. Backs `sort`, and `<`/`>` on a runtime tag. */
int32_t pyib_value_cmp(double lhs, int32_t lhs_tag, double rhs, int32_t rhs_tag);

/* `xs.sort()` and `xs.reverse()`, both in place. The sort is stable, which
 * matters because the ordering above calls `1` and `True` equal. */
void pyib_list_sort(double id);
void pyib_list_reverse(double id);

/* The P2 builtins, in `builtins.c`. Each takes the same `{ double, i32 }`
 * value shape everything else does, and the tag where the answer depends on
 * it -- `pow`'s result tag, for example, depends on the exponent's value. */

/* `sorted(xs)`: a fresh sorted copy, the argument untouched. A copy plus
 * `pyib_list_sort` -- the sort is stable, so sorted is too. */
double pyib_sorted(double id);
/* `sorted(xs, key=f, reverse=r)`: the keys are computed by emitted code and
 * arrive as a parallel list; the comparison is over keys, stable, reversed
 * after when asked. */
double pyib_sorted_by(double items, double keys, int32_t reverse);

/* `any(xs)` / `all(xs)`, as a bool payload (0.0 or 1.0). Truthiness is
 * decided here rather than in the emitter because each element's tag is a
 * runtime load. */
double pyib_any_all(double id, int32_t want_all);

/* `round(x[, ndigits])`, as a payload. Half-to-even, always -- never
 * `llvm.round`, which rounds halves away from zero. The caller tags the
 * result: no ndigits is an int, with ndigits it follows the argument. */
double pyib_round_value(double value, double ndigits, int32_t ndigits_some);
double pyib_shift_value(double value, double count, bool right);

/* `pow(a, b)`. The result tag comes back through `out_tag`: both int-like
 * with a non-negative exponent is an int, anything else a float. */
double pyib_pow_value(double a, int32_t a_tag, double b, int32_t b_tag,
                      int32_t *out_tag);

/* `divmod(a, b)`: a fresh two-element tuple wearing the tuple tag. Both
 * elements carry the same tag: int when both arguments are ints, else float. */
double pyib_divmod_value(double a, int32_t a_tag, double b, int32_t b_tag);

/* `enumerate(xs)`: a fresh list of `(index, element)` tuples, index ints. */
double pyib_enumerate(double id);
/* An unsettled iterable materialised into a fresh list, by the tag the value
 * carries: sequences copy, dicts give keys, sets members, strings chars. */
double pyib_iterable_to_list(double value, int32_t tag);
/* The same, minus the copy when the value already is a list: every caller
 * here only reads what it walks. `map` and a keyed `sorted` still
 * materialise -- they run user code while the walk is live. */
double pyib_iterable_borrow(double value, int32_t tag);

/* `zip(xs, ys)`: a fresh list of `(x, y)` tuples, truncated to the shorter. */
double pyib_zip2(double lhs, double rhs);

/* `repr(x)`: the printer's rendering, as a fresh string id instead of a trip
 * to stdout. The two share one renderer so they cannot disagree about a
 * corner. */
double pyib_repr_of(double value, int32_t tag);
double pyib_print_text_of(double value, int32_t tag);

/* Apply one constant f-string format spec. `conversion` is 0 for the ordinary
 * value, 1 for `!s`, and 2 for `!r`. */
double pyib_str_format_value(double value, int32_t tag, const char *spec,
                             int32_t spec_len, int32_t conversion);

/* `isinstance(x, cls)`, as a bool payload. `cls` is a class value whose
 * payload is the class index; the generated module's class-bases table (below)
 * is what makes a subclass check work. */
double pyib_class_is(double value, int32_t tag, double class_payload);
double pyib_abc_register(double abc, int32_t abc_tag, double sub, int32_t sub_tag);
extern double *pyib_class_dict_rows;
extern int32_t pyib_class_dict_count;
void pyib_class_dict_merge(int32_t class_index, double dict_id);
double pyib_class_dict_get(int32_t class_index, const char *name, int32_t len, int32_t *out_tag);
void pyib_class_dict_set(int32_t class_index, const char *name, int32_t len, double val, int32_t tag);
/* Reserved TAG_CLASS identities; kept in sync with ir/builtin_types.rs. */
#define PYIB_BUILTIN_TYPE_BASE (1 << 30)
#define PYIB_TYPE_STR (PYIB_BUILTIN_TYPE_BASE + 0)
#define PYIB_TYPE_INT (PYIB_BUILTIN_TYPE_BASE + 1)
#define PYIB_TYPE_FLOAT (PYIB_BUILTIN_TYPE_BASE + 2)
#define PYIB_TYPE_BOOL (PYIB_BUILTIN_TYPE_BASE + 3)
#define PYIB_TYPE_TUPLE (PYIB_BUILTIN_TYPE_BASE + 4)
/* Identities only: what `type(v)` answers, never constructed through a value. */
#define PYIB_TYPE_LIST (PYIB_BUILTIN_TYPE_BASE + 5)
#define PYIB_TYPE_DICT (PYIB_BUILTIN_TYPE_BASE + 6)
#define PYIB_TYPE_SET (PYIB_BUILTIN_TYPE_BASE + 7)
#define PYIB_TYPE_FROZENSET (PYIB_BUILTIN_TYPE_BASE + 8)
#define PYIB_TYPE_BYTES (PYIB_BUILTIN_TYPE_BASE + 9)
#define PYIB_TYPE_RANGE (PYIB_BUILTIN_TYPE_BASE + 10)
#define PYIB_TYPE_COMPLEX (PYIB_BUILTIN_TYPE_BASE + 11)
#define PYIB_TYPE_NONE (PYIB_BUILTIN_TYPE_BASE + 12)
#define PYIB_TYPE_NDARRAY (PYIB_BUILTIN_TYPE_BASE + 13)
#define PYIB_TYPE_FUNCTION (PYIB_BUILTIN_TYPE_BASE + 14)
#define PYIB_TYPE_DEFAULTDICT (PYIB_BUILTIN_TYPE_BASE + 15)
#define PYIB_TYPE_COUNTER (PYIB_BUILTIN_TYPE_BASE + 16)
#define PYIB_TYPE_ORDEREDDICT (PYIB_BUILTIN_TYPE_BASE + 17)
#define PYIB_TYPE_SLICE (PYIB_BUILTIN_TYPE_BASE + 18)
#define PYIB_TYPE_OBJECT (PYIB_BUILTIN_TYPE_BASE + 19)
#define PYIB_TYPE_NOTIMPLEMENTED (PYIB_BUILTIN_TYPE_BASE + 20)
#define PYIB_TYPE_BYTEARRAY (PYIB_BUILTIN_TYPE_BASE + 21)
#define PYIB_TYPE_MEMORYVIEW (PYIB_BUILTIN_TYPE_BASE + 22)
#define PYIB_TYPE_MODULE (PYIB_BUILTIN_TYPE_BASE + 23)

/* runtime/collections.c: defaultdict, Counter and OrderedDict as dict rows
 * with a kind beside them. */
int32_t pyib_dict_kind(double dict);
void pyib_collections_forget(int32_t id);
double pyib_defaultdict_new(double factory, int32_t factory_tag, double src, int32_t src_tag,
                            int32_t *status, double *message);
double pyib_defaultdict_factory(double dict, int32_t *out_tag);
double pyib_dict_missing(double dict, double key, int32_t key_tag, int32_t *out_tag);
void pyib_counter_update(double counter, double src, int32_t tag, int32_t sign,
                         int32_t *status, double *message);
double pyib_counter_new(double src, int32_t tag, int32_t *status, double *message);
double pyib_counter_most_common(double counter, double n, int32_t n_tag);
double pyib_counter_total(double counter, int32_t *out_tag);
double pyib_counter_elements(double counter);
double pyib_ordereddict_new(double src, int32_t tag, int32_t *status, double *message);
void pyib_ordereddict_move_to_end(double dict, double key, int32_t key_tag, double last,
                                  int32_t *status, double *message);
double pyib_dict_popitem(double dict, double last, int32_t *status, double *message);
double pyib_dict_class(double dict);
double pyib_dict_copy(double dict);
void pyib_dict_mark_ordered(double dict);
void pyib_dict_set_kind(double dict, int32_t kind);
void pyib_defaultdict_set_factory(double dict, double factory, int32_t tag);
void pyib_kinded_base_init(double object, int32_t kind);
void pyib_ordered_base_init(double object);
void pyib_dict_clear(double dict);
double pyib_dict_fromkeys(double items, double value, int32_t tag);
int32_t pyib_dict_repr_frame(double dict, const char **open, const char **close,
                             double *factory, int32_t *factory_tag);
int32_t *pyib_dict_repr_order(double dict);
double pyib_counter_binary(double a, int32_t a_tag, double b, int32_t b_tag, int32_t op);
void pyib_collections_update(double dict, double src, int32_t tag, int32_t sign,
                             int32_t *status, double *message);
/* `module.qualname` of a class value for its repr, or NULL for an index no
 * class registered (runtime/protocol.c). */
const char *pyib_class_display_name(double class_payload, char *buffer, size_t size);
const char *pyib_builtin_type_name(double class_payload);
double pyib_builtin_type_attr(double class_payload, int32_t attribute);
double pyib_builtin_str(double value, int32_t tag);
/* Returns -1 for an invalid class argument, otherwise a boolean payload. */
double pyib_isinstance(double value, int32_t tag, double cls, int32_t cls_tag);

/* `hex(i)`: the lowercase `0x`-prefixed rendering, as a fresh string id. */
double pyib_hex_value(double value);
double pyib_hex_tagged(double value, int32_t tag);
double pyib_abs_tagged(double value, int32_t tag, int32_t *out_tag);
double pyib_int_convert(double value, int32_t tag, int32_t has_base,
                        double base_val, int32_t base_tag,
                        int32_t *out_tag, int32_t *out_status,
                        double *out_message);
double pyib_int_bitwise_checked(double lhs, int32_t lhs_tag,
                                double rhs, int32_t rhs_tag,
                                int32_t op, int32_t *out_tag,
                                int32_t *out_status);

/* `ord(s)` / `chr(i)`, in strings.c where the UTF-8 helpers live. */
double pyib_str_ord(double id);
double pyib_char_checked(double value, int32_t tag, int32_t chr, int32_t *error);
double pyib_path_read_bytes(double path, int32_t *error);
double pyib_str_chr(double value);

/* Whole-list scans. Both report a tag through `out_tag`: `min_max` because the
 * winner may be a string, and `sum` because summing ints gives an int and
 * summing anything else gives a float -- a distinction the caller cannot make
 * for itself, since it depends on every element. */
double pyib_list_sum(double id, int32_t *out_tag);
double pyib_list_min_max(double id, bool want_max, int32_t *out_tag);
double pyib_list_min_max_by(double items, double keys, bool want_max, int32_t *out_tag);
double pyib_pair_min_max(double a, int32_t a_tag, double b, int32_t b_tag,
                         bool want_max, int32_t *out_tag);

/* Build a fresh list: a copy (optionally reversed), or a dict's key, value or
 * item column. The caller tags the result, which is what lets one copy serve
 * both `list(xs)` and `tuple(xs)`. */
double pyib_list_copy(double id, bool reverse);
/* `xs * n`: a fresh list, the members repeated in order; negative n is empty. */
double pyib_list_repeat(double id, int32_t count);
double pyib_tuple_repeat(double value, double count, int32_t tag, int32_t *status);
/* `xs + ys`: a fresh list, xs' members then ys'. The caller tags the result. */
double pyib_list_concat(double a, double b);
void pyib_list_extend(double list, double source);
double pyib_dict_keys_or_values(double id, bool want_keys);
double pyib_dict_items(double id);

/* Shift to open or close a gap at `index`, backing `insert` / `remove` / `pop`.
 * The index is the caller's, already checked -- see the note at the definition. */
void pyib_list_insert_at(double id, int32_t index, double value, int32_t tag);
void pyib_list_delete_at(double id, int32_t index);

/* `xs[start:end] = ys`, the step-1 slice assignment. Bounds follow CPython's:
 * an omitted bound is its default, a negative one counts back from the length,
 * and both clamp; the replacement may be any length, so the tail shifts. */
void pyib_list_set_slice(double id, double start, bool start_none, double end,
                         bool end_none, double value);

/* Release every buffer and reset the table to empty. Only reachable from the
 * emitter's end-of-unit cleanup, which runs when nothing can still hold an id. */
void pyib_list_free_all(void);
void pyib_dict_free_all(void);
void pyib_set_free_all(void);
/* Hand one range row back to the free list. Called by a region rolling back and
 * by the collector's sweep; both give it a packed id. */
void pyib_range_release(double packed);

void pyib_range_free_all(void);

/* Complex arithmetic over the complex table. Every operation that returns a
 * complex returns a fresh row; `pyib_complex_pow_int` releases its own
 * intermediates, so the result is the caller's only. */
double pyib_complex_new(double re, double im);
void pyib_complex_release(double packed);
void pyib_complex_free_all(void);
double pyib_complex_add(double a, double b);
double pyib_complex_sub(double a, double b);
double pyib_complex_mul(double a, double b);
double pyib_complex_div(double a, double b);
double pyib_complex_neg(double a);
double pyib_complex_pow_int(double a, int32_t n);
/* The same power, and `abs`, over parts the emitter carries unboxed: no row is
 * read and none is minted. The power's real part is the return value and its
 * imaginary one goes to `out_im`. */
double pyib_complex_pow_parts(double re, double im, int32_t n, double *out_im);
double pyib_complex_abs_parts(double re, double im);
double pyib_complex_abs(double a);
double pyib_complex_real(double a);
double pyib_complex_imag(double a);
int32_t pyib_complex_equal(double a, double b);
double pyib_complex_str(double packed);

/* Named for the tables above, so a trap message says which one. The first
 * four recycle their rows, so they check the generation as well as the
 * watermark; the exception table does not, so it passes no generation column
 * and the watermark is its whole check. */
static inline int32_t pyib_list_index(double id) {
    return pyib_id_index_checked(id, "list", pyib_next_list_id, pyib_list_gens);
}

static inline int32_t pyib_dict_index(double id) {
    return pyib_id_index_checked(id, "dict", pyib_next_dict_id, pyib_dict_gens);
}

static inline int32_t pyib_set_index(double id) {
    return pyib_id_index_checked(id, "set", pyib_next_set_id, pyib_set_gens);
}

static inline int32_t pyib_slots_index(double id) {
    return pyib_id_index_checked(id, "slots", pyib_next_slots_id, pyib_slot_gens);
}

/* A range row recycles like any other now, so the generation column is half the
 * check: the watermark says the row exists, the generation says it is still the
 * one this id was issued against. */
static inline int32_t pyib_range_index(double id) {
    return pyib_id_index_checked(id, "range", pyib_next_range_id, pyib_range_gens);
}

/* The exception table recycles its rows now, so an id is checked against the
 * generation column the same way a list's or a set's is: the watermark says the
 * row exists, the generation says it is still the occupant this id names. */
static inline int32_t pyib_exc_index(double id) {
    /* Cast rather than declared unsigned: the column is emitted as `int32_t`
     * like every other module-owned one, and a generation never uses the sign
     * bit -- it is masked to 21 bits on every bump. */
    return pyib_id_index_checked(id, "exception", pyib_next_exc_id,
                                 (const uint32_t *)pyib_exc_gens);
}

/* The complex table, shaped like the range's: the watermark and the generation
 * are the whole check. */
static inline int32_t pyib_complex_index(double id) {
    return pyib_id_index_checked(id, "complex", pyib_next_complex_id, pyib_complex_gens);
}

static inline int32_t pyib_mv_index(double id) {
    return pyib_id_index_checked(id, "memoryview", pyib_next_mv_id, pyib_mv_gens);
}
double pyib_mv_new(double obj, int32_t tag, int32_t *status, double *message);
double pyib_mv_slice(double mv, int32_t start, int32_t stop, int32_t step,
                     int32_t *status, double *message);
int32_t pyib_mv_len(double mv, int32_t *status, double *message);
int32_t pyib_mv_byte_at(double mv, int32_t idx);
double pyib_mv_getitem(double mv, double index, int32_t index_tag, int32_t *out_tag,
                       int32_t *status, double *message);
void pyib_mv_setitem(double mv, double key, int32_t key_tag, double value, int32_t val_tag,
                     int32_t *status, double *message);
double pyib_mv_copy_list(double mv, int32_t *status, double *message);
void pyib_mv_release_view(double mv);
void pyib_mv_release(double packed);
void pyib_mv_free_all(void);

/* Class names by code, for `repr()` and the uncaught-exception report. The
 * table is program-specific -- user-defined subclasses get codes appended after
 * the builtins -- so the generated module emits it and this reads it. Code 0 is
 * unused; a code at or past the count renders as "BaseException". */
extern const char *const pyib_exc_class_names[];
double pyib_exc_class_name_value(int32_t code);
extern const int32_t pyib_exc_class_count;
extern const int32_t pyib_exc_parents[];

/* The user-class hierarchy, for `isinstance`. The generated module emits it
 * because class indices are compile-time facts. `pyib_user_class_count` is how
 * many classes there are; `pyib_user_class_bases_offsets[class]` indexes
 * `pyib_user_class_bases`, where each class's *direct* bases sit as indices
 * followed by -1. `pyib_class_is` walks the chain transitively.
 *
 * Arrays, not pointers -- the same distinction `pyib_exc_class_names` above
 * makes, and for the same reason. Both sides emit an array; declaring a pointer
 * links without complaint and then reads the first two elements *as* an
 * address, so the first `isinstance` that has to walk the table segfaults. */
extern const int32_t pyib_user_class_count;
extern const int32_t pyib_user_class_bases_offsets[];
extern const int32_t pyib_user_class_bases[];

/* -------------------------------------------------- process-state tuples */

/* `os.uname`, `os.times` and `os.getloadavg`, in runtime/os.c. Each fills a C
 * struct or buffer whose layout the emitter must not assume, so the answer is
 * built here and handed back as a list id the emitter tags `TAG_TUPLE` -- the
 * same arrangement as `pyib_str_partition`. */
double pyib_os_uname(void);
double pyib_os_times(void);
double pyib_os_getloadavg(void);
double pyib_os_listdir(double path);
double pyib_os_get_exec_path(void);
double pyib_os_strerror(int32_t code);
double pyib_os_getlogin(void);
double pyib_os_cpu_count(void);
double pyib_errno_errorcode(void);
int32_t pyib_errno_value(const char *name, int32_t *found);
int32_t pyib_posix_const(const char *name, int32_t *found);
int32_t pyib_posix_open(double path, int32_t flags, int32_t mode, int32_t *out_errno);
double pyib_posix_read(int32_t fd, int32_t n, int32_t *out_errno);
int32_t pyib_posix_write(int32_t fd, double data, int32_t data_tag, int32_t *out_errno);
int32_t pyib_posix_close(int32_t fd, int32_t *out_errno);
double pyib_posix_lseek(int32_t fd, double offset, int32_t whence, int32_t *out_errno);
int32_t pyib_posix_dup(int32_t fd, int32_t *out_errno);
int32_t pyib_posix_dup2(int32_t fd, int32_t fd2, int32_t *out_errno);
double pyib_posix_pipe(int32_t *out_errno);
int32_t pyib_posix_isatty(int32_t fd);
int32_t pyib_posix_ftruncate(int32_t fd, double length, int32_t *out_errno);
int32_t pyib_posix_fsync(int32_t fd, int32_t *out_errno);
int32_t pyib_posix_umask(int32_t mask);
int32_t pyib_posix_fork(int32_t *out_errno);
double pyib_posix_waitpid(int32_t pid, int32_t options, int32_t *out_errno);
void pyib_posix_exit(int32_t status);
int32_t pyib_posix_kill(int32_t pid, int32_t sig, int32_t *out_errno);
int32_t pyib_posix_getpgrp(void);
int32_t pyib_posix_setsid(int32_t *out_errno);
int32_t pyib_posix_wifexited(int32_t status);
int32_t pyib_posix_wexitstatus(int32_t status);
int32_t pyib_posix_wifsignaled(int32_t status);
int32_t pyib_posix_wtermsig(int32_t status);
double pyib_posix_stat_tuple(double path, int32_t follow_symlinks, int32_t fd, int32_t is_fd, int32_t *out_errno);
int32_t pyib_posix_putenv(double key, double val, int32_t *out_errno);
int32_t pyib_posix_unsetenv(double key, int32_t *out_errno);
int32_t pyib_posix_execv(double path, double args, int32_t args_tag, int32_t use_path,
                         double env, int32_t has_env, int32_t *out_errno);
double pyib_posix_scandir_entries(double path, int32_t *out_errno);
int32_t pyib_fcntl_const(const char *name, int32_t *found);
int32_t pyib_fcntl_int(int32_t fd, int32_t cmd, int32_t arg, int32_t *out_errno);
double pyib_fcntl_buf(int32_t fd, double req, double buf, int32_t buf_tag,
                      int32_t is_ioctl, int32_t mutate_flag,
                      int32_t *out_errno, int32_t *out_tag);
int32_t pyib_ioctl_int(int32_t fd, double req, int32_t arg, int32_t *out_errno);
int32_t pyib_fcntl_flock(int32_t fd, int32_t op, int32_t *out_errno);
int32_t pyib_fcntl_lockf(int32_t fd, int32_t cmd, double length, double start,
                         int32_t whence, int32_t *out_errno);
int32_t pyib_signal_const(const char *name, int32_t *found);
int32_t pyib_signal_getsignal(int32_t sig, int32_t *out_errno, int32_t *out_kind);
int32_t pyib_signal_set_simple(int32_t sig, int32_t handler_code,
                               int32_t *out_errno, int32_t *out_prev_kind);
int32_t pyib_signal_raise(int32_t sig, int32_t *out_errno);
int32_t pyib_signal_alarm(int32_t seconds);
int32_t pyib_signal_pause(void);
double pyib_signal_strsignal(int32_t sig, int32_t *found);
double pyib_signal_valid_signals(void);
int32_t pyib_mmap_const(const char *name, int32_t *found);
int32_t pyib_mmap_open(int32_t fileno, double length, int32_t flags, int32_t prot,
                       int32_t access, double offset, int32_t *out_errno);
int32_t pyib_mmap_close(int32_t id, int32_t *out_errno);
int32_t pyib_mmap_is_closed(int32_t id);
double pyib_mmap_len(int32_t id);
double pyib_mmap_size(int32_t id, int32_t *out_errno);
double pyib_mmap_read(int32_t id, double offset, double n, int32_t *out_errno);
int32_t pyib_mmap_write(int32_t id, double offset, double data_id, int32_t data_tag,
                        int32_t *out_errno);
int32_t pyib_mmap_get_byte(int32_t id, double index, int32_t *out_errno);
int32_t pyib_mmap_set_byte(int32_t id, double index, int32_t value, int32_t *out_errno);
int32_t pyib_mmap_move(int32_t id, double dest, double src, double count,
                       int32_t *out_errno);
double pyib_mmap_find(int32_t id, double needle_id, int32_t needle_tag,
                      double start, double end, int32_t reverse, int32_t *out_errno);
int32_t pyib_mmap_flush(int32_t id, double offset, double size, int32_t *out_errno);
int32_t pyib_mmap_resize(int32_t id, double newsize, int32_t *out_errno);
double pyib_struct_calcsize(double fmt_id);
double pyib_struct_pack(double fmt_id, double args_id);
double pyib_struct_pack_into(double fmt_id, double buf_id, int32_t buf_tag,
                             double offset_f, double args_id);
double pyib_struct_unpack_from(double fmt_id, double buf_id, int32_t buf_tag,
                               double offset_f, int32_t exact);
double pyib_struct_iter_unpack(double fmt_id, double buf_id, int32_t buf_tag);
double pyib_zlib_version(void);
double pyib_zlib_adler32(double data, int32_t data_tag, double value_f);
double pyib_zlib_crc32(double data, int32_t data_tag, double value_f);
double pyib_zlib_compress(double data, int32_t data_tag, double level_f, double wbits_f);
double pyib_zlib_decompress(double data, int32_t data_tag, double wbits_f);
double pyib_zlib_compressobj_new(double level_f, double method_f, double wbits_f,
                                 double memlevel_f, double strategy_f,
                                 double zdict, int32_t zdict_tag);
double pyib_zlib_compressobj_compress(double handle_f, double data, int32_t data_tag);
double pyib_zlib_compressobj_flush(double handle_f, double mode_f);
double pyib_zlib_decompressobj_new(double wbits_f, double zdict, int32_t zdict_tag);
double pyib_zlib_decompressobj_decompress(double handle_f, double data, int32_t data_tag,
                                          double max_len_f);
double pyib_zlib_decompressobj_flush(double handle_f);
void pyib_zlib_obj_free(double handle_f);
double pyib_hash_new(double name_id, double data, int32_t data_tag,
                     double digest_size_f, double key, int32_t key_tag,
                     double salt, int32_t salt_tag,
                     double person, int32_t person_tag);
double pyib_hash_update(double handle_f, double data, int32_t data_tag);
double pyib_hash_digest(double handle_f);
double pyib_hash_copy(double handle_f);
double pyib_hash_info(double handle_f);
double pyib_hash_pbkdf2_hmac(double name_id, double password, int32_t pw_tag,
                             double salt, int32_t salt_tag,
                             double iterations_f, double dklen_f);
double pyib_sqlite_version(void);
double pyib_sqlite_open(double path_id);
double pyib_sqlite_close(double handle_f);
double pyib_sqlite_in_transaction(double handle_f);
double pyib_sqlite_total_changes(double handle_f);
double pyib_sqlite_exec_script(double handle_f, double sql_id);
double pyib_sqlite_query(double handle_f, double sql_id, double params, int32_t params_tag);
double pyib_posix_urandom(double n_f);
double pyib_random_getstate(void);
void pyib_random_setstate(double lo_f, double hi_f);

/* --------------------------------------------- the process: clock and argv */

/* `time.time()`: wall-clock seconds. `sys.argv`: a fresh list of the
 * command-line arguments, rebuilt on each read (see process.c). The generated
 * `main` stores its `argc`/`argv` into the two globals here, so the emitter
 * never names a `char **`. */
extern int32_t pyib_argc;
extern char **pyib_argv;
double pyib_time_time(void);
double pyib_time_monotonic(void);
double pyib_sys_argv(void);
void pyib_sandbox_enable_no_network(void);
void pyib_sandbox_enable(int32_t no_exec,
                         const char *const *allow_read, int32_t allow_read_count,
                         const char *const *allow_write, int32_t allow_write_count);

/* ------------------------------------------------------------- statistics */

/* `statistics` -- runtime/stats.c. Every function takes one sequence (a
 * list or tuple id) and computes on *exact* rationals, matching CPython's
 * Fraction-based module to the last digit; see the header comment there.
 * Tags ride out through `out_tag` where CPython's result can be an int or
 * a float depending on the data (`mean([1,2,3])` is the int `2`). Errors
 * CPython raises as StatisticsError are traps naming the function, since
 * pyib has nothing catchable. */
double pyib_stats_mean(double seq, int32_t *out_tag);
/* `fmean`: correctly-rounded sum first, then a float divide -- two
 * roundings, unlike mean's one, which is why they can differ in the last
 * digit. Always a float, like CPython's. */
double pyib_stats_fmean(double seq);
/* `variant`: 0 = median, 1 = median_low, 2 = median_high. Odd counts pass
 * the middle element through with its own tag; even medians average the
 * two middle elements exactly and are always floats, as `/` is in Python.
 * Non-numeric elements are refused by name: CPython refuses them with a
 * TypeError rather than ordering them. */
double pyib_stats_median(double seq, int32_t *out_tag, int32_t variant);
/* Most common element, ties to the first seen (CPython 3.8+'s rule).
 * Elements must be hashable -- CPython's Counter-based mode raises
 * TypeError on a list, so this refuses the same data by name. */
double pyib_stats_mode(double seq, int32_t *out_tag);
/* `sample` selects variance/stdev over pvariance/pstdev. Variance of
 * all-int data is an int when exact, else a float; stdev is always a
 * float. Sampled forms need at least two points, population at least one.
 * Both are traps naming the function, like every StatisticsError here. */
double pyib_stats_variance(double seq, int32_t *out_tag, bool sample);
double pyib_stats_stdev(double seq, bool sample);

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

/* GC-aware weak reference table (runtime/core/collect.c). */
double pyib_weakref_new(double value, int32_t tag);
bool pyib_weakref_alive(double ref_id);
double pyib_weakref_get(double ref_id, int32_t *out_tag);
double pyib_weakref_count_for(double value, int32_t tag);
double pyib_weakref_ids_for(double value, int32_t tag);

/* Native `_socket` primitives (runtime/stdlib/socket_rt.c). */
double pyib_socket_const(double name_id);
double pyib_socket_create(double family_f, double type_f, double proto_f);
double pyib_socket_socketpair(double family_f, double type_f, double proto_f);
double pyib_socket_close(double fd_f);
double pyib_socket_shutdown(double fd_f, double how_f);
double pyib_socket_bind(double fd_f, double family_f, double addr, int32_t addr_tag);
double pyib_socket_listen(double fd_f, double backlog_f);
double pyib_socket_accept(double fd_f, double family_f, double timeout_f);
double pyib_socket_connect(double fd_f, double family_f, double addr, int32_t addr_tag, double timeout_f);
double pyib_socket_send(double fd_f, double data, int32_t data_tag, double flags_f, double timeout_f);
double pyib_socket_sendto(double fd_f, double data, int32_t data_tag, double flags_f,
                          double family_f, double addr, int32_t addr_tag, double timeout_f);
double pyib_socket_recv(double fd_f, double bufsize_f, double flags_f, double timeout_f);
double pyib_socket_recvfrom(double fd_f, double bufsize_f, double flags_f, double family_f, double timeout_f);
double pyib_socket_getsockname(double fd_f, double family_f);
double pyib_socket_getpeername(double fd_f, double family_f);
double pyib_socket_setsockopt_int(double fd_f, double level_f, double opt_f, double val_f);
double pyib_socket_getsockopt_int(double fd_f, double level_f, double opt_f);
double pyib_socket_setblocking(double fd_f, double blocking_f);
double pyib_socket_getaddrinfo(double host, int32_t host_tag, double port, int32_t port_tag,
                               double family_f, double type_f, double proto_f, double flags_f);
double pyib_socket_gethostname(void);
double pyib_socket_inet_aton(double ip_id);
double pyib_socket_inet_ntoa(double data, int32_t data_tag);
double pyib_socket_htons(double x_f);
double pyib_socket_ntohs(double x_f);
double pyib_socket_htonl(double x_f);
double pyib_socket_ntohl(double x_f);
double pyib_socket_dup(double fd_f);

/* Native `_select` primitives (runtime/stdlib/select_rt.c). */
double pyib_select_const(double name_id);
double pyib_select_select(double rlist_id, double wlist_id, double xlist_id, double timeout_f);
double pyib_select_poll(double fds_id, double events_id, double timeout_ms_f);
double pyib_epoll_create(double flags_f);
double pyib_epoll_ctl(double epfd_f, double op_f, double fd_f, double events_f);
double pyib_epoll_wait(double epfd_f, double maxevents_f, double timeout_ms_f);

/* Native `_ssl` primitives (runtime/stdlib/ssl_rt.c). */
double pyib_ssl_const(double name_id);
double pyib_ssl_openssl_version(void);
double pyib_ssl_ctx_new(double protocol_f);
void pyib_ssl_ctx_free(double ctx_id_f);
double pyib_ssl_ctx_set_verify(double ctx_id_f, double mode_f);
double pyib_ssl_ctx_set_check_hostname(double ctx_id_f, double flag_f);
double pyib_ssl_ctx_load_default_verify_paths(double ctx_id_f);
double pyib_ssl_ctx_load_verify_locations(double ctx_id_f, double cafile, int32_t cafile_tag,
                                          double capath, int32_t capath_tag);
double pyib_ssl_ctx_load_cert_chain(double ctx_id_f, double certfile_id,
                                    double keyfile, int32_t keyfile_tag,
                                    double password, int32_t password_tag);
double pyib_ssl_ctx_set_alpn_protocols(double ctx_id_f, double protos_id);
double pyib_ssl_ctx_set_ciphers(double ctx_id_f, double ciphers_id);
double pyib_ssl_ctx_set_min_proto_version(double ctx_id_f, double ver_f);
double pyib_ssl_new(double ctx_id_f, double fd_f, double server_side_f,
                    double server_hostname, int32_t host_tag);
double pyib_ssl_handshake(double ssl_id_f);
double pyib_ssl_read(double ssl_id_f, double nbytes_f);
double pyib_ssl_write(double ssl_id_f, double data, int32_t data_tag);
double pyib_ssl_shutdown(double ssl_id_f);
void pyib_ssl_free(double ssl_id_f);
double pyib_ssl_version(double ssl_id_f);
double pyib_ssl_cipher(double ssl_id_f);
double pyib_ssl_selected_alpn(double ssl_id_f);
double pyib_ssl_getpeercert(double ssl_id_f, double binary_form_f);
double pyib_ssl_pending(double ssl_id_f);

#endif /* PYIB_RT_H */
