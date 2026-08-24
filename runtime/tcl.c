/* Tk bridge, Stage 1: a Tcl interpreter and the four calls `examples/tk_hello.py` needs.
 *
 * Design: TKINTER.md. This is Design A's tcl.c -- the six-symbol wrapper that
 * the whole tkinter architecture rests on, compiled once into `libpyib_rt.a` the
 * way every other runtime source is, and reached through `pyib_tcl_*` the
 * emitter calls. A widget is a path name (`.`, `.w0`) held in `pyib_widget_*`
 * and tagged `PYIB_TAG_WIDGET` in the payload.
 *
 * When the build machine has no Tcl headers the file still compiles: a stub
 * interpreter explains that this pyib was built without Tk support. See
 * `build.rs`'s probe and `TKINTER.md: Paying the cost...`.
 */

#include "pyib_rt.h"

#include <stdbool.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

/* When `HAVE_TCL` is set by build.rs (a `-DHAVE_TCL` from `cc` rather than a
 * `cfg` the Rust side has to invent), the headers exist and the symbols below
 * resolve. Otherwise the whole file is a trap that names the build reason,
 * which is the `STDLIB.md` rule applied to a build option. */
#ifdef HAVE_TCL
#include <tcl.h>
#include <tk.h>

static Tcl_Interp *pyib_interp = NULL;
static bool pyib_tk_ready = false;
static bool pyib_tk_init_tried = false;

/* Widget path table, like `pyib_string_*` but simpler: each row is a heap
 * `strdup` owned here and free'd only when the process goes away. Index 0 is
 * always ".", the root, so a `Tk()` that returns 0.0 is the path `"."`. */
static char **pyib_widget_paths = NULL;
static int32_t pyib_widget_count = 0;
static int32_t pyib_widget_cap = 0;
static int32_t pyib_widget_seq = 0;

static int32_t widget_grow(void) {
    if (pyib_widget_count >= pyib_widget_cap) {
        int32_t cap = pyib_widget_cap == 0 ? 16 : pyib_widget_cap * 2;
        char **next = realloc(pyib_widget_paths, (size_t)cap * sizeof(char *));
        if (next == NULL) {
            fprintf(stderr, "pyib: out of memory in widget table\n");
            exit(1);
        }
        pyib_widget_paths = next;
        pyib_widget_cap = cap;
    }
    return pyib_widget_count++;
}

static double widget_new_path(const char *path) {
    int32_t id = widget_grow();
    pyib_widget_paths[id] = strdup(path);
    if (pyib_widget_paths[id] == NULL) {
        fprintf(stderr, "pyib: out of memory for widget path\n");
        exit(1);
    }
    if (id == 0) {
        /* "." is also the sequence seed; the next widget is ".w1". */
        pyib_widget_seq = 1;
    }
    return (double)id;
}

static const char *widget_path_of(double widget) {
    int32_t id = (int32_t)widget;
    if (id < 0 || id >= pyib_widget_count || pyib_widget_paths[id] == NULL) {
        fprintf(stderr, "pyib: widget id %d is out of range (%d live)\n", id, pyib_widget_count);
        exit(1);
    }
    return pyib_widget_paths[id];
}

/* One interpreter per process, created lazily by the first `Tk()` so a program
 * that imports tkinter but never instantiates a window pays no Tcl cost at all,
 * and trapped only when `Tk_Init` would have needed a display anyway. */
static void ensure_interp(void) {
    if (pyib_interp != NULL) {
        return;
    }
    pyib_interp = Tcl_CreateInterp();
    if (pyib_interp == NULL) {
        fprintf(stderr, "pyib: Tcl_CreateInterp failed\n");
        exit(1);
    }
    if (Tcl_Init(pyib_interp) != TCL_OK) {
        fprintf(stderr, "pyib: Tcl_Init: %s\n", Tcl_GetStringResult(pyib_interp));
        exit(1);
    }
    /* Not fatal in a headless shell: `wish` would fail the same way, and the
     * test harness that diffs the *Tcl command stream* still has a live
     * interpreter to feed `Tcl_Eval` to -- `label` and `pack` do not require a
     * mapped window. Record and carry on. */
    if (!pyib_tk_init_tried) {
        pyib_tk_init_tried = true;
        if (Tk_Init(pyib_interp) == TCL_OK) {
            pyib_tk_ready = true;
        } else {
            fprintf(stderr, "pyib: Tk_Init: %s\n", Tcl_GetStringResult(pyib_interp));
        }
    }
}

