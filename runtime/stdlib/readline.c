/* The `readline` module: GNU readline / libedit wrapped, plus `input()`.
 *
 * CPython's readline module configures the interactive line editor that
 * `input()` and the REPL share. A compiled pyib binary has no REPL, so the
 * module exists to configure the editor `input()` uses -- history, completion,
 * hooks -- exactly the division CPython draws.
 *
 * Everything here is guarded on HAVE_READLINE, which `build.rs` defines after
 * probing for GNU readline's headers (`readline/readline.h`) or libedit's
 * compatibility shim (`editline/readline.h`). Without it the whole file is
 * inert stubs -- the same arrangement `runtime/tcl.c` uses -- because
 * `src/runtime_api.rs` declares every `pyib_rl_*` function unconditionally and
 * the declarations are checked against the archive at link time. `input()`
 * deliberately works regardless: its fgets fallback needs nothing beyond libc,
 * and a program that only reads lines should not require readline to be
 * installed.
 *
 * Callbacks (the completer, the two hooks) reach emitted code through a table
 * of function pointers keyed by the function's dense index -- the same scheme
 * `runtime/tcl.c` uses for Button(command=...). This file keeps its own table
 * rather than borrowing Tcl's, so a program that uses readline never touches
 * the Tcl stub, which traps on machines built without Tcl headers.
 *
 * Strings cross the boundary as pyib string ids (`double`s), never as raw
 * pointers: the emitter side has no NUL terminator to maintain, and every read
 * here goes through `pyib_str_buffer` / `pyib_str_length`, which already know
 * the answer. */

#include "pyib_rt.h"

#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#ifdef HAVE_READLINE
/* `isatty`/`fileno` -- only reachable when the library compiled in, which is a
 * POSIX-only fact. */
#include <unistd.h>
#ifdef HAVE_EDITLINE
#include <editline/readline.h>
#else
#include <readline/readline.h>
#include <readline/history.h>
#endif
#endif

/* --------------------------------------------------------------------- */
/* Callbacks                                                              */
/* --------------------------------------------------------------------- */

/* Function values are dense indices; a closure is a list whose first element
 * is the function's index (see DESIGN.md#tkinter Stage 3, which this mirrors). */
#define PYIB_RL_CALLBACKS 2048

static void *pyib_rl_callback_table[PYIB_RL_CALLBACKS];

void pyib_rl_register_callback(int32_t index, void *fn) {
    if (index >= 0 && index < PYIB_RL_CALLBACKS) {
        pyib_rl_callback_table[index] = fn;
    }
}

/* The function pointer behind a completer-or-hook argument, or NULL when the
 * value is neither a plain function nor a closure. Mirrors `cb_index_of` in
 * runtime/tcl.c. */
static void *rl_callback_of(double value, int32_t tag) {
    int32_t index;
    if (tag == PYIB_TAG_FUNCTION) {
        index = (int32_t)value;
    } else if (tag == PYIB_TAG_CLOSURE) {
        int32_t list = pyib_list_index(value);
        index = (int32_t)pyib_list_value_ptrs[list][0];
    } else {
        return NULL;
    }
    if (index < 0 || index >= PYIB_RL_CALLBACKS) {
        return NULL;
    }
    return pyib_rl_callback_table[index];
}

/* Every callback value crosses as `(payload, tag)` -- the shape `RuntimeValue`
 * lays out, which is what makes the cast below the ABI rather than a guess. */
typedef struct {
    double payload;
    int32_t tag;
} RlTagged;

static int32_t rl_completer_index = -1;
static double rl_completer_value = 0.0;
static int32_t rl_completer_tag = PYIB_TAG_NONE;
static int32_t rl_startup_hook_index = -1;
static int32_t rl_pre_input_hook_index = -1;

/* The completion word's bounds, as `get_begidx`/`get_endidx` report them.
 * Recorded where our completer runs rather than read from the library because
 * GNU readline does not export `rl_begidx`/`rl_endidx` -- that spelling is the
 * libedit compatibility layer's -- and a symbol only one backend has would
 * fail the link on the other. Only meaningful mid-completion either way. */
