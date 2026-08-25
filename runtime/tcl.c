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

static void ensure_interp(void);
static const char *widget_path_of(double widget);
static double widget_new_opts(double parent, const char *class_name, double options);
static double widget_new_path(const char *path);
static int32_t widget_grow(void);
static const char *var_name_of(double var);
static int32_t var_grow(void);
static void pyib_tcl_idle_gc(ClientData data);

static Tcl_Interp *pyib_interp = NULL;
static bool pyib_tk_ready = false;
static bool pyib_tk_init_tried = false;

/* Widget path table, like `pyib_string_*` but simpler: each row is a heap
 * `strdup` owned here and free'd only when the process goes away. Index 0 is
 * always ".", the root, so a `Tk()` that returns 0.0 is the path `"."`. */
static char **pyib_widget_paths = NULL;
static int *pyib_widget_cbs = NULL;
static int32_t pyib_widget_count = 0;
static int32_t pyib_widget_cap = 0;
static int32_t pyib_widget_seq = 0;
static int32_t pyib_widget_free_head = -1;

/* Variable table: Tcl global vars `pyib_var_0` ... */
static char **pyib_var_names = NULL;
static int32_t pyib_var_count = 0;
static int32_t pyib_var_cap = 0;

static const char *var_name_of(double var) {
    int32_t id = (int32_t)var;
    if (id < 0 || id >= pyib_var_count || pyib_var_names[id] == NULL) {
        fprintf(stderr, "pyib: var id %d out of range\n", id);
        exit(1);
    }
    return pyib_var_names[id];
}