void pyib_tcl_init(void) {
    ensure_interp();
}

void pyib_tcl_eval(const char *text, int32_t length) {
    ensure_interp();
    /* Tcl_Eval wants NUL termination. `text` is a byte buffer with a separate
     * length, so copy once. Stage 2 will replace this with the object API and
     * proper quoting; for Stage 1 concatenation *is* the whole surface. */
    char *copy = malloc((size_t)length + 1);
    if (copy == NULL) {
        fprintf(stderr, "pyib: out of memory in Tcl_Eval\n");
        exit(1);
    }
    memcpy(copy, text, (size_t)length);
    copy[length] = '\0';
    /* Echo the command when the test harness asks for it -- Stage 2's whole
     * testing story is diffing the *generated* Tcl command string, not the
     * window, so the runtime has to expose it. `PYIB_TCL_ECHO=1` prints to
     * stderr, which keeps stdout clean for the program under test. */
    if (getenv("PYIB_TCL_ECHO") != NULL) {
        fprintf(stderr, "[tcl] %s\n", copy);
    }
    int code = Tcl_Eval(pyib_interp, copy);
    free(copy);
    if (code != TCL_OK) {
        fprintf(stderr, "pyib: Tcl_Eval: %s\n", Tcl_GetStringResult(pyib_interp));
        exit(1);
    }
}

double pyib_tcl_result(void) {
    ensure_interp();
    const char *result = Tcl_GetStringResult(pyib_interp);
    int32_t len = (int32_t)strlen(result);
    return pyib_str_new(result, len);
}

static double widget_new(double parent, const char *class_name, double text) {
    ensure_interp();
    const char *parent_path = widget_path_of(parent);

    /* Allocate a fresh path: child of parent. Tk's own naming is ".w0" off
     * root, ".w0.w1" off a frame; keeping one counter and appending ".wN" is
     * enough for Stage 1 and matches the Tcl script `label .x -text {hi}` the
     * probe above emits. */
    char new_path[64];
    if (strcmp(parent_path, ".") == 0) {
        snprintf(new_path, sizeof(new_path), ".w%d", pyib_widget_seq++);
    } else {
        snprintf(new_path, sizeof(new_path), "%s.w%d", parent_path, pyib_widget_seq++);
    }

    /* Build the Tcl command. Stage 2 replaces this concatenation with the object
     * API and brace quoting; for Stage 1 `text` is the only user value and it
     * is rendered with `%.s` inside braces, which is safe for the hello case. */
    const char *text_bytes = "";
    int32_t text_len = 0;
    if (text != 0.0 || 1) {
        /* `text` arrives as a string id when the call had a `text=` keyword, else
         * as 0.0 when the caller left it at its default. Treat 0.0 as empty. */
        if (text != 0.0) {
            text_bytes = pyib_str_buffer(text);
            text_len = pyib_str_length(text);
        }
    }
    /* Escape the one byte Stage 1 cannot get away without: '}' closes a brace,
     * so it is backslashed. A full implementation uses Tcl_NewStringObj. */
    char *escaped = NULL;
    int32_t escaped_len = text_len;
    for (int32_t i = 0; i < text_len; i++) {
        if (text_bytes[i] == '}') escaped_len++;
    }
    escaped = malloc((size_t)escaped_len + 1);
    if (escaped == NULL) {
        fprintf(stderr, "pyib: out of memory escaping text\n");
        exit(1);
    }
    int32_t at = 0;
    for (int32_t i = 0; i < text_len; i++) {
        if (text_bytes[i] == '}') escaped[at++] = '\\';
        escaped[at++] = text_bytes[i];
    }
    escaped[at] = '\0';

    char script[512];
    int n;
    if (text != 0.0) {
        if (getenv("PYIB_TCL_ECHO") != NULL) {
            fprintf(stderr, "[tcl] %s %s -text {%s}\n", class_name, new_path, escaped);
        }
        n = snprintf(script, sizeof(script), "%s %s -text {%s}", class_name, new_path, escaped);
    } else {
        if (getenv("PYIB_TCL_ECHO") != NULL) {
            fprintf(stderr, "[tcl] %s %s\n", class_name, new_path);
        }
        n = snprintf(script, sizeof(script), "%s %s", class_name, new_path);
    }
    free(escaped);
    if (n < 0 || (size_t)n >= sizeof(script)) {
        fprintf(stderr, "pyib: widget command too long\n");
        exit(1);
    }
    if (Tcl_Eval(pyib_interp, script) != TCL_OK) {
        fprintf(stderr, "pyib: %s: %s\n", script, Tcl_GetStringResult(pyib_interp));
        exit(1);
    }
    return widget_new_path(new_path);
}