static int32_t rl_word_begin = 0;
static int32_t rl_word_end = 0;

#ifdef HAVE_READLINE

/* The completer readline calls: `function(text, state)` per invocation, the
 * same contract CPython documents. Returns malloc'd memory -- readline frees
 * completion results with plain `free()`, and pyib's string pool is not that
 * allocator -- or NULL, which says "no more matches". */
static char *rl_completion_trampoline(const char *text, int state) {
    (void)state;
    if (rl_completer_index < 0 || rl_completer_index >= PYIB_RL_CALLBACKS
        || pyib_rl_callback_table[rl_completer_index] == NULL) {
        return NULL;
    }
    /* `text` points into readline's own line buffer; the callee could insert
     * into it, so hand over a copy. The word's bounds come out of the same
     * pointer arithmetic, for `get_begidx`/`get_endidx`. */
    if (rl_line_buffer != NULL) {
        rl_word_begin = (int32_t)(text - rl_line_buffer);
        rl_word_end = rl_word_begin + (int32_t)strlen(text);
    }
    double subject = pyib_str_new(text, (int32_t)strlen(text));
    RlTagged (*fn)(double, int32_t, double, int32_t) =
        (RlTagged (*)(double, int32_t, double, int32_t))pyib_rl_callback_table[rl_completer_index];
    RlTagged result = fn(subject, PYIB_TAG_STRING, (double)state, PYIB_TAG_INT);
    if (result.tag != PYIB_TAG_STRING) {
        return NULL; /* None ends the match sequence, as in CPython */
    }
    const char *match = pyib_str_buffer(result.payload);
    char *copy = malloc((size_t)pyib_str_length(result.payload) + 1);
    if (copy == NULL) {
        return NULL;
    }
    memcpy(copy, match, (size_t)pyib_str_length(result.payload));
    copy[pyib_str_length(result.payload)] = '\0';
    return copy;
}

/* The hooks take no arguments and their result is ignored. If the callback
 * raises, the flag lands in `pyib_exc_type` and the next propagation site
 * reports it -- the same policy the Tcl trampolines document. */
static int rl_startup_trampoline(void) {
    if (rl_startup_hook_index >= 0 && rl_startup_hook_index < PYIB_RL_CALLBACKS
        && pyib_rl_callback_table[rl_startup_hook_index] != NULL) {
        RlTagged (*fn)(void) = (RlTagged (*)(void))pyib_rl_callback_table[rl_startup_hook_index];
        fn();
    }
    return 0;
}

static int rl_pre_input_trampoline(void) {
    if (rl_pre_input_hook_index >= 0 && rl_pre_input_hook_index < PYIB_RL_CALLBACKS
        && pyib_rl_callback_table[rl_pre_input_hook_index] != NULL) {
        RlTagged (*fn)(void) = (RlTagged (*)(void))pyib_rl_callback_table[rl_pre_input_hook_index];
        fn();
    }
    return 0;
}

/* CPython's default: unlimited history, auto-append on. */
static int32_t rl_history_length = -1;
static int32_t rl_auto_history = 1;

/* The rule CPython applies in its readline hook: append unless auto-history is
 * off or a finite history length would be exceeded. Empty lines are skipped,
 * as readline itself skips them. */
static void rl_maybe_add_history(const char *line) {
    if (!rl_auto_history || rl_history_length == 0 || *line == '\0') {
        return;
    }
    if (rl_history_length > 0 && history_length >= rl_history_length) {
        return;
    }
    add_history(line);
}

/* The default history path, matching CPython's ~/.history. */
static char rl_default_history_path[512];

static const char *rl_history_path(double filename, int32_t has_file) {
    if (has_file) {
        return pyib_str_buffer(filename);
    }
    const char *home = getenv("HOME");
    if (home == NULL || *home == '\0') {
        return ".history";
    }
    snprintf(rl_default_history_path, sizeof(rl_default_history_path), "%s/.history", home);
    return rl_default_history_path;
}