static int32_t widget_grow(void) {
    if (pyib_widget_free_head != -1) {
        int32_t id = pyib_widget_free_head;
        pyib_widget_free_head = pyib_widget_cbs[id];
        pyib_widget_cbs[id] = -1;
        return id;
    }
    if (pyib_widget_count >= pyib_widget_cap) {
        int32_t cap = pyib_widget_cap == 0 ? 16 : pyib_widget_cap * 2;
        char **next_paths = realloc(pyib_widget_paths, (size_t)cap * sizeof(char *));
        int *next_cbs = realloc(pyib_widget_cbs, (size_t)cap * sizeof(int));
        if (next_paths == NULL || next_cbs == NULL) {
            fprintf(stderr, "pyib: out of memory in widget table\n");
            exit(1);
        }
        pyib_widget_paths = next_paths;
        pyib_widget_cbs = next_cbs;
        for (int32_t i = pyib_widget_cap; i < cap; i++) pyib_widget_cbs[i] = -1;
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

static int32_t var_grow(void) {
    if (pyib_var_count >= pyib_var_cap) {
        int32_t cap = pyib_var_cap == 0 ? 16 : pyib_var_cap * 2;
        char **next = realloc(pyib_var_names, (size_t)cap * sizeof(char *));
        if (next == NULL) { fprintf(stderr, "pyib: out of memory in var table\n"); exit(1); }
        pyib_var_names = next;
        pyib_var_cap = cap;
    }
    return pyib_var_count++;
}

double pyib_var_new(double value, int32_t tag) {
    ensure_interp();
    int32_t id = var_grow();
    char name[32];
    snprintf(name, sizeof(name), "pyib_var_%d", id);
    pyib_var_names[id] = strdup(name);
    if (tag == PYIB_TAG_STRING) {
        const char *s = pyib_str_buffer(value);
        int32_t len = pyib_str_length(value);
        char *copy = malloc((size_t)len + 1);
        memcpy(copy, s, (size_t)len);
        copy[len] = '\0';
        Tcl_SetVar(pyib_interp, name, copy, TCL_GLOBAL_ONLY);
        free(copy);
    } else if (tag == PYIB_TAG_INT) {
        char buf[32];
        snprintf(buf, sizeof(buf), "%d", (int)value);
        Tcl_SetVar(pyib_interp, name, buf, TCL_GLOBAL_ONLY);
    } else if (value != 0.0 || tag != 0) {
        char buf[32];
        pyib_format_number(buf, value);
        Tcl_SetVar(pyib_interp, name, buf, TCL_GLOBAL_ONLY);
    } else {
        Tcl_SetVar(pyib_interp, name, "", TCL_GLOBAL_ONLY);
    }
    return (double)id;
}

double pyib_var_get(double var) {
    const char *name = var_name_of(var);
    const char *val = Tcl_GetVar(pyib_interp, name, TCL_GLOBAL_ONLY);
    if (!val) val = "";
    return pyib_str_new(val, (int32_t)strlen(val));
}

void pyib_var_set(double var, double value, int32_t tag) {
    const char *name = var_name_of(var);
    if (tag == PYIB_TAG_STRING) {
        const char *s = pyib_str_buffer(value);
        int32_t len = pyib_str_length(value);
        char *copy = malloc((size_t)len + 1);
        memcpy(copy, s, (size_t)len);
        copy[len] = '\0';
        Tcl_SetVar(pyib_interp, name, copy, TCL_GLOBAL_ONLY);
        free(copy);
    } else if (tag == PYIB_TAG_INT) {
        char buf[32];
        snprintf(buf, sizeof(buf), "%d", (int)value);
        Tcl_SetVar(pyib_interp, name, buf, TCL_GLOBAL_ONLY);
    } else {
        char buf[32];
        pyib_format_number(buf, value);
        Tcl_SetVar(pyib_interp, name, buf, TCL_GLOBAL_ONLY);
    }
}

double pyib_entry_new(double parent, double options) {
    return widget_new_opts(parent, "entry", options);
}

double pyib_entry_get(double entry) {
    const char *path = widget_path_of(entry);
    Tcl_Obj *cmd = Tcl_NewListObj(0, NULL);
    Tcl_ListObjAppendElement(pyib_interp, cmd, Tcl_NewStringObj(path, -1));
    Tcl_ListObjAppendElement(pyib_interp, cmd, Tcl_NewStringObj("get", -1));
    int objc; Tcl_Obj **objv;
    Tcl_ListObjGetElements(pyib_interp, cmd, &objc, &objv);
    if (Tcl_EvalObjv(pyib_interp, objc, objv, 0) != TCL_OK) {
        fprintf(stderr, "pyib: %s get: %s\n", path, Tcl_GetStringResult(pyib_interp));
        exit(1);
    }
    const char *res = Tcl_GetStringResult(pyib_interp);
    return pyib_str_new(res, (int32_t)strlen(res));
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
static void pyib_tcl_idle_gc(ClientData data) {
    (void)data;
    // At an event-loop idle there is no user frame on the stack, so the live
    // set is exactly the module globals that pyib_gc_init registered. This is
    // the only place a Tk program collects: a module-body loop header never
    // runs once Tk_MainLoop is entered. TKINTER.md Stage 4.
    pyib_gc_safepoint();
    // Reschedule, so a long-lived GUI keeps collecting. The collector's
    // threshold makes this cheap when nothing was allocated.
    Tcl_DoWhenIdle(pyib_tcl_idle_gc, NULL);
}

static void ensure_interp(void) {
    if (pyib_interp != NULL) {
        return;
    }
    Tcl_FindExecutable(NULL);
    pyib_interp = Tcl_CreateInterp();
    if (pyib_interp == NULL) {
        fprintf(stderr, "pyib: Tcl_CreateInterp failed\n");
        exit(1);
    }
    if (Tcl_Init(pyib_interp) != TCL_OK) {
        fprintf(stderr, "pyib: Tcl_Init: %s\n", Tcl_GetStringResult(pyib_interp));
        exit(1);
    }
    if (!pyib_tk_init_tried) {
        pyib_tk_init_tried = true;
        if (Tk_Init(pyib_interp) == TCL_OK) {
            pyib_tk_ready = true;
            // Stage 4 idle GC disabled for window-show debug — min.c shows without it.
            // Tcl_DoWhenIdle(pyib_tcl_idle_gc, NULL);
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

static const char *tcl_alias(const char *name) {
    if (strcmp(name, "bg") == 0) return "background";
    if (strcmp(name, "fg") == 0) return "foreground";
    if (strcmp(name, "bd") == 0) return "borderwidth";
    if (strcmp(name, "from_") == 0) return "from";
    return name;
}

/* Stage 3 callbacks: Button(command=func). `TKINTER.md:193`. A Tcl command
 * `pyib_cb_N` is created for each distinct function value that reaches a
 * Button, and its ClientData is the function's dense index. The trampoline
 * looks it up in the same table `CallValue` would have switched on, which is
 * why plain functions already work and closures are the only remaining gap. */
static void *pyib_callback_table[2048];
static int pyib_callback_seq = 0;

void pyib_register_callback(int index, void *fn) {
    if (index >= 0 && index < 2048) pyib_callback_table[index] = fn;
}

static int pyib_callback_trampoline(ClientData data, Tcl_Interp *interp, int objc, Tcl_Obj *const objv[]) {
    (void)interp; (void)objc; (void)objv;
    int idx = (int)(intptr_t)data;
    if (idx < 0 || idx >= 2048 || pyib_callback_table[idx] == NULL) {
        fprintf(stderr, "pyib: callback %d not registered\n", idx);
        return TCL_ERROR;
    }
    typedef struct { double payload; int32_t tag; } Tagged;
    Tagged (*fn)(void) = (Tagged (*)(void))pyib_callback_table[idx];
    // If the callback raises, it sets pyib_exc_type; do not unwind through Tcl.
    // Return TCL_ERROR so Tcl knows, and let the next pyib safepoint or call
    // propagate. The doc's "must not unwind through Tcl's C frames" is this.
    // For Stage 3 minimal, just call and return OK; exception flag is checked
    // by the next emitted propagation site, not here.
    fn();
    return TCL_OK;
}

static double widget_new_opts(double parent, const char *class_name, double options) {
    ensure_interp();
    const char *parent_path = widget_path_of(parent);

    char new_path[64];
    if (strcmp(parent_path, ".") == 0) {
        snprintf(new_path, sizeof(new_path), ".w%d", pyib_widget_seq++);
    } else {
        snprintf(new_path, sizeof(new_path), "%s.w%d", parent_path, pyib_widget_seq++);
    }

    /* Build a Tcl list `class new_path -opt val ...` and eval it with the
     * object API so quoting is Tcl's job, not ours. Stage 1 concatenated
     * inside braces and only escaped `}`; that is a Tcl injection for any
     * string containing `{`, `[`, `$` or `\`. */
    Tcl_Obj *cmd = Tcl_NewListObj(0, NULL);
    Tcl_ListObjAppendElement(pyib_interp, cmd, Tcl_NewStringObj(class_name, -1));
    Tcl_ListObjAppendElement(pyib_interp, cmd, Tcl_NewStringObj(new_path, -1));
    int widget_command_idx = -1;

    if (pyib_next_dict_id > 0) {
        int32_t dict = pyib_dict_index(options);
        int32_t len = pyib_dict_lengths[dict];
        const double *kvals = pyib_dict_key_values[dict];
        const int32_t *ktags = pyib_dict_key_tags[dict];
        const double *vals = pyib_dict_values[dict];
        const int32_t *vtags = pyib_dict_value_tags[dict];
        for (int32_t i = 0; i < len; i++) {
            const char *key = pyib_str_buffer(kvals[i]);
            int32_t klen = pyib_str_length(kvals[i]);
            char keybuf[64];
            if (klen >= (int32_t)sizeof(keybuf)) continue;
            memcpy(keybuf, key, klen);
            keybuf[klen] = '\0';
            const char *mapped = tcl_alias(keybuf);
            double v = vals[i];
            int32_t vt = vtags[i];
            if (strcmp(mapped, "command") == 0 && (vt == PYIB_TAG_FUNCTION || vt == PYIB_TAG_CLOSURE)) {
                int func_idx;
                bool is_closure = (vt == PYIB_TAG_CLOSURE);
                if (is_closure) {
                    int32_t list = pyib_list_index(v);
                    func_idx = (int)pyib_list_value_ptrs[list][0];
                    int32_t clen = pyib_list_lengths[list];
                    if (clen > 1) {
                        fprintf(stderr, "pyib: Button(command=lambda capturing) not yet supported\n");
                        exit(1);
                    }
                } else {
                    func_idx = (int)v;
                }
                char cb_name[32];
                snprintf(cb_name, sizeof(cb_name), "pyib_cb_%d", pyib_callback_seq++);
                Tcl_CreateObjCommand(pyib_interp, cb_name, pyib_callback_trampoline, (ClientData)(intptr_t)func_idx, NULL);
                Tcl_ListObjAppendElement(pyib_interp, cmd, Tcl_NewStringObj("-command", -1));
                Tcl_ListObjAppendElement(pyib_interp, cmd, Tcl_NewStringObj(cb_name, -1));
                widget_command_idx = func_idx;
                continue;
            }
            if ((strcmp(mapped, "textvariable") == 0 || strcmp(mapped, "variable") == 0) && vt == PYIB_TAG_VAR) {
                const char *vname = var_name_of(v);
                char optname2[72];
                snprintf(optname2, sizeof(optname2), "-%s", mapped);
                Tcl_ListObjAppendElement(pyib_interp, cmd, Tcl_NewStringObj(optname2, -1));
                Tcl_ListObjAppendElement(pyib_interp, cmd, Tcl_NewStringObj(vname, -1));
                continue;
            }
            char optname[72];
            snprintf(optname, sizeof(optname), "-%s", mapped);
            Tcl_ListObjAppendElement(pyib_interp, cmd, Tcl_NewStringObj(optname, -1));
            if (vt == PYIB_TAG_STRING) {
                const char *s = pyib_str_buffer(v);
                int32_t slen = pyib_str_length(v);
                Tcl_ListObjAppendElement(pyib_interp, cmd, Tcl_NewStringObj(s, slen));
            } else if (vt == PYIB_TAG_INT) {
                char num[32];
                int n2 = snprintf(num, sizeof(num), "%d", (int)v);
                Tcl_ListObjAppendElement(pyib_interp, cmd, Tcl_NewStringObj(num, n2));
            } else {
                char num[32];
                pyib_format_number(num, v);
                Tcl_ListObjAppendElement(pyib_interp, cmd, Tcl_NewStringObj(num, (int)strlen(num)));
            }
        }
    }

    if (getenv("PYIB_TCL_ECHO") != NULL) {
        const char *s = Tcl_GetStringFromObj(cmd, NULL);
        fprintf(stderr, "[tcl] %s\n", s);
    }
    int objc;
    Tcl_Obj **objv;
    Tcl_ListObjGetElements(pyib_interp, cmd, &objc, &objv);
    int code = Tcl_EvalObjv(pyib_interp, objc, objv, 0);
    if (code != TCL_OK) {
        const char *s = Tcl_GetStringFromObj(cmd, NULL);
        fprintf(stderr, "pyib: %s: %s\n", s, Tcl_GetStringResult(pyib_interp));
        exit(1);
    }
    double wid = widget_new_path(new_path);
    if (widget_command_idx != -1) {
        pyib_widget_cbs[(int)wid] = widget_command_idx;
    }
    return wid;
}

static double widget_new(double parent, const char *class_name, double text) {
    double dict = pyib_dict_new();
    if (text != 0.0) {
        double key = pyib_str_new("text", 4);
        pyib_dict_store(dict, key, PYIB_TAG_STRING, text, PYIB_TAG_STRING);
    }
    return widget_new_opts(parent, class_name, dict);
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

void pyib_widget_invoke(double widget) {
    int id = (int)widget;
    if (id < 0 || id >= pyib_widget_count) {
        fprintf(stderr, "pyib: widget id %d is out of range for invoke\n", id);
        exit(1);
    }
    int idx = pyib_widget_cbs[id];
    if (idx < 0) {
        fprintf(stderr, "pyib: widget %s has no command\n", widget_path_of(widget));
        exit(1);
    }
    pyib_callback_trampoline((ClientData)(intptr_t)idx, pyib_interp, 0, NULL);
}

void pyib_widget_destroy(double widget) {
    int id = (int)widget;
    if (id <= 0 || id >= pyib_widget_count || pyib_widget_paths[id] == NULL) {
        fprintf(stderr, "pyib: widget id %d is out of range for destroy\n", id);
        exit(1);
    }
    const char *path = pyib_widget_paths[id];
    char script[128];
    snprintf(script, sizeof(script), "destroy %s", path);
    if (Tcl_Eval(pyib_interp, script) != TCL_OK) {
        fprintf(stderr, "pyib: %s: %s\n", script, Tcl_GetStringResult(pyib_interp));
        exit(1);
    }
    free(pyib_widget_paths[id]);
    pyib_widget_paths[id] = NULL;
    pyib_widget_cbs[id] = pyib_widget_free_head;
    pyib_widget_free_head = id;
}

void pyib_tk_mainloop(double widget) {
    (void)widget;
    ensure_interp();
    if (getenv("PYIB_TK_NO_BLOCK") != NULL) {
        return;
    }
    if (!pyib_tk_ready) {
        return;
    }
    // macOS: command-line Tk starts in background, window in dock. Deiconify
    // so it shows without clicking the dock icon, and raise/focus so it comes
    // front. Without this the window appears only after dock click and may
    // appear hung.
    Tcl_Eval(pyib_interp, "catch {wm deiconify .; update; raise .; focus -force .}");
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

double pyib_label_new(double parent, double options) { return widget_new_opts(parent, "label", options); }
double pyib_button_new(double parent, double options) { return widget_new_opts(parent, "button", options); }
double pyib_frame_new(double parent, double options) { return widget_new_opts(parent, "frame", options); }
double pyib_checkbutton_new(double parent, double options) { return widget_new_opts(parent, "checkbutton", options); }
double pyib_radiobutton_new(double parent, double options) { return widget_new_opts(parent, "radiobutton", options); }
double pyib_scale_new(double parent, double options) { return widget_new_opts(parent, "scale", options); }
double pyib_listbox_new(double parent, double options) { return widget_new_opts(parent, "listbox", options); }
double pyib_scrollbar_new(double parent, double options) { return widget_new_opts(parent, "scrollbar", options); }
double pyib_toplevel_new(double parent, double options) { return widget_new_opts(parent, "toplevel", options); }

#else /* !HAVE_TCL -- stub that names the build reason. */

void pyib_tcl_init(void) {
    fprintf(stderr, "pyib: 'tkinter' is not provided by this pyib (built without Tcl/Tk headers)\n");
    fprintf(stderr, "pyib: install tcl-tk and rebuild pyib to enable it\n");
    exit(1);
}
void pyib_tcl_eval(const char *text, int32_t length) { (void)text; (void)length; pyib_tcl_init(); }
double pyib_tcl_result(void) { pyib_tcl_init(); return 0; }
double pyib_tk_new(void) { pyib_tcl_init(); return 0; }
double pyib_label_new(double parent, double options) { (void)parent; (void)options; pyib_tcl_init(); return 0; }
double pyib_button_new(double parent, double options) { (void)parent; (void)options; pyib_tcl_init(); return 0; }
double pyib_frame_new(double parent, double options) { (void)parent; (void)options; pyib_tcl_init(); return 0; }
double pyib_checkbutton_new(double parent, double options) { (void)parent; (void)options; pyib_tcl_init(); return 0; }
double pyib_radiobutton_new(double parent, double options) { (void)parent; (void)options; pyib_tcl_init(); return 0; }
double pyib_scale_new(double parent, double options) { (void)parent; (void)options; pyib_tcl_init(); return 0; }
double pyib_listbox_new(double parent, double options) { (void)parent; (void)options; pyib_tcl_init(); return 0; }
double pyib_scrollbar_new(double parent, double options) { (void)parent; (void)options; pyib_tcl_init(); return 0; }
double pyib_toplevel_new(double parent, double options) { (void)parent; (void)options; pyib_tcl_init(); return 0; }
void pyib_widget_pack(double widget) { (void)widget; pyib_tcl_init(); }
void pyib_widget_grid(double widget) { (void)widget; pyib_tcl_init(); }
void pyib_widget_invoke(double widget) { (void)widget; pyib_tcl_init(); }
void pyib_widget_destroy(double widget) { (void)widget; pyib_tcl_init(); }
void pyib_tk_mainloop(double widget) { (void)widget; pyib_tcl_init(); }
double pyib_widget_path(double widget) { (void)widget; pyib_tcl_init(); return 0; }
void pyib_register_callback(int index, void *fn) { (void)index; (void)fn; pyib_tcl_init(); }
double pyib_var_new(double value, int32_t tag) { (void)value; (void)tag; pyib_tcl_init(); return 0; }
double pyib_var_get(double var) { (void)var; pyib_tcl_init(); return 0; }
void pyib_var_set(double var, double value, int32_t tag) { (void)var; (void)value; (void)tag; pyib_tcl_init(); }
double pyib_entry_new(double parent, double options) { (void)parent; (void)options; pyib_tcl_init(); return 0; }
double pyib_entry_get(double entry) { (void)entry; pyib_tcl_init(); return 0; }

#endif