void pyib_widget_pack(double widget) {
    ensure_interp();
    const char *path = widget_path_of(widget);
    char script[128];
    snprintf(script, sizeof(script), "pack %s", path);
    if (getenv("PYIB_TCL_ECHO") != NULL) {
        fprintf(stderr, "[tcl] %s\n", script);
    }
    if (Tcl_Eval(pyib_interp, script) != TCL_OK) {
        fprintf(stderr, "pyib: %s: %s\n", script, Tcl_GetStringResult(pyib_interp));
        exit(1);
    }
}

void pyib_widget_grid(double widget) {
    ensure_interp();
    const char *path = widget_path_of(widget);
    char script[128];
    snprintf(script, sizeof(script), "grid %s", path);
    if (getenv("PYIB_TCL_ECHO") != NULL) {
        fprintf(stderr, "[tcl] %s\n", script);
    }
    if (Tcl_Eval(pyib_interp, script) != TCL_OK) {
        fprintf(stderr, "pyib: %s: %s\n", script, Tcl_GetStringResult(pyib_interp));
        exit(1);
    }
}

void pyib_tk_mainloop(double widget) {
    (void)widget;
    ensure_interp();
    if (getenv("PYIB_TK_NO_BLOCK") != NULL) {
        return;
    }
    if (!pyib_tk_ready) {
        /* Headless: nothing to pump, so return rather than block on a missing
         * display. A program that reaches this on a machine with a display *does*
         * have pyib_tk_ready true, so the loop below runs. */
        return;
    }
    Tk_MainLoop();
}

double pyib_widget_path(double widget) {
    const char *path = widget_path_of(widget);
    return pyib_str_new(path, (int32_t)strlen(path));
}

double pyib_tk_new(void) {
    ensure_interp();
    if (pyib_widget_count == 0) {
        return widget_new_path(".");
    }
    return (double)0;
}

double pyib_label_new(double parent, double text) { return widget_new(parent, "label", text); }
double pyib_button_new(double parent, double text) { return widget_new(parent, "button", text); }
double pyib_frame_new(double parent) { return widget_new(parent, "frame", 0.0); }

#else /* !HAVE_TCL -- stub that names the build reason. */

void pyib_tcl_init(void) {
    fprintf(stderr, "pyib: 'tkinter' is not provided by this pyib (built without Tcl/Tk headers)\n");
    fprintf(stderr, "pyib: install tcl-tk and rebuild pyib to enable it\n");
    exit(1);
}
void pyib_tcl_eval(const char *text, int32_t length) { (void)text; (void)length; pyib_tcl_init(); }
double pyib_tcl_result(void) { pyib_tcl_init(); return 0; }
double pyib_tk_new(void) { pyib_tcl_init(); return 0; }
double pyib_label_new(double parent, double text) { (void)parent; (void)text; pyib_tcl_init(); return 0; }
double pyib_button_new(double parent, double text) { (void)parent; (void)text; pyib_tcl_init(); return 0; }
double pyib_frame_new(double parent) { (void)parent; pyib_tcl_init(); return 0; }
void pyib_widget_pack(double widget) { (void)widget; pyib_tcl_init(); }
void pyib_widget_grid(double widget) { (void)widget; pyib_tcl_init(); }
void pyib_tk_mainloop(double widget) { (void)widget; pyib_tcl_init(); }
double pyib_widget_path(double widget) { (void)widget; pyib_tcl_init(); return 0; }

#endif