#endif /* HAVE_READLINE */

/* --------------------------------------------------------------------- */
/* Configuration                                                          */
/* --------------------------------------------------------------------- */

void pyib_rl_parse_and_bind(double text) {
#ifdef HAVE_READLINE
    /* `rl_parse_and_bind` keeps the pointer it is handed, so the buffer cannot
     * be the pool-backed one the string table owns. */
    char *copy = strdup(pyib_str_buffer(text));
    if (copy != NULL) {
        rl_parse_and_bind(copy);
    }
#else
    (void)text;
#endif
}

void pyib_rl_insert_text(double text) {
#ifdef HAVE_READLINE
    rl_insert_text(pyib_str_buffer(text));
#else
    (void)text;
#endif
}

double pyib_rl_get_line_buffer(void) {
#ifdef HAVE_READLINE
    const char *buffer = rl_line_buffer != NULL ? rl_line_buffer : "";
    return pyib_str_new(buffer, (int32_t)strlen(buffer));
#else
    return pyib_str_new("", 0);
#endif
}

void pyib_rl_read_init_file(double filename, int32_t has_file) {
#ifdef HAVE_READLINE
    rl_read_init_file(has_file ? pyib_str_buffer(filename) : NULL);
#else
    (void)filename;
    (void)has_file;
#endif
}

void pyib_rl_redisplay(void) {
#ifdef HAVE_READLINE
    rl_redisplay();
#endif
}

/* --------------------------------------------------------------------- */
/* History                                                                */
/* --------------------------------------------------------------------- */

void pyib_rl_add_history(double line) {
#ifdef HAVE_READLINE
    add_history(pyib_str_buffer(line));
#else
    (void)line;
#endif
}

void pyib_rl_clear_history(void) {
#ifdef HAVE_READLINE
    clear_history();
#endif
}

double pyib_rl_get_current_history_length(void) {
#ifdef HAVE_READLINE
    return (double)history_length;
#else
    return 0.0;
#endif
}

double pyib_rl_get_history_length(void) {
#ifdef HAVE_READLINE
    return (double)rl_history_length;
#else
    return -1.0;
#endif
}

void pyib_rl_set_history_length(double length) {
#ifdef HAVE_READLINE
    rl_history_length = (int32_t)length;
    if (rl_history_length >= 0) {
        stifle_history(rl_history_length);
    } else {
        unstifle_history();
    }
#else
    (void)length;
#endif
}

void pyib_rl_set_auto_history(int32_t enabled) {
#ifdef HAVE_READLINE
    rl_auto_history = enabled;
#else
    (void)enabled;
#endif
}

/* One-based, like the Python API; `history_get` shares that offset through
 * `history_base`. Out of range answers None via `*out_tag`. */
double pyib_rl_get_history_item(double index, int32_t *out_tag) {
#ifdef HAVE_READLINE
    HIST_ENTRY *entry = history_get((int)index);
    if (entry == NULL || entry->line == NULL) {
        *out_tag = PYIB_TAG_NONE;
        return 0.0;
    }
    *out_tag = PYIB_TAG_STRING;
    return pyib_str_new(entry->line, (int32_t)strlen(entry->line));
#else
    (void)index;
    *out_tag = PYIB_TAG_NONE;
    return 0.0;
#endif
}

void pyib_rl_remove_history_item(double position) {
#ifdef HAVE_READLINE
    HIST_ENTRY *entry = remove_history((int)position);
    if (entry != NULL) {
        free_history_entry(entry);
    }
#else
    (void)position;
#endif
}

void pyib_rl_replace_history_item(double position, double line) {
#ifdef HAVE_READLINE
    /* The third parameter is `histdata_t`, the entry's data slot; the module
     * never sets one, so NULL -- the same thing CPython passes. */
    const char *text = pyib_str_buffer(line);
    HIST_ENTRY *old = replace_history_entry((int)position, strdup(text), NULL);
    if (old != NULL) {
        free_history_entry(old);
    }
#else
    (void)position;
    (void)line;
#endif
}

void pyib_rl_read_history_file(double filename, int32_t has_file) {
#ifdef HAVE_READLINE
    read_history(rl_history_path(filename, has_file));
#else
    (void)filename;
    (void)has_file;
#endif
}

void pyib_rl_write_history_file(double filename, int32_t has_file) {
#ifdef HAVE_READLINE
    const char *path = rl_history_path(filename, has_file);
    write_history(path);
    /* CPython truncates the file to the history length on the way out, which
     * is what `set_history_length` documents itself against. */
    if (rl_history_length >= 0) {
        history_truncate_file(path, rl_history_length);
    }
#else
    (void)filename;
    (void)has_file;
#endif
}

void pyib_rl_append_history_file(double nelements, double filename, int32_t has_file) {
#ifdef HAVE_READLINE
    /* Written with stdio rather than `append_history(3)` because libedit did
     * not expose that function until recently, and a symbol the archive
     * references but the library lacks fails the *link*, not the call. The
     * behaviour is the one CPython documents: append the last `nelements`
     * entries without rewriting what is already in the file, then truncate to
     * the history length exactly as write_history_file does. */
    const char *path = rl_history_path(filename, has_file);
    int32_t want = (int32_t)nelements;
    if (want > history_length) {
        want = history_length;
    }
    FILE *file = fopen(path, "a");
    if (file == NULL) {
        return;
    }
    for (int32_t offset = history_length - want + 1; offset <= history_length; offset++) {
        HIST_ENTRY *entry = history_get(offset);
        if (entry != NULL && entry->line != NULL) {
            fputs(entry->line, file);
            fputc('\n', file);
        }
    }
    fclose(file);
    if (rl_history_length >= 0) {
        history_truncate_file(path, rl_history_length);
    }
#else
    (void)nelements;
    (void)filename;
    (void)has_file;
#endif
}

/* --------------------------------------------------------------------- */
/* Completion and hooks                                                   */
/* --------------------------------------------------------------------- */

void pyib_rl_set_completer(double func, int32_t tag) {
    void *callback = tag == PYIB_TAG_NONE ? NULL : rl_callback_of(func, tag);
    if (tag != PYIB_TAG_NONE && callback == NULL) {
        fprintf(stderr, "pyib: readline.set_completer expects a function or None\n");
        exit(1);
    }
#ifdef HAVE_READLINE
    rl_completion_entry_function = callback != NULL ? rl_completion_trampoline : NULL;
#endif
    rl_completer_value = func;
    rl_completer_tag = callback != NULL ? tag : PYIB_TAG_NONE;
    rl_completer_index = callback != NULL ? (tag == PYIB_TAG_FUNCTION ? (int32_t)func
                                                                      : (int32_t)pyib_list_value_ptrs[pyib_list_index(func)][0])
                                          : -1;
}

double pyib_rl_get_completer(int32_t *out_tag) {
    *out_tag = rl_completer_tag;
    return rl_completer_value;
}

double pyib_rl_get_completer_delims(void) {
#ifdef HAVE_READLINE
    const char *delims = rl_completer_word_break_characters != NULL
                             ? rl_completer_word_break_characters
                             : "";
    return pyib_str_new(delims, (int32_t)strlen(delims));
#else
    return pyib_str_new("", 0);
#endif
}

void pyib_rl_set_completer_delims(double text) {
#ifdef HAVE_READLINE
    rl_completer_word_break_characters = strdup(pyib_str_buffer(text));
#else
    (void)text;
#endif
}

double pyib_rl_get_begidx(void) {
#ifdef HAVE_READLINE
    return (double)rl_word_begin;
#else
    return 0.0;
#endif
}

double pyib_rl_get_endidx(void) {
#ifdef HAVE_READLINE
    return (double)rl_word_end;
#else
    return 0.0;
#endif
}

double pyib_rl_get_completion_type(void) {
#ifdef HAVE_READLINE
    return (double)rl_completion_type;
#else
    return 0.0;
#endif
}

void pyib_rl_set_startup_hook(double func, int32_t tag) {
    void *callback = tag == PYIB_TAG_NONE ? NULL : rl_callback_of(func, tag);
    if (tag != PYIB_TAG_NONE && callback == NULL) {
        fprintf(stderr, "pyib: readline.set_startup_hook expects a function or None\n");
        exit(1);
    }
    rl_startup_hook_index = callback != NULL
                                ? (tag == PYIB_TAG_FUNCTION ? (int32_t)func
                                                            : (int32_t)pyib_list_value_ptrs[pyib_list_index(func)][0])
                                : -1;
#ifdef HAVE_READLINE
    rl_startup_hook = callback != NULL ? rl_startup_trampoline : NULL;
#endif
}

void pyib_rl_set_pre_input_hook(double func, int32_t tag) {
    void *callback = tag == PYIB_TAG_NONE ? NULL : rl_callback_of(func, tag);
    if (tag != PYIB_TAG_NONE && callback == NULL) {
        fprintf(stderr, "pyib: readline.set_pre_input_hook expects a function or None\n");
        exit(1);
    }
    rl_pre_input_hook_index = callback != NULL
                                  ? (tag == PYIB_TAG_FUNCTION ? (int32_t)func
                                                              : (int32_t)pyib_list_value_ptrs[pyib_list_index(func)][0])
                                  : -1;
#ifdef HAVE_READLINE
    rl_pre_input_hook = callback != NULL ? rl_pre_input_trampoline : NULL;
#endif
}

/* --------------------------------------------------------------------- */
/* input()                                                                */
/* --------------------------------------------------------------------- */

/* One interactive line, edited by readline when stdin is a terminal and the
 * library was compiled in, otherwise a plain fgets loop. `*out_ok` is zero at
 * end of file -- the emitter turns that into EOFError, CPython's contract.
 *
 * The prompt prints even on the fallback path (CPython writes it to stdout
 * and flushes before reading). The line lands in history under the same rules
 * CPython's hook applies, so an interactive session built on `input()` gets
 * arrow-key recall for free. */
double pyib_input(double prompt, int32_t prompt_tag, int32_t *out_ok) {
    *out_ok = 1;
    const char *prompt_text =
        prompt_tag == PYIB_TAG_STRING ? pyib_str_buffer(prompt) : "";

#ifdef HAVE_READLINE
    if (isatty(fileno(stdin))) {
        char *line = readline(prompt_text);
        if (line == NULL) {
            *out_ok = 0;
            return 0.0;
        }
        rl_maybe_add_history(line);
        double id = pyib_str_new(line, (int32_t)strlen(line));
        free(line);
        return id;
    }
#endif

    fputs(prompt_text, stdout);
    fflush(stdout);

    size_t capacity = 128;
    size_t length = 0;
    char *buffer = malloc(capacity);
    if (buffer == NULL) {
        fprintf(stderr, "pyib: out of memory reading a line\n");
        exit(1);
    }
    int ch;
    while ((ch = fgetc(stdin)) != EOF) {
        if (ch == '\n') {
            break;
        }
        if (length + 1 >= capacity) {
            capacity *= 2;
            char *grown = realloc(buffer, capacity);
            if (grown == NULL) {
                free(buffer);
                fprintf(stderr, "pyib: out of memory reading a line\n");
                exit(1);
            }
            buffer = grown;
        }
        buffer[length++] = (char)ch;
    }
    if (ch == EOF && length == 0) {
        free(buffer);
        *out_ok = 0;
        return 0.0;
    }
#ifdef HAVE_READLINE
    buffer[length] = '\0';
    rl_maybe_add_history(buffer);
#endif
    double id = pyib_str_new(buffer, (int32_t)length);
    free(buffer);
    return id;
}
