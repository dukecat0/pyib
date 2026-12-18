/* Tk bridge, Stage 1: a Tcl interpreter and the four calls `examples/tk_hello.py` needs.
 *
 * Design: DESIGN.md#tkinter. This is Design A's tcl.c -- the six-symbol wrapper that
 * the whole tkinter architecture rests on, compiled once into `libpyib_rt.a` the
 * way every other runtime source is, and reached through `pyib_tcl_*` the
 * emitter calls. A widget is a path name (`.`, `.w0`) held in `pyib_widget_*`
 * and tagged `PYIB_TAG_WIDGET` in the payload.
 *
 * When the build machine has no Tcl headers the file still compiles: a stub
 * interpreter explains that this pyib was built without Tk support. See
 * `build.rs`'s probe and `DESIGN.md#tkinter`.
 */

#include "pyib_rt.h"

#include <stdbool.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

/* When `HAVE_TCL` is set by build.rs (a `-DHAVE_TCL` from `cc` rather than a
 * `cfg` the Rust side has to invent), the headers exist and the symbols below
 * resolve. Otherwise the whole file is a trap that names the build reason,
 * which is the `DESIGN.md#standard-library` rule applied to a build option. */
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

static Tcl_Interp *pyib_interp = NULL;

/* Evaluate a command list built here, and release it.
 *
 * Every Tcl command in this file is built as a list object and handed to
 * `Tcl_EvalObjv`, and until this existed not one of them was ever freed: 72
 * `Tcl_NewListObj` calls, no `Tcl_DecrRefCount` anywhere. A fresh object starts
 * at refcount 0 and the elements appended to it are owned by the list, so the
 * whole command -- the list and every string in it -- leaked on each call. That
 * is DESIGN.md#memory's widget leak: ~640 bytes a widget, and the same per call for
 * every other Tk operation a program performs in a loop.
 *
 * The refcount is raised and lowered around the eval rather than merely lowered
 * afterwards, which is the protocol Tcl documents: an object at refcount 0 is
 * unowned, and anything that takes a temporary reference during the call would
 * be entitled to free it.
 *
 * One door rather than a `Tcl_DecrRefCount` at each site, because there were 72
 * of them and the shape they share -- get the elements, eval, check the code --
 * is exactly what a caller wants to stop repeating. */
static int tcl_eval_cmd(Tcl_Obj *cmd) {
    int objc;
    Tcl_Obj **objv;
    Tcl_IncrRefCount(cmd);
    Tcl_ListObjGetElements(pyib_interp, cmd, &objc, &objv);
    int code = Tcl_EvalObjv(pyib_interp, objc, objv, 0);
    Tcl_DecrRefCount(cmd);
    return code;
}

/* The same, for a caller whose failure message is the command's own text.
 *
 * The text belongs to the object, so it has to be read before the release --
 * which is the whole reason this is a second door rather than a flag: a caller
 * that reads `cmd` after `tcl_eval_cmd` returned would be reading freed memory,
 * and that is exactly the mistake this change is here to stop making. Nothing
 * is released on the failure path because it ends in `exit`. */
static void tcl_eval_cmd_or_die(Tcl_Obj *cmd) {
    int objc;
    Tcl_Obj **objv;
    Tcl_IncrRefCount(cmd);
    Tcl_ListObjGetElements(pyib_interp, cmd, &objc, &objv);
    if (Tcl_EvalObjv(pyib_interp, objc, objv, 0) != TCL_OK) {
        fprintf(stderr, "pyib: %s: %s\n", Tcl_GetStringFromObj(cmd, NULL),
                Tcl_GetStringResult(pyib_interp));
        exit(1);
    }
    Tcl_DecrRefCount(cmd);
}

static bool pyib_tk_ready = false;
/* `Tk()` ran, whether or not Tk came up: with no display it is the headless
 * root the widget calls no-op against, and still the default root a
 * `StringVar()` without a master attaches to (its variable lives in Tcl). */
static bool pyib_tk_root_made = false;
static bool pyib_tk_init_tried = false;
static bool pyib_tcl_only = false;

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
static char **pyib_image_names = NULL;
static int32_t pyib_image_count = 0;
static int32_t pyib_image_cap = 0;
static int32_t image_grow(void){
    if (pyib_image_count >= pyib_image_cap){
        int32_t cap = pyib_image_cap==0?16:pyib_image_cap*2;
        char **next = realloc(pyib_image_names,(size_t)cap*sizeof(char*));
        if(next==NULL){fprintf(stderr,"pyib: out of memory in image table\n");exit(1);}
        pyib_image_names=next; pyib_image_cap=cap;
    }
    return pyib_image_count++;
}
static const char *image_name_of(double img){
    int32_t id=(int32_t)img;
    if(id<0||id>=pyib_image_count||pyib_image_names[id]==NULL){fprintf(stderr,"pyib: image id %d out of range\n",id);exit(1);}
    return pyib_image_names[id];
}

/* A global Tcl variable, read and written through the object API.
 *
 * Not `Tcl_SetVar`/`Tcl_GetVar`, and the reason is a link error that names a
 * symbol appearing nowhere in this file. Both are *macros*: `Tcl_SetVar`
 * expands to `Tcl_SetVar2(interp, name, NULL, ...)` and `Tcl_GetVar` to
 * `Tcl_GetVar2`. Those two are slots 238 and 176 of the stub table -- the old
 * range -- and Tcl 9 keeps them reachable only through the stubs, not as
 * exported symbols of the shared library. A build that does not define
 * `USE_TCL_STUBS` compiles clean against Tcl 9's headers and then fails at the
 * linker with "undefined reference to `Tcl_SetVar2'", which is what CI saw.
 *
 * `Tcl_SetVar2Ex` and `Tcl_GetVar2Ex` are slots 317 and 306, the object-based
 * API Tcl 9 exports normally, and they have existed since 8.5 -- so one
 * spelling serves both. `part2` is NULL for a scalar, exactly as the macros
 * passed it.
 *
 * `Tcl_NewStringObj` copies the bytes, so the caller's buffer is its own
 * afterwards. variable_store holds an extra reference across Tcl_SetVar2Ex:
 * a trace can overwrite the variable while that assignment is still active. */
/* Use Tcl's object constructors, preserving byte lengths and Tcl's scalar
 * formatting (including booleans, zero-valued floats and wide integers). */
static Tcl_Obj *variable_value(double value, int32_t tag, bool initializing) {
    if (tag == PYIB_TAG_STRING) return Tcl_NewStringObj(pyib_str_buffer(value), pyib_str_length(value));
    if (tag == PYIB_TAG_NONE) return Tcl_NewStringObj(initializing ? "" : "None", -1);
    if (tag == PYIB_TAG_FLOAT) return Tcl_NewDoubleObj(value);
    if (tag == PYIB_TAG_BOOL || tag == PYIB_TAG_INT) {
        char text[64];
        int length = pyib_format_int(text, value);
        return Tcl_NewStringObj(text, length);
    }
    fprintf(stderr, "pyib: Tk Variable value type is not supported\n"); exit(1);
}

static void variable_store(const char *name, Tcl_Obj *value) {
    Tcl_IncrRefCount(value);
    Tcl_Obj *result = Tcl_SetVar2Ex(pyib_interp, name, NULL, value, TCL_GLOBAL_ONLY | TCL_LEAVE_ERR_MSG);
    Tcl_DecrRefCount(value);
    if (!result) {
        fprintf(stderr, "pyib: Variable.set: %s\n", Tcl_GetStringResult(pyib_interp)); exit(1);
    }
}

double pyib_var_new(double value, int32_t tag, bool has_master) {
    if (!has_master && !pyib_tk_ready && !pyib_tk_root_made) {
        fprintf(stderr, "pyib: Tk Variable needs a master or a Tk default root\n"); exit(1);
    }
    ensure_interp();
    int32_t id = var_grow();
    char name[32];
    snprintf(name, sizeof(name), "PY_VAR%d", id);
    pyib_var_names[id] = strdup(name);
    variable_store(name, variable_value(value, tag, true));
    return id;
}

double pyib_var_get(double var) {
    Tcl_Obj *value = Tcl_GetVar2Ex(pyib_interp, var_name_of(var), NULL, TCL_GLOBAL_ONLY | TCL_LEAVE_ERR_MSG);
    if (!value) { fprintf(stderr, "pyib: Variable.get: %s\n", Tcl_GetStringResult(pyib_interp)); exit(1); }
    int length;
    const char *text = Tcl_GetStringFromObj(value, &length);
    return pyib_str_new(text, length);
}

void pyib_var_set(double var, double value, int32_t tag) {
    variable_store(var_name_of(var), variable_value(value, tag, false));
}

double pyib_entry_new(double parent, double options) {
    return widget_new_opts(parent, "entry", options);
}

double pyib_entry_get(double entry) {
    const char *path = widget_path_of(entry);
    Tcl_Obj *cmd = Tcl_NewListObj(0, NULL);
    Tcl_ListObjAppendElement(pyib_interp, cmd, Tcl_NewStringObj(path, -1));
    Tcl_ListObjAppendElement(pyib_interp, cmd, Tcl_NewStringObj("get", -1));
    if (tcl_eval_cmd(cmd) != TCL_OK) {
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

/* `word path` -- `pack .w3`, `destroy .w7` -- built as a list and evaluated as
 * one, rather than as a script string.
 *
 * `Tcl_Eval` takes a *script*, which Tcl parses and compiles, and the literals
 * of a compiled script are interned in the interpreter. These commands carry a
 * widget path, so every call is a different script: a program that creates and
 * destroys widgets in a loop was handing Tcl a new script to compile each time.
 * That is the residue DESIGN.md#memory's widget leak still had after the command
 * objects were released -- ~109 bytes a widget, all of it inside Tcl.
 *
 * The object form skips the compiler entirely, which is also the reason
 * `widget_new_opts` gives for building its command this way: quoting is Tcl's
 * job, not a `snprintf`'s. */
static int tcl_eval_word_path(const char *word, const char *path) {
    Tcl_Obj *cmd = Tcl_NewListObj(0, NULL);
    /* `word` may be two words -- "pack forget" -- so it is split by Tcl rather
     * than appended whole, which would make one command name out of it. */
    Tcl_Obj *parts = Tcl_NewStringObj(word, -1);
    Tcl_IncrRefCount(parts);
    int count;
    Tcl_Obj **items;
    if (Tcl_ListObjGetElements(pyib_interp, parts, &count, &items) == TCL_OK) {
        for (int i = 0; i < count; i++) {
            Tcl_ListObjAppendElement(pyib_interp, cmd, items[i]);
        }
    } else {
        Tcl_ListObjAppendElement(pyib_interp, cmd, Tcl_NewStringObj(word, -1));
    }
    Tcl_DecrRefCount(parts);
    Tcl_ListObjAppendElement(pyib_interp, cmd, Tcl_NewStringObj(path, -1));
    return tcl_eval_cmd(cmd);
}

/* One interpreter per process, created lazily by the first `Tk()` so a program
 * that imports tkinter but never instantiates a window pays no Tcl cost at all,
 * and trapped only when `Tk_Init` would have needed a display anyway. */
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
}

/* Tcl variables and traces do not require a display. Only an explicit Tk()
 * loads the Tk package and enters its platform GUI initialization. */
static void ensure_tk(void) {
    ensure_interp();
    if (!pyib_tk_init_tried) {
        pyib_tk_init_tried = true;
        if (Tk_Init(pyib_interp) == TCL_OK) {
            pyib_tk_ready = true;
        } else {
            pyib_tk_ready = false;
        }
    }
}

double pyib_tcl_new(void) {
    if (pyib_interp != NULL) {
        fprintf(stderr, "pyib: multiple Tcl/Tk interpreters are not supported\n"); exit(1);
    }
    ensure_interp();
    pyib_tcl_only = true;
    return widget_new_path(".");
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

/* Stage 3 callbacks: Button(command=func). `DESIGN.md#tkinter`. A Tcl command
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
    if (pyib_tcl_only) {
        fprintf(stderr, "pyib: Tk widgets require Tk; Tcl() has not loaded Tk\n"); exit(1);
    }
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
            if (vt == PYIB_TAG_IMAGE && strcmp(mapped,"image")==0) {
                const char *iname=image_name_of(v);
                Tcl_ListObjAppendElement(pyib_interp, cmd, Tcl_NewStringObj(iname,-1));
                continue;
            }
            if ((vt==PYIB_TAG_LIST || vt==PYIB_TAG_TUPLE) && strcmp(mapped,"font")==0) {
                int32_t lid = pyib_list_index(v);
                int32_t llen = pyib_list_lengths[lid];
                double *lvals = pyib_list_value_ptrs[lid];
                int32_t *ltags = pyib_list_tag_ptrs[lid];
                Tcl_Obj *fontObj = Tcl_NewListObj(0,NULL);
                for(int32_t j=0;j<llen;j++){
                    double fv=lvals[j]; int32_t ft=ltags[j];
                    if(ft==PYIB_TAG_STRING) Tcl_ListObjAppendElement(pyib_interp, fontObj, Tcl_NewStringObj(pyib_str_buffer(fv), pyib_str_length(fv)));
                    else { char buf[32]; pyib_format_number(buf,fv); Tcl_ListObjAppendElement(pyib_interp, fontObj, Tcl_NewStringObj(buf,-1)); }
                }
                const char *fontStr = Tcl_GetString(fontObj);
                Tcl_ListObjAppendElement(pyib_interp, cmd, Tcl_NewStringObj(fontStr,-1));
                // The text was copied into the element above, so the list that
                // rendered it is finished with here.
                Tcl_DecrRefCount(fontObj);
                continue;
            }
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
    if (!pyib_tk_ready) {
        // Headless (no $DISPLAY): Tk commands not available, but keep path table so
        // program can continue headless and still emit command stream for diff tests.
        // The command still has to be released -- this path is the one a
        // headless run takes for *every* widget it builds.
        Tcl_DecrRefCount(cmd);
        double wid = widget_new_path(new_path);
        if (widget_command_idx != -1) pyib_widget_cbs[(int)wid] = widget_command_idx;
        return wid;
    }
    tcl_eval_cmd_or_die(cmd);
    double wid = widget_new_path(new_path);
    if (widget_command_idx != -1) {
        pyib_widget_cbs[(int)wid] = widget_command_idx;
    }
    return wid;
}

void pyib_widget_pack(double widget) {
    ensure_interp();
    const char *path = widget_path_of(widget);
    if (getenv("PYIB_TCL_ECHO") != NULL) {
        fprintf(stderr, "[tcl] pack %s\n", path);
    }
    if (tcl_eval_word_path("pack", path) != TCL_OK) {
        fprintf(stderr, "pyib: pack %s: %s\n", path, Tcl_GetStringResult(pyib_interp));
        exit(1);
    }
}

void pyib_widget_grid(double widget) {
    ensure_interp();
    const char *path = widget_path_of(widget);
    if (getenv("PYIB_TCL_ECHO") != NULL) {
        fprintf(stderr, "[tcl] grid %s\n", path);
    }
    if (tcl_eval_word_path("grid", path) != TCL_OK) {
        fprintf(stderr, "pyib: grid %s: %s\n", path, Tcl_GetStringResult(pyib_interp));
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
    if (id < 0 || id >= pyib_widget_count || pyib_widget_paths[id] == NULL) {
        fprintf(stderr, "pyib: widget id %d is out of range for destroy\n", id);
        exit(1);
    }
    const char *path = pyib_widget_paths[id];
    // Without a display there is no Tk-side window to destroy, and `destroy`
    // is not even a command -- but the row and its path are still this table's
    // to hand back, which is what the rest of this function does.
    if (pyib_tk_ready && tcl_eval_word_path("destroy", path) != TCL_OK) {
        fprintf(stderr, "pyib: destroy %s: %s\n", path, Tcl_GetStringResult(pyib_interp));
        exit(1);
    }
    free(pyib_widget_paths[id]);
    pyib_widget_paths[id] = NULL;
    /* Slot zero remains reserved for the root even after its destruction. */
    if (id != 0) {
        pyib_widget_cbs[id] = pyib_widget_free_head;
        pyib_widget_free_head = id;
    }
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
    if (pyib_widget_count != 0) {
        fprintf(stderr, "pyib: multiple Tcl/Tk interpreters are not supported\n"); exit(1);
    }
    ensure_tk();
    pyib_tk_root_made = true;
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
double pyib_text_new(double parent, double options) { return widget_new_opts(parent, "text", options); }
double pyib_canvas_new(double parent, double options) { return widget_new_opts(parent, "canvas", options); }
double pyib_menu_new(double parent, double options) { return widget_new_opts(parent, "menu", options); }
double pyib_menubutton_new(double parent, double options) { return widget_new_opts(parent, "menubutton", options); }
double pyib_message_new(double parent, double options) { return widget_new_opts(parent, "message", options); }
double pyib_labelframe_new(double parent, double options) { return widget_new_opts(parent, "labelframe", options); }
double pyib_panedwindow_new(double parent, double options) { return widget_new_opts(parent, "panedwindow", options); }
double pyib_spinbox_new(double parent, double options) { return widget_new_opts(parent, "spinbox", options); }
double pyib_optionmenu_new(double parent, double variable, double init_value, int32_t init_tag, double rest) {
    ensure_interp();
    const char *parent_path = widget_path_of(parent);
    const char *var_name = var_name_of(variable);
    char new_path[64];
    if (strcmp(parent_path, ".") == 0) snprintf(new_path, sizeof(new_path), ".w%d", pyib_widget_seq++);
    else snprintf(new_path, sizeof(new_path), "%s.w%d", parent_path, pyib_widget_seq++);
    Tcl_Obj *cmd = Tcl_NewListObj(0, NULL);
    Tcl_ListObjAppendElement(pyib_interp, cmd, Tcl_NewStringObj("optionMenu", -1));
    Tcl_ListObjAppendElement(pyib_interp, cmd, Tcl_NewStringObj(new_path, -1));
    Tcl_ListObjAppendElement(pyib_interp, cmd, Tcl_NewStringObj(var_name, -1));
    if (init_tag == PYIB_TAG_STRING) {
        const char *s = pyib_str_buffer(init_value);
        int32_t len = pyib_str_length(init_value);
        Tcl_ListObjAppendElement(pyib_interp, cmd, Tcl_NewStringObj(s, len));
    } else if (init_value != 0.0 || init_tag != 0) {
        char buf[64]; pyib_format_number(buf, init_value);
        Tcl_ListObjAppendElement(pyib_interp, cmd, Tcl_NewStringObj(buf, -1));
    } else {
        Tcl_ListObjAppendElement(pyib_interp, cmd, Tcl_NewStringObj("", 0));
    }
    if (pyib_next_list_id > 0) {
        int32_t rid = pyib_list_index(rest);
        int32_t len = pyib_list_lengths[rid];
        double *vals = pyib_list_value_ptrs[rid];
        int32_t *tags = pyib_list_tag_ptrs[rid];
        for (int32_t i = 0; i < len; i++) {
            double v = vals[i]; int32_t vt = tags[i];
            if (vt == PYIB_TAG_STRING) {
                const char *s = pyib_str_buffer(v); int32_t slen = pyib_str_length(v);
                Tcl_ListObjAppendElement(pyib_interp, cmd, Tcl_NewStringObj(s, slen));
            } else { char buf[32]; pyib_format_number(buf, v); Tcl_ListObjAppendElement(pyib_interp, cmd, Tcl_NewStringObj(buf, -1)); }
        }
    }
    if (getenv("PYIB_TCL_ECHO") != NULL) { fprintf(stderr, "[tcl] %s\n", Tcl_GetStringFromObj(cmd, NULL)); }
    if (!pyib_tk_ready) { Tcl_DecrRefCount(cmd); return widget_new_path(new_path); }
    tcl_eval_cmd_or_die(cmd);
    return widget_new_path(new_path);
}

/* helpers for widget methods */
static void widget_simple(const char *path, const char *meth) {
    ensure_interp();
    Tcl_Obj *cmd = Tcl_NewListObj(0, NULL);
    Tcl_ListObjAppendElement(pyib_interp, cmd, Tcl_NewStringObj(path, -1));
    Tcl_ListObjAppendElement(pyib_interp, cmd, Tcl_NewStringObj(meth, -1));
    if (getenv("PYIB_TCL_ECHO") != NULL) fprintf(stderr, "[tcl] %s %s\n", path, meth);
    if (!pyib_tk_ready) { Tcl_DecrRefCount(cmd); return; }
    if (tcl_eval_cmd(cmd) != TCL_OK) { fprintf(stderr, "pyib: %s %s: %s\n", path, meth, Tcl_GetStringResult(pyib_interp)); exit(1); }
}
static double widget_string_result(const char *path, const char *meth) {
    widget_simple(path, meth);
    const char *res = Tcl_GetStringResult(pyib_interp);
    return pyib_str_new(res, (int32_t)strlen(res));
}
static void widget_pack_opt(const char *path, const char *geom, double options) {
    ensure_interp();
    Tcl_Obj *cmd = Tcl_NewListObj(0, NULL);
    Tcl_ListObjAppendElement(pyib_interp, cmd, Tcl_NewStringObj(geom, -1));
    Tcl_ListObjAppendElement(pyib_interp, cmd, Tcl_NewStringObj(path, -1));
    if (pyib_next_dict_id > 0) {
        int32_t dict = pyib_dict_index(options);
        int32_t len = pyib_dict_lengths[dict];
        const double *kvals = pyib_dict_key_values[dict];
        const double *vals = pyib_dict_values[dict];
        const int32_t *vtags = pyib_dict_value_tags[dict];
        for (int32_t i = 0; i < len; i++) {
            const char *key = pyib_str_buffer(kvals[i]); int32_t klen = pyib_str_length(kvals[i]);
            char keybuf[64]; if (klen >= 64) continue; memcpy(keybuf, key, klen); keybuf[klen]='\0';
            const char *mapped = tcl_alias(keybuf);
            char opt[72]; snprintf(opt, sizeof(opt), "-%s", mapped);
            Tcl_ListObjAppendElement(pyib_interp, cmd, Tcl_NewStringObj(opt, -1));
            double v = vals[i]; int32_t vt = vtags[i];
            if (vt == PYIB_TAG_STRING) { const char *s=pyib_str_buffer(v); int32_t slen=pyib_str_length(v); Tcl_ListObjAppendElement(pyib_interp, cmd, Tcl_NewStringObj(s, slen)); }
            else if (vt == PYIB_TAG_INT) { char buf[32]; snprintf(buf,sizeof(buf),"%d",(int)v); Tcl_ListObjAppendElement(pyib_interp, cmd, Tcl_NewStringObj(buf,-1)); }
            else if (vt == PYIB_TAG_BOOL) { Tcl_ListObjAppendElement(pyib_interp, cmd, Tcl_NewStringObj(((int)v)?"1":"0",-1)); }
            else { char buf[32]; pyib_format_number(buf,v); Tcl_ListObjAppendElement(pyib_interp, cmd, Tcl_NewStringObj(buf,-1)); }
        }
    }
    if (getenv("PYIB_TCL_ECHO") != NULL) fprintf(stderr, "[tcl] %s\n", Tcl_GetStringFromObj(cmd,NULL));
    if (!pyib_tk_ready) { Tcl_DecrRefCount(cmd); return; }
    tcl_eval_cmd_or_die(cmd);
}

void pyib_widget_pack_opts(double widget, double options) { widget_pack_opt(widget_path_of(widget), "pack", options); }
void pyib_widget_grid_opts(double widget, double options) { widget_pack_opt(widget_path_of(widget), "grid", options); }
void pyib_widget_place(double widget, double options) { widget_pack_opt(widget_path_of(widget), "place", options); }
void pyib_widget_pack_forget(double widget) { widget_simple(widget_path_of(widget), "pack forget"); Tcl_Eval(pyib_interp, ""); }
void pyib_widget_grid_forget(double widget) { ensure_interp(); if (!pyib_tk_ready) return; const char *path = widget_path_of(widget); if(getenv("PYIB_TCL_ECHO")!=NULL) fprintf(stderr,"[tcl] grid forget %s\n",path); if(tcl_eval_word_path("grid forget", path)!=TCL_OK){fprintf(stderr,"pyib: grid forget %s: %s\n",path,Tcl_GetStringResult(pyib_interp)); exit(1);} }
void pyib_widget_place_forget(double widget) { ensure_interp(); if (!pyib_tk_ready) return; const char *path = widget_path_of(widget); if(getenv("PYIB_TCL_ECHO")!=NULL) fprintf(stderr,"[tcl] place forget %s\n",path); if(tcl_eval_word_path("place forget", path)!=TCL_OK){fprintf(stderr,"pyib: place forget %s: %s\n",path,Tcl_GetStringResult(pyib_interp)); exit(1);} }

double pyib_widget_cget(double widget, double key) {
    ensure_interp();
    if (!pyib_tk_ready) return pyib_str_new("",0);
    const char *path=widget_path_of(widget);
    const char *k=pyib_str_buffer(key);
    int32_t klen=pyib_str_length(key);
    char kbuf[64]; if(klen>=64) klen=63; memcpy(kbuf,k,klen); kbuf[klen]='\0';
    const char *mapped=tcl_alias(kbuf);
    Tcl_Obj *cmd=Tcl_NewListObj(0,NULL);
    Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(path,-1));
    Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("cget",-1));
    char opt[72]; snprintf(opt,sizeof(opt),"-%s",mapped);
    Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(opt,-1));
    if (tcl_eval_cmd(cmd) != TCL_OK){fprintf(stderr,"pyib: %s cget %s: %s\n",path,opt,Tcl_GetStringResult(pyib_interp)); exit(1);}
    const char *res=Tcl_GetStringResult(pyib_interp);
    return pyib_str_new(res,(int32_t)strlen(res));
}
void pyib_widget_configure(double widget, double options) {
    ensure_interp();
    if (!pyib_tk_ready) return;
    const char *path=widget_path_of(widget);
    Tcl_Obj *cmd=Tcl_NewListObj(0,NULL);
    Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(path,-1));
    Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("configure",-1));
    if(pyib_next_dict_id>0){
        int32_t dict=pyib_dict_index(options);
        int32_t len=pyib_dict_lengths[dict];
        const double *kvals=pyib_dict_key_values[dict];
        const double *vals=pyib_dict_values[dict];
        const int32_t *vtags=pyib_dict_value_tags[dict];
        for(int32_t i=0;i<len;i++){
            const char *key=pyib_str_buffer(kvals[i]); int32_t klen=pyib_str_length(kvals[i]);
            char keybuf[64]; if(klen>=64) continue; memcpy(keybuf,key,klen); keybuf[klen]='\0';
            const char *mapped=tcl_alias(keybuf);
            char opt[72]; snprintf(opt,sizeof(opt),"-%s",mapped);
            Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(opt,-1));
            double v=vals[i]; int32_t vt=vtags[i];
            if(vt==PYIB_TAG_STRING){const char *s=pyib_str_buffer(v); int32_t slen=pyib_str_length(v); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(s,slen));}
            else if(vt==PYIB_TAG_INT){char buf[32]; snprintf(buf,sizeof(buf),"%d",(int)v); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(buf,-1));}
            else {char buf[32]; pyib_format_number(buf,v); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(buf,-1));}
        }
    }
    if(getenv("PYIB_TCL_ECHO")!=NULL) fprintf(stderr,"[tcl] %s\n", Tcl_GetStringFromObj(cmd,NULL));
    tcl_eval_cmd_or_die(cmd);
}
static double widget_dimension(double widget, const char *dimension) {
    ensure_interp();
    if (!pyib_tk_ready) return 0;
    const char *path = widget_path_of(widget);
    Tcl_Obj *cmd = Tcl_NewListObj(0, NULL);
    Tcl_ListObjAppendElement(pyib_interp, cmd, Tcl_NewStringObj("winfo", -1));
    Tcl_ListObjAppendElement(pyib_interp, cmd, Tcl_NewStringObj(dimension, -1));
    Tcl_ListObjAppendElement(pyib_interp, cmd, Tcl_NewStringObj(path, -1));
    tcl_eval_cmd_or_die(cmd);
    int result;
    if (Tcl_GetIntFromObj(pyib_interp, Tcl_GetObjResult(pyib_interp), &result) != TCL_OK) {
        fprintf(stderr, "pyib: winfo %s: %s\n", dimension, Tcl_GetStringResult(pyib_interp));
        exit(1);
    }
    return result;
}
double pyib_widget_winfo_width(double widget) { return widget_dimension(widget, "width"); }
double pyib_widget_winfo_height(double widget) { return widget_dimension(widget, "height"); }

static void tcl_append_tagged(Tcl_Obj *cmd, double v, int32_t tag){ if(tag==PYIB_TAG_STRING){ const char *s=pyib_str_buffer(v); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(s,pyib_str_length(v))); } else if(tag==PYIB_TAG_INT){ char buf[32]; snprintf(buf,sizeof(buf),"%d",(int)v); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(buf,-1)); } else { char buf[32]; pyib_format_number(buf,v); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(buf,-1)); } }
void pyib_entry_insert(double entry, double index, int32_t index_tag, double text){ ensure_interp(); if (!pyib_tk_ready) return; const char *path=widget_path_of(entry); Tcl_Obj *cmd=Tcl_NewListObj(0,NULL); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(path,-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("insert",-1)); tcl_append_tagged(cmd,index,index_tag); const char *s=pyib_str_buffer(text); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(s,pyib_str_length(text))); if (tcl_eval_cmd(cmd) != TCL_OK){fprintf(stderr,"pyib: %s insert: %s\n",path,Tcl_GetStringResult(pyib_interp)); exit(1);} }
void pyib_entry_delete(double entry, double start, int32_t start_tag, double end, int32_t end_tag, int32_t has_end){ ensure_interp(); if (!pyib_tk_ready) return; const char *path=widget_path_of(entry); Tcl_Obj *cmd=Tcl_NewListObj(0,NULL); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(path,-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("delete",-1)); tcl_append_tagged(cmd,start,start_tag); if(has_end){ tcl_append_tagged(cmd,end,end_tag); } if (tcl_eval_cmd(cmd) != TCL_OK){fprintf(stderr,"pyib: %s delete: %s\n",path,Tcl_GetStringResult(pyib_interp)); exit(1);} }
void pyib_entry_icursor(double entry, double index, int32_t tag){ ensure_interp(); if (!pyib_tk_ready) return; const char *path=widget_path_of(entry); Tcl_Obj *cmd=Tcl_NewListObj(0,NULL); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(path,-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("icursor",-1)); tcl_append_tagged(cmd,index,tag); if (tcl_eval_cmd(cmd) != TCL_OK){fprintf(stderr,"pyib: %s icursor: %s\n",path,Tcl_GetStringResult(pyib_interp)); exit(1);} }

void pyib_text_insert(double w, double index, int32_t index_tag, double text){ ensure_interp(); if (!pyib_tk_ready) return; const char *p=widget_path_of(w); Tcl_Obj *cmd=Tcl_NewListObj(0,NULL); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(p,-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("insert",-1)); tcl_append_tagged(cmd,index,index_tag); const char *s=pyib_str_buffer(text); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(s,pyib_str_length(text))); if (tcl_eval_cmd(cmd) != TCL_OK){fprintf(stderr,"pyib: %s text insert: %s\n",p,Tcl_GetStringResult(pyib_interp)); exit(1);} }
void pyib_text_delete(double w, double start, int32_t start_tag, double end, int32_t end_tag, int32_t has_end){ ensure_interp(); if (!pyib_tk_ready) return; const char *p=widget_path_of(w); Tcl_Obj *cmd=Tcl_NewListObj(0,NULL); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(p,-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("delete",-1)); tcl_append_tagged(cmd,start,start_tag); if(has_end){ tcl_append_tagged(cmd,end,end_tag); } if (tcl_eval_cmd(cmd) != TCL_OK){fprintf(stderr,"pyib: %s text delete: %s\n",p,Tcl_GetStringResult(pyib_interp)); exit(1);} }
double pyib_text_get(double w, double start, double end){ ensure_interp(); if (!pyib_tk_ready) return pyib_str_new("",0); const char *p=widget_path_of(w); Tcl_Obj *cmd=Tcl_NewListObj(0,NULL); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(p,-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("get",-1)); const char *s=pyib_str_buffer(start); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(s,pyib_str_length(start))); const char *e=pyib_str_buffer(end); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(e,pyib_str_length(end))); if (tcl_eval_cmd(cmd) != TCL_OK){fprintf(stderr,"pyib: %s text get: %s\n",p,Tcl_GetStringResult(pyib_interp)); exit(1);} const char *res=Tcl_GetStringResult(pyib_interp); return pyib_str_new(res,(int32_t)strlen(res)); }
void pyib_text_see(double w, double index, int32_t tag){ ensure_interp(); if (!pyib_tk_ready) return; const char *p=widget_path_of(w); Tcl_Obj *cmd=Tcl_NewListObj(0,NULL); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(p,-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("see",-1)); tcl_append_tagged(cmd,index,tag); if (tcl_eval_cmd(cmd) != TCL_OK){fprintf(stderr,"pyib: %s see: %s\n",p,Tcl_GetStringResult(pyib_interp)); exit(1);} }

void pyib_listbox_insert(double w, double index, int32_t index_tag, double text){ ensure_interp(); if (!pyib_tk_ready) return; const char *p=widget_path_of(w); Tcl_Obj *cmd=Tcl_NewListObj(0,NULL); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(p,-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("insert",-1)); tcl_append_tagged(cmd,index,index_tag); const char *s=pyib_str_buffer(text); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(s,pyib_str_length(text))); if (tcl_eval_cmd(cmd) != TCL_OK){fprintf(stderr,"pyib: %s lb insert: %s\n",p,Tcl_GetStringResult(pyib_interp)); exit(1);} }
void pyib_listbox_delete(double w, double start, int32_t start_tag, double end, int32_t end_tag, int32_t has_end){ ensure_interp(); if (!pyib_tk_ready) return; const char *p=widget_path_of(w); Tcl_Obj *cmd=Tcl_NewListObj(0,NULL); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(p,-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("delete",-1)); tcl_append_tagged(cmd,start,start_tag); if(has_end){ tcl_append_tagged(cmd,end,end_tag); } if (tcl_eval_cmd(cmd) != TCL_OK){fprintf(stderr,"pyib: %s lb delete: %s\n",p,Tcl_GetStringResult(pyib_interp)); exit(1);} }
double pyib_listbox_get(double w, double index, int32_t tag){ ensure_interp(); if (!pyib_tk_ready) return pyib_str_new("",0); const char *p=widget_path_of(w); Tcl_Obj *cmd=Tcl_NewListObj(0,NULL); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(p,-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("get",-1)); tcl_append_tagged(cmd,index,tag); if (tcl_eval_cmd(cmd) != TCL_OK){fprintf(stderr,"pyib: %s lb get: %s\n",p,Tcl_GetStringResult(pyib_interp)); exit(1);} const char *res=Tcl_GetStringResult(pyib_interp); return pyib_str_new(res,(int32_t)strlen(res)); }
double pyib_listbox_curselection(double w){ ensure_interp(); if (!pyib_tk_ready) return pyib_list_new(); const char *p=widget_path_of(w); Tcl_Obj *cmd=Tcl_NewListObj(0,NULL); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(p,-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("curselection",-1)); if (tcl_eval_cmd(cmd) != TCL_OK){fprintf(stderr,"pyib: %s curselection: %s\n",p,Tcl_GetStringResult(pyib_interp)); exit(1);} // convert Tcl list to pyib list
    // Tcl result is space-separated indexes: split via Tcl_ListObjGetElements on result obj?
    Tcl_Obj *resObj = Tcl_GetObjResult(pyib_interp);
    int len; Tcl_Obj **elems;
    if (Tcl_ListObjGetElements(pyib_interp, resObj, &len, &elems)!=TCL_OK) { return pyib_list_new(); }
    double lst = pyib_list_new();
    for(int i=0;i<len;i++){ const char *s=Tcl_GetString(elems[i]); double sid=pyib_str_new(s,(int32_t)strlen(s)); pyib_list_append(lst,sid,PYIB_TAG_STRING); }
    return lst;
}
double pyib_listbox_size(double w){ ensure_interp(); if (!pyib_tk_ready) return 0; const char *p=widget_path_of(w); Tcl_Obj *cmd=Tcl_NewListObj(0,NULL); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(p,-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("size",-1)); if (tcl_eval_cmd(cmd) != TCL_OK){fprintf(stderr,"pyib: %s size: %s\n",p,Tcl_GetStringResult(pyib_interp)); exit(1);} return (double)atoi(Tcl_GetStringResult(pyib_interp)); }

double pyib_canvas_create_line(double w, double x1, double y1, double x2, double y2){ ensure_interp(); if (!pyib_tk_ready) return 1; const char *p=widget_path_of(w); Tcl_Obj *cmd=Tcl_NewListObj(0,NULL); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(p,-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("create",-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("line",-1)); char b1[32],b2[32],b3[32],b4[32]; pyib_format_number(b1,x1); pyib_format_number(b2,y1); pyib_format_number(b3,x2); pyib_format_number(b4,y2); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(b1,-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(b2,-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(b3,-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(b4,-1)); if (tcl_eval_cmd(cmd) != TCL_OK){fprintf(stderr,"pyib: %s create line: %s\n",p,Tcl_GetStringResult(pyib_interp)); exit(1);} return (double)atoi(Tcl_GetStringResult(pyib_interp)); }
double pyib_canvas_create_rectangle(double w, double x1, double y1, double x2, double y2){ ensure_interp(); if (!pyib_tk_ready) return 1; const char *p=widget_path_of(w); Tcl_Obj *cmd=Tcl_NewListObj(0,NULL); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(p,-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("create",-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("rectangle",-1)); char b1[32],b2[32],b3[32],b4[32]; pyib_format_number(b1,x1); pyib_format_number(b2,y1); pyib_format_number(b3,x2); pyib_format_number(b4,y2); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(b1,-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(b2,-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(b3,-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(b4,-1)); if (tcl_eval_cmd(cmd) != TCL_OK){fprintf(stderr,"pyib: %s create rectangle: %s\n",p,Tcl_GetStringResult(pyib_interp)); exit(1);} return (double)atoi(Tcl_GetStringResult(pyib_interp)); }
double pyib_canvas_create_oval(double w, double x1, double y1, double x2, double y2){ ensure_interp(); if (!pyib_tk_ready) return 1; const char *p=widget_path_of(w); Tcl_Obj *cmd=Tcl_NewListObj(0,NULL); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(p,-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("create",-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("oval",-1)); char b1[32],b2[32],b3[32],b4[32]; pyib_format_number(b1,x1); pyib_format_number(b2,y1); pyib_format_number(b3,x2); pyib_format_number(b4,y2); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(b1,-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(b2,-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(b3,-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(b4,-1)); if (tcl_eval_cmd(cmd) != TCL_OK){fprintf(stderr,"pyib: %s create oval: %s\n",p,Tcl_GetStringResult(pyib_interp)); exit(1);} return (double)atoi(Tcl_GetStringResult(pyib_interp)); }
double pyib_canvas_create_text(double w, double x, double y, double text){ ensure_interp(); if (!pyib_tk_ready) return 1; const char *p=widget_path_of(w); Tcl_Obj *cmd=Tcl_NewListObj(0,NULL); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(p,-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("create",-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("text",-1)); char bx[32],by[32]; pyib_format_number(bx,x); pyib_format_number(by,y); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(bx,-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(by,-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("-text",-1)); const char *s=pyib_str_buffer(text); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(s,pyib_str_length(text))); if (tcl_eval_cmd(cmd) != TCL_OK){fprintf(stderr,"pyib: %s create text: %s\n",p,Tcl_GetStringResult(pyib_interp)); exit(1);} return (double)atoi(Tcl_GetStringResult(pyib_interp)); }
double pyib_canvas_coords(double w, double item){ ensure_interp(); if (!pyib_tk_ready) return pyib_str_new("",0); const char *p=widget_path_of(w); Tcl_Obj *cmd=Tcl_NewListObj(0,NULL); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(p,-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("coords",-1)); char bi[32]; snprintf(bi,sizeof(bi),"%d",(int)item); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(bi,-1)); if (tcl_eval_cmd(cmd) != TCL_OK){fprintf(stderr,"pyib: %s coords: %s\n",p,Tcl_GetStringResult(pyib_interp)); exit(1);} const char *res=Tcl_GetStringResult(pyib_interp); return pyib_str_new(res,(int32_t)strlen(res)); }
void pyib_canvas_move(double w, double item, double dx, double dy){ ensure_interp(); if (!pyib_tk_ready) return; const char *p=widget_path_of(w); Tcl_Obj *cmd=Tcl_NewListObj(0,NULL); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(p,-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("move",-1)); char bi[32],bdx[32],bdy[32]; snprintf(bi,sizeof(bi),"%d",(int)item); pyib_format_number(bdx,dx); pyib_format_number(bdy,dy); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(bi,-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(bdx,-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(bdy,-1)); if (tcl_eval_cmd(cmd) != TCL_OK){fprintf(stderr,"pyib: %s move: %s\n",p,Tcl_GetStringResult(pyib_interp)); exit(1);} }
void pyib_canvas_delete(double w, double tag){ ensure_interp(); if (!pyib_tk_ready) return; const char *p=widget_path_of(w); Tcl_Obj *cmd=Tcl_NewListObj(0,NULL); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(p,-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("delete",-1)); const char *s=pyib_str_buffer(tag); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(s,pyib_str_length(tag))); if (tcl_eval_cmd(cmd) != TCL_OK){fprintf(stderr,"pyib: %s delete: %s\n",p,Tcl_GetStringResult(pyib_interp)); exit(1);} }

void pyib_menu_add_command(double w, double options){ ensure_interp(); if (!pyib_tk_ready) return; const char *p=widget_path_of(w); Tcl_Obj *cmd=Tcl_NewListObj(0,NULL); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(p,-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("add",-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("command",-1)); if(pyib_next_dict_id>0){ int32_t dict=pyib_dict_index(options); int32_t len=pyib_dict_lengths[dict]; const double *kvals=pyib_dict_key_values[dict]; const double *vals=pyib_dict_values[dict]; const int32_t *vtags=pyib_dict_value_tags[dict]; for(int32_t i=0;i<len;i++){ const char *key=pyib_str_buffer(kvals[i]); int32_t klen=pyib_str_length(kvals[i]); char keybuf[64]; if(klen>=64) continue; memcpy(keybuf,key,klen); keybuf[klen]='\0'; const char *mapped=tcl_alias(keybuf); char opt[72]; snprintf(opt,sizeof(opt),"-%s",mapped); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(opt,-1)); double v=vals[i]; int32_t vt=vtags[i]; if(strcmp(mapped,"command")==0 && (vt==PYIB_TAG_FUNCTION||vt==PYIB_TAG_CLOSURE)){ int func_idx; bool is_closure=(vt==PYIB_TAG_CLOSURE); if(is_closure){ int32_t list=pyib_list_index(v); func_idx=(int)pyib_list_value_ptrs[list][0]; } else func_idx=(int)v; char cb_name[32]; snprintf(cb_name,sizeof(cb_name),"pyib_cb_%d", pyib_callback_seq++); Tcl_CreateObjCommand(pyib_interp,cb_name,pyib_callback_trampoline,(ClientData)(intptr_t)func_idx,NULL); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(cb_name,-1)); } else if(vt==PYIB_TAG_STRING){ const char *s=pyib_str_buffer(v); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(s,pyib_str_length(v))); } else { char buf[32]; pyib_format_number(buf,v); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(buf,-1)); } } } if (tcl_eval_cmd(cmd) != TCL_OK){fprintf(stderr,"pyib: %s add command: %s\n",p,Tcl_GetStringResult(pyib_interp)); exit(1);} }
void pyib_menu_add_cascade(double w, double options){ ensure_interp(); if (!pyib_tk_ready) return; const char *p=widget_path_of(w); Tcl_Obj *cmd=Tcl_NewListObj(0,NULL); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(p,-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("add",-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("cascade",-1)); if(pyib_next_dict_id>0){ int32_t dict=pyib_dict_index(options); int32_t len=pyib_dict_lengths[dict]; const double *kvals=pyib_dict_key_values[dict]; const double *vals=pyib_dict_values[dict]; const int32_t *vtags=pyib_dict_value_tags[dict]; for(int32_t i=0;i<len;i++){ const char *key=pyib_str_buffer(kvals[i]); int32_t klen=pyib_str_length(kvals[i]); char keybuf[64]; if(klen>=64) continue; memcpy(keybuf,key,klen); keybuf[klen]='\0'; const char *mapped=tcl_alias(keybuf); char opt[72]; snprintf(opt,sizeof(opt),"-%s",mapped); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(opt,-1)); double v=vals[i]; int32_t vt=vtags[i]; if(vt==PYIB_TAG_WIDGET){ const char *mpath=widget_path_of(v); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(mpath,-1)); } else if(vt==PYIB_TAG_STRING){ const char *s=pyib_str_buffer(v); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(s,pyib_str_length(v))); } else { char buf[32]; pyib_format_number(buf,v); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(buf,-1)); } } } if (tcl_eval_cmd(cmd) != TCL_OK){fprintf(stderr,"pyib: %s add cascade: %s\n",p,Tcl_GetStringResult(pyib_interp)); exit(1);} }
void pyib_menu_add_separator(double w){ ensure_interp(); const char *p=widget_path_of(w); Tcl_Obj *cmd=Tcl_NewListObj(0,NULL); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(p,-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("add",-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("separator",-1)); if (tcl_eval_cmd(cmd) != TCL_OK){fprintf(stderr,"pyib: %s add separator: %s\n",p,Tcl_GetStringResult(pyib_interp)); exit(1);} }

double pyib_scale_get(double w){ if (!pyib_tk_ready) return pyib_str_new("0",1); return widget_string_result(widget_path_of(w), "get"); }
void pyib_scale_set(double w, double value){ ensure_interp(); if (!pyib_tk_ready) return; const char *p=widget_path_of(w); Tcl_Obj *cmd=Tcl_NewListObj(0,NULL); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(p,-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("set",-1)); char buf[32]; pyib_format_number(buf,value); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(buf,-1)); if (tcl_eval_cmd(cmd) != TCL_OK){fprintf(stderr,"pyib: %s set: %s\n",p,Tcl_GetStringResult(pyib_interp)); exit(1);} }

void pyib_wm_title(double w, double title){ ensure_interp(); if (!pyib_tk_ready) return; const char *p=widget_path_of(w); Tcl_Obj *cmd=Tcl_NewListObj(0,NULL); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("wm",-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("title",-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(p,-1)); const char *s=pyib_str_buffer(title); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(s,pyib_str_length(title))); if (tcl_eval_cmd(cmd) != TCL_OK){fprintf(stderr,"pyib: wm title: %s\n",Tcl_GetStringResult(pyib_interp)); exit(1);} }
void pyib_wm_geometry(double w, double geom){ ensure_interp(); if (!pyib_tk_ready) return; const char *p=widget_path_of(w); Tcl_Obj *cmd=Tcl_NewListObj(0,NULL); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("wm",-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("geometry",-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(p,-1)); const char *s=pyib_str_buffer(geom); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(s,pyib_str_length(geom))); if (tcl_eval_cmd(cmd) != TCL_OK){fprintf(stderr,"pyib: wm geometry: %s\n",Tcl_GetStringResult(pyib_interp)); exit(1);} }
void pyib_wm_minsize(double w, double wi, double he){ ensure_interp(); if (!pyib_tk_ready) return; const char *p=widget_path_of(w); Tcl_Obj *cmd=Tcl_NewListObj(0,NULL); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("wm",-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("minsize",-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(p,-1)); char b1[32],b2[32]; snprintf(b1,sizeof(b1),"%d",(int)wi); snprintf(b2,sizeof(b2),"%d",(int)he); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(b1,-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(b2,-1)); if (tcl_eval_cmd(cmd) != TCL_OK){fprintf(stderr,"pyib: wm minsize: %s\n",Tcl_GetStringResult(pyib_interp)); exit(1);} }
void pyib_wm_maxsize(double w, double wi, double he){ ensure_interp(); if (!pyib_tk_ready) return; const char *p=widget_path_of(w); Tcl_Obj *cmd=Tcl_NewListObj(0,NULL); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("wm",-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("maxsize",-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(p,-1)); char b1[32],b2[32]; snprintf(b1,sizeof(b1),"%d",(int)wi); snprintf(b2,sizeof(b2),"%d",(int)he); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(b1,-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(b2,-1)); if (tcl_eval_cmd(cmd) != TCL_OK){fprintf(stderr,"pyib: wm maxsize: %s\n",Tcl_GetStringResult(pyib_interp)); exit(1);} }
void pyib_wm_resizable(double w, int32_t rw, int32_t rh){ ensure_interp(); if (!pyib_tk_ready) return; const char *p=widget_path_of(w); Tcl_Obj *cmd=Tcl_NewListObj(0,NULL); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("wm",-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("resizable",-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(p,-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(rw?"1":"0",-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(rh?"1":"0",-1)); if (tcl_eval_cmd(cmd) != TCL_OK){fprintf(stderr,"pyib: wm resizable: %s\n",Tcl_GetStringResult(pyib_interp)); exit(1);} }
void pyib_wm_withdraw(double w){ ensure_interp(); if (!pyib_tk_ready) return; const char *p=widget_path_of(w); Tcl_Obj *cmd=Tcl_NewListObj(0,NULL); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("wm",-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("withdraw",-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(p,-1)); if (tcl_eval_cmd(cmd) != TCL_OK){fprintf(stderr,"pyib: wm withdraw: %s\n",Tcl_GetStringResult(pyib_interp)); exit(1);} }
void pyib_wm_deiconify(double w){ ensure_interp(); if (!pyib_tk_ready) return; const char *p=widget_path_of(w); Tcl_Obj *cmd=Tcl_NewListObj(0,NULL); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("wm",-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("deiconify",-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(p,-1)); if (tcl_eval_cmd(cmd) != TCL_OK){fprintf(stderr,"pyib: wm deiconify: %s\n",Tcl_GetStringResult(pyib_interp)); exit(1);} }
void pyib_wm_overrideredirect(double w, int32_t flag){ ensure_interp(); if (!pyib_tk_ready) return; const char *p=widget_path_of(w); Tcl_Obj *cmd=Tcl_NewListObj(0,NULL); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("wm",-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("overrideredirect",-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(p,-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(flag?"1":"0",-1)); if (tcl_eval_cmd(cmd) != TCL_OK){fprintf(stderr,"pyib: wm overrideredirect: %s\n",Tcl_GetStringResult(pyib_interp)); exit(1);} }
static int cb_index_of(double v, int32_t vt){ if(vt==PYIB_TAG_FUNCTION) return (int)v; if(vt==PYIB_TAG_CLOSURE){ int32_t list=pyib_list_index(v); return (int)pyib_list_value_ptrs[list][0]; } fprintf(stderr,"pyib: callback is not a function\n"); exit(1); }
typedef struct { int func_idx; char *widget_path; } PyibBindData;
static void pyib_bind_free(ClientData data){ PyibBindData *bd=(PyibBindData*)data; free(bd->widget_path); free(bd); }
static int pyib_bind_trampoline(ClientData data, Tcl_Interp *interp, int objc, Tcl_Obj *const objv[]){
    (void)interp;
    PyibBindData *bd=(PyibBindData*)data;
    double event = pyib_dict_new();
    double wk = pyib_str_new("widget",6);
    double wv = pyib_str_new(bd->widget_path, strlen(bd->widget_path));
    pyib_dict_store(event, wk, PYIB_TAG_STRING, wv, PYIB_TAG_STRING);
    if(objc>=2){
        double xk=pyib_str_new("x",1);
        const char *xs=Tcl_GetString(objv[1]);
        double xv=pyib_str_new(xs, strlen(xs));
        pyib_dict_store(event, xk, PYIB_TAG_STRING, xv, PYIB_TAG_STRING);
    }
    if(objc>=3){
        double yk=pyib_str_new("y",1);
        const char *ys=Tcl_GetString(objv[2]);
        double yv=pyib_str_new(ys, strlen(ys));
        pyib_dict_store(event, yk, PYIB_TAG_STRING, yv, PYIB_TAG_STRING);
    }
    if(objc>=4){
        double wk2=pyib_str_new("W",1);
        const char *ws=Tcl_GetString(objv[3]);
        double wv2=pyib_str_new(ws, strlen(ws));
        pyib_dict_store(event, wk2, PYIB_TAG_STRING, wv2, PYIB_TAG_STRING);
    }
    typedef struct { double payload; int32_t tag; } Tagged;
    Tagged (*fn)(double, int32_t) = (Tagged (*)(double, int32_t))pyib_callback_table[bd->func_idx];
    fn(event, PYIB_TAG_DICT);
    return TCL_OK;
}
void pyib_wm_protocol(double w, double name, double cb_val, int32_t cb_tag){ ensure_interp(); if (!pyib_tk_ready) return; const char *p=widget_path_of(w); const char *n=pyib_str_buffer(name); int32_t nlen=pyib_str_length(name); char nbuf[64]; if(nlen>=64) nlen=63; memcpy(nbuf,n,nlen); nbuf[nlen]='\0'; int cb_index=cb_index_of(cb_val, cb_tag); char cb_name[32]; snprintf(cb_name,sizeof(cb_name),"pyib_cb_%d", pyib_callback_seq++); Tcl_CreateObjCommand(pyib_interp,cb_name,pyib_callback_trampoline,(ClientData)(intptr_t)cb_index,NULL); Tcl_Obj *cmd=Tcl_NewListObj(0,NULL); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("wm",-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("protocol",-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(p,-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(nbuf,-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(cb_name,-1)); if (tcl_eval_cmd(cmd) != TCL_OK){fprintf(stderr,"pyib: wm protocol: %s\n",Tcl_GetStringResult(pyib_interp)); exit(1);} }

double pyib_after(double w, int32_t ms, double cb_val, int32_t cb_tag){ (void)w; /* Tcl after is interpreter-wide. */ ensure_interp(); if (!pyib_tk_ready) return pyib_str_new("",0); int cb_index=cb_index_of(cb_val, cb_tag); char cb_name[32]; snprintf(cb_name,sizeof(cb_name),"pyib_cb_%d", pyib_callback_seq++); Tcl_CreateObjCommand(pyib_interp,cb_name,pyib_callback_trampoline,(ClientData)(intptr_t)cb_index,NULL); Tcl_Obj *cmd=Tcl_NewListObj(0,NULL); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("after",-1)); char msbuf[32]; snprintf(msbuf,sizeof(msbuf),"%d",ms); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(msbuf,-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(cb_name,-1)); if (tcl_eval_cmd(cmd) != TCL_OK){fprintf(stderr,"pyib: after: %s\n",Tcl_GetStringResult(pyib_interp)); exit(1);} const char *res=Tcl_GetStringResult(pyib_interp); return pyib_str_new(res,(int32_t)strlen(res)); }
void pyib_after_cancel(double w, double id){ ensure_interp(); (void)w; const char *s=pyib_str_buffer(id); Tcl_Obj *cmd=Tcl_NewListObj(0,NULL); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("after",-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("cancel",-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(s,pyib_str_length(id))); tcl_eval_cmd(cmd); }
void pyib_bind(double w, double seq, double cb_val, int32_t cb_tag){ ensure_interp(); if (!pyib_tk_ready) return; const char *p=widget_path_of(w); const char *s=pyib_str_buffer(seq); int cb_index=cb_index_of(cb_val, cb_tag); char cb_name[32]; snprintf(cb_name,sizeof(cb_name),"pyib_bind_cb_%d", pyib_callback_seq++); PyibBindData *bd=(PyibBindData*)malloc(sizeof(PyibBindData)); bd->func_idx=cb_index; bd->widget_path=strdup(p); Tcl_CreateObjCommand(pyib_interp,cb_name,pyib_bind_trampoline,(ClientData)bd,pyib_bind_free); char script[96]; snprintf(script,sizeof(script),"%s %%x %%y %%W", cb_name); Tcl_Obj *cmd=Tcl_NewListObj(0,NULL); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("bind",-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(p,-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(s,pyib_str_length(seq))); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(script,-1)); if(getenv("PYIB_TCL_ECHO")!=NULL) fprintf(stderr,"[tcl] bind %s %s {%s}\n", p, s, script); if (tcl_eval_cmd(cmd) != TCL_OK){fprintf(stderr,"pyib: bind: %s\n",Tcl_GetStringResult(pyib_interp)); exit(1);} }
void pyib_unbind(double w, double seq){ ensure_interp(); const char *p=widget_path_of(w); const char *s=pyib_str_buffer(seq); Tcl_Obj *cmd=Tcl_NewListObj(0,NULL); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("bind",-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(p,-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(s,pyib_str_length(seq))); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("",0)); tcl_eval_cmd(cmd); }
/* Trace callbacks retain the original callable, including captured cells.
 * Command deletion drops its owner reference; an active invocation keeps a
 * second reference so self-removal cannot release its capture environment. */
typedef struct { double value; int32_t tag, pin, references; } PyibTraceCallback;
static uint64_t pyib_trace_sequence;
static void (*pyib_trace_dispatch)(double, int32_t, double, double, double);

void pyib_register_trace_dispatch(void *dispatch) { pyib_trace_dispatch = dispatch; }

static void trace_release(PyibTraceCallback *callback) {
    if (--callback->references == 0) {
        pyib_gc_unpin(callback->pin);
        free(callback);
    }
}

static void trace_deleted(ClientData data) { trace_release(data); }

static int trace_invoke(ClientData data, Tcl_Interp *interp, int objc, Tcl_Obj *const objv[]) {
    if (objc != 4 || !pyib_trace_dispatch) {
        Tcl_SetObjResult(interp, Tcl_NewStringObj("unsupported pyib variable trace callback", -1));
        return TCL_ERROR;
    }
    PyibTraceCallback *callback = data;
    callback->references++;
    double arguments = pyib_list_new(), values[3];
    int32_t pin = pyib_gc_pin(arguments, PYIB_TAG_TUPLE);
    for (int i = 0; i < 3; i++) {
        int length;
        const char *text = Tcl_GetStringFromObj(objv[i + 1], &length);
        values[i] = pyib_str_new(text, length);
        pyib_list_append(arguments, values[i], PYIB_TAG_STRING);
    }
    pyib_trace_dispatch(callback->value, callback->tag, values[0], values[1], values[2]);
    pyib_gc_unpin(pin);
    trace_release(callback);
    if (pyib_exception_pending()) {
        fprintf(stderr, "pyib: Variable trace callback exception reporting is not supported\n");
        exit(1);
    }
    Tcl_ResetResult(interp);
    return TCL_OK;
}

static Tcl_Obj *trace_mode(double value, int32_t tag) {
    if (tag == PYIB_TAG_STRING) return Tcl_NewStringObj(pyib_str_buffer(value), pyib_str_length(value));
    if (tag == PYIB_TAG_LIST || tag == PYIB_TAG_TUPLE) {
        Tcl_Obj *mode = Tcl_NewListObj(0, NULL);
        int32_t row = pyib_list_index(value);
        for (int32_t i = 0; i < pyib_list_lengths[row]; i++) {
            if (pyib_list_tag_ptrs[row][i] != PYIB_TAG_STRING) {
                fprintf(stderr, "pyib: Variable trace modes must be strings\n"); exit(1);
            }
            double item = pyib_list_value_ptrs[row][i];
            Tcl_ListObjAppendElement(pyib_interp, mode, Tcl_NewStringObj(pyib_str_buffer(item), pyib_str_length(item)));
        }
        return mode;
    }
    fprintf(stderr, "pyib: Variable trace mode must be str, list or tuple\n"); exit(1);
}

static Tcl_Obj *trace_command(double var, const char *operation) {
    Tcl_Obj *cmd = Tcl_NewListObj(0, NULL);
    const char *words[] = {"trace", operation, "variable", var_name_of(var)};
    for (int i = 0; i < 4; i++) Tcl_ListObjAppendElement(pyib_interp, cmd, Tcl_NewStringObj(words[i], -1));
    return cmd;
}

double pyib_var_trace_add(double var, double mode, int32_t mode_tag, double value, int32_t tag) {
    ensure_interp();
    if (!pyib_trace_dispatch || (tag != PYIB_TAG_FUNCTION && tag != PYIB_TAG_CLOSURE && tag != PYIB_TAG_OBJECT)) {
        fprintf(stderr, "pyib: Variable.trace_add callback type is not supported\n"); exit(1);
    }
    PyibTraceCallback *callback = malloc(sizeof(*callback));
    if (!callback) { fprintf(stderr, "pyib: cannot allocate variable trace callback\n"); exit(1); }
    *callback = (PyibTraceCallback){value, tag, pyib_gc_pin(value, tag), 1};
    char name[64];
    snprintf(name, sizeof(name), "pyib_trace_%llu", (unsigned long long)pyib_trace_sequence++);
    Tcl_CreateObjCommand(pyib_interp, name, trace_invoke, callback, trace_deleted);
    Tcl_Obj *cmd = trace_command(var, "add");
    Tcl_ListObjAppendElement(pyib_interp, cmd, trace_mode(mode, mode_tag));
    Tcl_ListObjAppendElement(pyib_interp, cmd, Tcl_NewStringObj(name, -1));
    tcl_eval_cmd_or_die(cmd);
    return pyib_str_new(name, (int32_t)strlen(name));
}

double pyib_var_trace_info(double var) {
    ensure_interp();
    tcl_eval_cmd_or_die(trace_command(var, "info"));
    Tcl_Obj *result = Tcl_GetObjResult(pyib_interp);
    Tcl_IncrRefCount(result);
    int count;
    Tcl_Obj **entries;
    Tcl_ListObjGetElements(pyib_interp, result, &count, &entries);
    double out = pyib_list_new();
    for (int i = 0; i < count; i++) {
        int fields, mode_count;
        Tcl_Obj **parts, **modes;
        Tcl_ListObjGetElements(pyib_interp, entries[i], &fields, &parts);
        if (fields != 2) { fprintf(stderr, "pyib: malformed Tcl trace info\n"); exit(1); }
        Tcl_ListObjGetElements(pyib_interp, parts[0], &mode_count, &modes);
        double mode_tuple = pyib_list_new();
        for (int j = 0; j < mode_count; j++) {
            int length;
            const char *text = Tcl_GetStringFromObj(modes[j], &length);
            pyib_list_append(mode_tuple, pyib_str_new(text, length), PYIB_TAG_STRING);
        }
        double pair = pyib_list_new();
        pyib_list_append(pair, mode_tuple, PYIB_TAG_TUPLE);
        int length;
        const char *text = Tcl_GetStringFromObj(parts[1], &length);
        pyib_list_append(pair, pyib_str_new(text, length), PYIB_TAG_STRING);
        pyib_list_append(out, pair, PYIB_TAG_TUPLE);
    }
    Tcl_DecrRefCount(result);
    return out;
}

void pyib_var_trace_remove(double var, double mode, int32_t mode_tag, double command, int32_t command_tag) {
    ensure_interp();
    if (command_tag != PYIB_TAG_STRING) {
        fprintf(stderr, "pyib: Variable.trace_remove callback name must be str\n"); exit(1);
    }

    const char *name = pyib_str_buffer(command);
    if (memchr(name, 0, (size_t)pyib_str_length(command))) {
        fprintf(stderr, "pyib: Variable.trace_remove callback name contains NUL\n"); exit(1);
    }

    Tcl_Obj *cmd = trace_command(var, "remove");
    Tcl_ListObjAppendElement(pyib_interp, cmd, trace_mode(mode, mode_tag));
    Tcl_ListObjAppendElement(pyib_interp, cmd, Tcl_NewStringObj(name, pyib_str_length(command)));
    tcl_eval_cmd_or_die(cmd);
    tcl_eval_cmd_or_die(trace_command(var, "info"));
    int count;
    Tcl_Obj **entries;
    Tcl_ListObjGetElements(pyib_interp, Tcl_GetObjResult(pyib_interp), &count, &entries);
    for (int i = 0; i < count; i++) {
        int fields;
        Tcl_Obj **parts;
        Tcl_ListObjGetElements(pyib_interp, entries[i], &fields, &parts);
        if (fields == 2 && strcmp(Tcl_GetString(parts[1]), name) == 0) return;
    }
    if (Tcl_DeleteCommand(pyib_interp, name) != TCL_OK) {
        fprintf(stderr, "pyib: Variable.trace_remove cannot delete callback command\n"); exit(1);
    }
}


bool pyib_tk_getboolean(double value, int32_t tag){
    if (tag==PYIB_TAG_BOOL) return (int)value != 0;
    if (tag==PYIB_TAG_INT) return (int)value != 0;
    if (tag==PYIB_TAG_STRING) {
        const char *s=pyib_str_buffer(value); int32_t len=pyib_str_length(value);
        char buf[32]; if(len>=31) len=31; for(int i=0;i<len;i++) buf[i]= (s[i]>='A'&&s[i]<='Z')? s[i]+32 : s[i]; buf[len]='\0';
        if(strcmp(buf,"1")==0||strcmp(buf,"true")==0||strcmp(buf,"yes")==0||strcmp(buf,"on")==0) return true;
        if(strcmp(buf,"0")==0||strcmp(buf,"false")==0||strcmp(buf,"no")==0||strcmp(buf,"off")==0) return false;
        // Tcl would error, we return false
        return false;
    }
    return value != 0.0;
}
double pyib_tk_getint(double value, int32_t tag){
    if(tag==PYIB_TAG_INT) return value;
    if(tag==PYIB_TAG_FLOAT) return (double)(int)value;
    if(tag==PYIB_TAG_STRING){
        double out; if(pyib_str_parse_number(value,true,&out)) return out;
        return 0;
    }
    if(tag==PYIB_TAG_BOOL) return (int)value;
    double out; if(tag==PYIB_TAG_STRING && pyib_str_parse_number(value,true,&out)) return out;
    return value;
}
double pyib_tk_getdouble(double value, int32_t tag){
    if(tag==PYIB_TAG_FLOAT) return value;
    if(tag==PYIB_TAG_INT) return value;
    if(tag==PYIB_TAG_STRING){
        double out; if(pyib_str_parse_number(value,false,&out)) return out;
        return 0;
    }
    if(tag==PYIB_TAG_BOOL) return (double)(int)value;
    return value;
}
void pyib_tk_update(void){ ensure_interp(); if(!pyib_tk_ready) return; if(getenv("PYIB_TCL_ECHO")!=NULL) fprintf(stderr,"[tcl] update\n"); Tcl_Eval(pyib_interp,"update"); }
void pyib_tk_update_idletasks(void){ ensure_interp(); if(!pyib_tk_ready) return; if(getenv("PYIB_TCL_ECHO")!=NULL) fprintf(stderr,"[tcl] update idletasks\n"); Tcl_Eval(pyib_interp,"update idletasks"); }
void pyib_after_idle(double cb_val, int32_t cb_tag){ ensure_interp(); if(!pyib_tk_ready) return; int idx=cb_index_of(cb_val,cb_tag); char cb_name[32]; snprintf(cb_name,sizeof(cb_name),"pyib_cb_%d",pyib_callback_seq++); Tcl_CreateObjCommand(pyib_interp,cb_name,pyib_callback_trampoline,(ClientData)(intptr_t)idx,NULL); Tcl_Obj *cmd=Tcl_NewListObj(0,NULL); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("after",-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("idle",-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(cb_name,-1)); tcl_eval_cmd(cmd); }
void pyib_wm_transient(double w, double master){ ensure_interp(); if(!pyib_tk_ready) return; const char *p=widget_path_of(w); const char *m=widget_path_of(master); Tcl_Obj *cmd=Tcl_NewListObj(0,NULL); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("wm",-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("transient",-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(p,-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(m,-1)); tcl_eval_cmd(cmd); }
void pyib_wm_iconify(double w){ ensure_interp(); if(!pyib_tk_ready) return; const char *p=widget_path_of(w); Tcl_Obj *cmd=Tcl_NewListObj(0,NULL); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("wm",-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("iconify",-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(p,-1)); tcl_eval_cmd(cmd); }
double pyib_wm_state(double w){ ensure_interp(); if(!pyib_tk_ready) return pyib_str_new("normal",6); const char *p=widget_path_of(w); Tcl_Obj *cmd=Tcl_NewListObj(0,NULL); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("wm",-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("state",-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(p,-1)); if (tcl_eval_cmd(cmd) != TCL_OK) return pyib_str_new("normal",6); return pyib_str_new(Tcl_GetStringResult(pyib_interp),(int32_t)strlen(Tcl_GetStringResult(pyib_interp))); }
void pyib_wm_attributes(double w, double options){ ensure_interp(); if(!pyib_tk_ready) return; const char *p=widget_path_of(w); Tcl_Obj *cmd=Tcl_NewListObj(0,NULL); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("wm",-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("attributes",-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(p,-1)); if(pyib_next_dict_id>0){ int32_t dict=pyib_dict_index(options); int32_t len=pyib_dict_lengths[dict]; const double *kvals=pyib_dict_key_values[dict]; const double *vals=pyib_dict_values[dict]; const int32_t *vtags=pyib_dict_value_tags[dict]; for(int32_t i=0;i<len;i++){ const char *key=pyib_str_buffer(kvals[i]); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(key,pyib_str_length(kvals[i]))); double v=vals[i]; int32_t vt=vtags[i]; if(vt==PYIB_TAG_STRING){ Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(pyib_str_buffer(v),pyib_str_length(v))); } else if(vt==PYIB_TAG_INT){ char buf[32]; snprintf(buf,sizeof(buf),"%d",(int)v); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(buf,-1)); } else { char buf[32]; pyib_format_number(buf,v); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(buf,-1)); } } } tcl_eval_cmd(cmd); }

static double winfo_string(const char *op, double w){ ensure_interp(); if(!pyib_tk_ready) return pyib_str_new("",0); const char *p=widget_path_of(w); Tcl_Obj *cmd=Tcl_NewListObj(0,NULL); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("winfo",-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(op,-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(p,-1)); if (tcl_eval_cmd(cmd) != TCL_OK) return pyib_str_new("",0); return pyib_str_new(Tcl_GetStringResult(pyib_interp),(int32_t)strlen(Tcl_GetStringResult(pyib_interp))); }
static bool winfo_bool(const char *op, double w){ ensure_interp(); if(!pyib_tk_ready) return false; const char *p=widget_path_of(w); Tcl_Obj *cmd=Tcl_NewListObj(0,NULL); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("winfo",-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(op,-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(p,-1)); if (tcl_eval_cmd(cmd) != TCL_OK) return false; const char *r=Tcl_GetStringResult(pyib_interp); return r[0]=='1'; }
double pyib_winfo_toplevel(double w){ return winfo_string("toplevel",w); }
double pyib_winfo_children(double w){ ensure_interp(); if(!pyib_tk_ready) return pyib_list_new(); const char *p=widget_path_of(w); Tcl_Obj *cmd=Tcl_NewListObj(0,NULL); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("winfo",-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("children",-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(p,-1)); if (tcl_eval_cmd(cmd) != TCL_OK) return pyib_list_new(); Tcl_Obj *res=Tcl_GetObjResult(pyib_interp); int len; Tcl_Obj **elems; if(Tcl_ListObjGetElements(pyib_interp,res,&len,&elems)!=TCL_OK) return pyib_list_new(); double lst=pyib_list_new(); for(int i=0;i<len;i++){ const char *s=Tcl_GetString(elems[i]); double sid=pyib_str_new(s,(int32_t)strlen(s)); pyib_list_append(lst,sid,PYIB_TAG_STRING);} return lst; }
double pyib_winfo_class(double w){ return winfo_string("class",w); }
bool pyib_winfo_exists(double w){
    int id = (int)w;
    if (id >= 0 && id < pyib_widget_count && pyib_widget_paths[id] == NULL) return false;
    return winfo_bool("exists",w);
}
bool pyib_winfo_ismapped(double w){ return winfo_bool("ismapped",w); }
double pyib_winfo_x(double w){ return winfo_string("x",w); }
double pyib_winfo_y(double w){ return winfo_string("y",w); }
double pyib_winfo_rootx(double w){ return winfo_string("rootx",w); }
double pyib_winfo_rooty(double w){ return winfo_string("rooty",w); }
void pyib_widget_lift(double w){ ensure_interp(); if(!pyib_tk_ready) return; const char *p=widget_path_of(w); Tcl_Obj *cmd=Tcl_NewListObj(0,NULL); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("raise",-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(p,-1)); tcl_eval_cmd(cmd); }
void pyib_widget_lower(double w){ ensure_interp(); if(!pyib_tk_ready) return; const char *p=widget_path_of(w); Tcl_Obj *cmd=Tcl_NewListObj(0,NULL); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("lower",-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(p,-1)); tcl_eval_cmd(cmd); }
void pyib_clipboard_clear(void){ ensure_interp(); if(!pyib_tk_ready) return; Tcl_Eval(pyib_interp,"clipboard clear"); }
void pyib_clipboard_append(double text){ ensure_interp(); if(!pyib_tk_ready) return; const char *s=pyib_str_buffer(text); Tcl_Obj *cmd=Tcl_NewListObj(0,NULL); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("clipboard",-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("append",-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(s,pyib_str_length(text))); tcl_eval_cmd(cmd); }
double pyib_clipboard_get(void){ ensure_interp(); if(!pyib_tk_ready) return pyib_str_new("",0); if(Tcl_Eval(pyib_interp,"clipboard get")!=TCL_OK) return pyib_str_new("",0); return pyib_str_new(Tcl_GetStringResult(pyib_interp),(int32_t)strlen(Tcl_GetStringResult(pyib_interp))); }
void pyib_bell(void){ ensure_interp(); if(!pyib_tk_ready) return; Tcl_Eval(pyib_interp,"bell"); }
double pyib_widget_call(double widget, double method, double args){
    ensure_interp();
    if(!pyib_tk_ready) return pyib_str_new("",0);
    const char *path=widget_path_of(widget);
    const char *meth=pyib_str_buffer(method);
    Tcl_Obj *cmd=Tcl_NewListObj(0,NULL);
    Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(path,-1));
    Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(meth,pyib_str_length(method)));
    if(pyib_next_list_id>0){
        int32_t lid=pyib_list_index(args);
        int32_t len=pyib_list_lengths[lid];
        double *vals=pyib_list_value_ptrs[lid];
        int32_t *tags=pyib_list_tag_ptrs[lid];
        for(int32_t i=0;i<len;i++){
            double v=vals[i]; int32_t t=tags[i];
            if(t==PYIB_TAG_STRING) Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(pyib_str_buffer(v),pyib_str_length(v)));
            else if(t==PYIB_TAG_INT){ char buf[32]; snprintf(buf,sizeof(buf),"%d",(int)v); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(buf,-1)); }
            else if(t==PYIB_TAG_BOOL) Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(((int)v)?"1":"0",-1));
            else { char buf[32]; pyib_format_number(buf,v); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(buf,-1)); }
        }
    }
    if(getenv("PYIB_TCL_ECHO")!=NULL) fprintf(stderr,"[tcl] %s\n", Tcl_GetStringFromObj(cmd,NULL));
    if (tcl_eval_cmd(cmd) != TCL_OK){ fprintf(stderr,"pyib: %s %s: %s\n", path, meth, Tcl_GetStringResult(pyib_interp)); exit(1); }
    return pyib_str_new(Tcl_GetStringResult(pyib_interp),(int32_t)strlen(Tcl_GetStringResult(pyib_interp)));
}

double pyib_photoimage_new(double options){
    ensure_interp();
    int32_t id=image_grow();
    char name[32]; snprintf(name,sizeof(name),"pyib_img_%d",id);
    pyib_image_names[id]=strdup(name);
    Tcl_Obj *cmd=Tcl_NewListObj(0,NULL);
    Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("image",-1));
    Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("create",-1));
    Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("photo",-1));
    Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(name,-1));
    if(pyib_next_dict_id>0){
        int32_t dict=pyib_dict_index(options);
        int32_t len=pyib_dict_lengths[dict];
        const double *kvals=pyib_dict_key_values[dict];
        const double *vals=pyib_dict_values[dict];
        const int32_t *vtags=pyib_dict_value_tags[dict];
        for(int32_t i=0;i<len;i++){
            const char *key=pyib_str_buffer(kvals[i]); int32_t klen=pyib_str_length(kvals[i]);
            char kbuf[64]; if(klen>=64) continue; memcpy(kbuf,key,klen); kbuf[klen]='\0';
            char opt[72]; snprintf(opt,sizeof(opt),"-%s",kbuf);
            Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(opt,-1));
            double v=vals[i]; int32_t vt=vtags[i];
            if(vt==PYIB_TAG_STRING){ Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(pyib_str_buffer(v),pyib_str_length(v))); }
            else if(vt==PYIB_TAG_INT){ char buf[32]; snprintf(buf,sizeof(buf),"%d",(int)v); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(buf,-1)); }
            else { char buf[32]; pyib_format_number(buf,v); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(buf,-1)); }
        }
    }
    if(getenv("PYIB_TCL_ECHO")!=NULL) fprintf(stderr,"[tcl] %s\n", Tcl_GetStringFromObj(cmd,NULL));
    if(!pyib_tk_ready) { Tcl_DecrRefCount(cmd); return (double)id; }
    if (tcl_eval_cmd(cmd) != TCL_OK){ fprintf(stderr,"pyib: image photo: %s\n", Tcl_GetStringResult(pyib_interp)); exit(1); }
    return (double)id;
}
double pyib_bitmapimage_new(double options){
    ensure_interp();
    int32_t id=image_grow();
    char name[32]; snprintf(name,sizeof(name),"pyib_img_%d",id);
    pyib_image_names[id]=strdup(name);
    Tcl_Obj *cmd=Tcl_NewListObj(0,NULL);
    Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("image",-1));
    Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("create",-1));
    Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("bitmap",-1));
    Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(name,-1));
    if(pyib_next_dict_id>0){
        int32_t dict=pyib_dict_index(options);
        int32_t len=pyib_dict_lengths[dict];
        const double *kvals=pyib_dict_key_values[dict];
        const double *vals=pyib_dict_values[dict];
        const int32_t *vtags=pyib_dict_value_tags[dict];
        for(int32_t i=0;i<len;i++){
            const char *key=pyib_str_buffer(kvals[i]); int32_t klen=pyib_str_length(kvals[i]);
            char kbuf[64]; if(klen>=64) continue; memcpy(kbuf,key,klen); kbuf[klen]='\0';
            char opt[72]; snprintf(opt,sizeof(opt),"-%s",kbuf);
            Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(opt,-1));
            double v=vals[i]; int32_t vt=vtags[i];
            if(vt==PYIB_TAG_STRING){ Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(pyib_str_buffer(v),pyib_str_length(v))); }
            else { char buf[32]; pyib_format_number(buf,v); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(buf,-1)); }
        }
    }
    if(getenv("PYIB_TCL_ECHO")!=NULL) fprintf(stderr,"[tcl] %s\n", Tcl_GetStringFromObj(cmd,NULL));
    if(!pyib_tk_ready) { Tcl_DecrRefCount(cmd); return (double)id; }
    if (tcl_eval_cmd(cmd) != TCL_OK){ fprintf(stderr,"pyib: image bitmap: %s\n", Tcl_GetStringResult(pyib_interp)); exit(1); }
    return (double)id;
}
double pyib_image_width(double img){ ensure_interp(); if(!pyib_tk_ready) return 0; const char *n=image_name_of(img); Tcl_Obj *cmd=Tcl_NewListObj(0,NULL); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("image",-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("width",-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(n,-1)); if (tcl_eval_cmd(cmd) != TCL_OK) return 0; return (double)atoi(Tcl_GetStringResult(pyib_interp)); }
double pyib_image_height(double img){ ensure_interp(); if(!pyib_tk_ready) return 0; const char *n=image_name_of(img); Tcl_Obj *cmd=Tcl_NewListObj(0,NULL); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("image",-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("height",-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(n,-1)); if (tcl_eval_cmd(cmd) != TCL_OK) return 0; return (double)atoi(Tcl_GetStringResult(pyib_interp)); }
double pyib_image_type(double img){ ensure_interp(); if(!pyib_tk_ready) return pyib_str_new("photo",5); const char *n=image_name_of(img); Tcl_Obj *cmd=Tcl_NewListObj(0,NULL); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("image",-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("type",-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(n,-1)); if (tcl_eval_cmd(cmd) != TCL_OK) return pyib_str_new("photo",5); return pyib_str_new(Tcl_GetStringResult(pyib_interp),(int32_t)strlen(Tcl_GetStringResult(pyib_interp))); }

double pyib_ttk_new(double parent, double class_str, double options){
    ensure_interp();
    const char *parent_path=widget_path_of(parent);
    const char *klass=pyib_str_buffer(class_str);
    char new_path[64]; if(strcmp(parent_path,".")==0) snprintf(new_path,sizeof(new_path),".w%d",pyib_widget_seq++); else snprintf(new_path,sizeof(new_path),"%s.w%d",parent_path,pyib_widget_seq++);
    Tcl_Obj *cmd=Tcl_NewListObj(0,NULL);
    Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(klass,-1));
    Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(new_path,-1));
    if(pyib_next_dict_id>0){
        int32_t dict=pyib_dict_index(options);
        int32_t len=pyib_dict_lengths[dict];
        const double *kvals=pyib_dict_key_values[dict];
        const double *vals=pyib_dict_values[dict];
        const int32_t *vtags=pyib_dict_value_tags[dict];
        for(int32_t i=0;i<len;i++){
            const char *key=pyib_str_buffer(kvals[i]); int32_t klen=pyib_str_length(kvals[i]);
            char kbuf[64]; if(klen>=64) continue; memcpy(kbuf,key,klen); kbuf[klen]='\0';
            char opt[72]; snprintf(opt,sizeof(opt),"-%s",kbuf);
            Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(opt,-1));
            double v=vals[i]; int32_t vt=vtags[i];
            if(vt==PYIB_TAG_STRING){ Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(pyib_str_buffer(v),pyib_str_length(v))); }
            else if(vt==PYIB_TAG_INT){ char buf[32]; snprintf(buf,sizeof(buf),"%d",(int)v); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(buf,-1)); }
            else { char buf[32]; pyib_format_number(buf,v); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(buf,-1)); }
        }
    }
    if(getenv("PYIB_TCL_ECHO")!=NULL) fprintf(stderr,"[tcl] %s\n", Tcl_GetStringFromObj(cmd,NULL));
    if(!pyib_tk_ready) { Tcl_DecrRefCount(cmd); return widget_new_path(new_path); }
    tcl_eval_cmd_or_die(cmd);
    return widget_new_path(new_path);
}
double pyib_ttk_style_new(double dummy){ (void)dummy; ensure_interp(); static int32_t style_seq=0; char name[32]; snprintf(name,sizeof(name),"pyib_style_%d",style_seq++); if(!pyib_tk_ready) return (double)style_seq; // dummy id
    // ttk::style is not a widget, just return id
    return (double)style_seq-1; }
void pyib_ttk_style_configure(double style, double options){ (void)style; ensure_interp(); if(!pyib_tk_ready) return; Tcl_Obj *cmd=Tcl_NewListObj(0,NULL); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("ttk::style",-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("configure",-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(".",-1)); if(pyib_next_dict_id>0){ int32_t dict=pyib_dict_index(options); int32_t len=pyib_dict_lengths[dict]; const double *kvals=pyib_dict_key_values[dict]; const double *vals=pyib_dict_values[dict]; const int32_t *vtags=pyib_dict_value_tags[dict]; for(int32_t i=0;i<len;i++){ const char *k=pyib_str_buffer(kvals[i]); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(k,pyib_str_length(kvals[i]))); double v=vals[i]; int32_t vt=vtags[i]; if(vt==PYIB_TAG_STRING) Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(pyib_str_buffer(v),pyib_str_length(v))); else { char buf[32]; pyib_format_number(buf,v); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(buf,-1)); } } } tcl_eval_cmd(cmd); }
void pyib_ttk_style_map(double style, double options){ pyib_ttk_style_configure(style,options); }
double pyib_ttk_style_lookup(double style, double name, double opt){ (void)style; ensure_interp(); if(!pyib_tk_ready) return pyib_str_new("",0); const char *n=pyib_str_buffer(name); const char *o=pyib_str_buffer(opt); Tcl_Obj *cmd=Tcl_NewListObj(0,NULL); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("ttk::style",-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("lookup",-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(".",-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(n,pyib_str_length(name))); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(o,pyib_str_length(opt))); if (tcl_eval_cmd(cmd) != TCL_OK) return pyib_str_new("",0); return pyib_str_new(Tcl_GetStringResult(pyib_interp),(int32_t)strlen(Tcl_GetStringResult(pyib_interp))); }
double pyib_ttk_theme_use(double style, double name){ (void)style; ensure_interp(); if(!pyib_tk_ready) return pyib_str_new("default",7); if(name==0.0){ Tcl_Eval(pyib_interp,"ttk::style theme use"); return pyib_str_new(Tcl_GetStringResult(pyib_interp),(int32_t)strlen(Tcl_GetStringResult(pyib_interp))); } const char *n=pyib_str_buffer(name); Tcl_Obj *cmd=Tcl_NewListObj(0,NULL); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("ttk::style",-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("theme",-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("use",-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(n,pyib_str_length(name))); tcl_eval_cmd(cmd); return pyib_str_new(n,pyib_str_length(name)); }
double pyib_ttk_theme_names(double style){ (void)style; ensure_interp(); if(!pyib_tk_ready){ double lst=pyib_list_new(); double s=pyib_str_new("default",7); pyib_list_append(lst,s,PYIB_TAG_STRING); return lst; } Tcl_Eval(pyib_interp,"ttk::style theme names"); Tcl_Obj *res=Tcl_GetObjResult(pyib_interp); int len; Tcl_Obj **elems; if(Tcl_ListObjGetElements(pyib_interp,res,&len,&elems)!=TCL_OK) return pyib_list_new(); double lst=pyib_list_new(); for(int i=0;i<len;i++){ const char *s=Tcl_GetString(elems[i]); double sid=pyib_str_new(s,(int32_t)strlen(s)); pyib_list_append(lst,sid,PYIB_TAG_STRING); } return lst; }

double pyib_scrolledtext_new(double parent, double options){ return pyib_text_new(parent, options); }
double pyib_tk_font_new(double options){ (void)options; ensure_interp(); if(!pyib_tk_ready) return pyib_str_new("TkDefaultFont",13); Tcl_Obj *cmd=Tcl_NewListObj(0,NULL); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("font",-1)); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("create",-1)); if(pyib_next_dict_id>0){ int32_t dict=pyib_dict_index(options); int32_t len=pyib_dict_lengths[dict]; const double *kvals=pyib_dict_key_values[dict]; const double *vals=pyib_dict_values[dict]; const int32_t *vtags=pyib_dict_value_tags[dict]; for(int32_t i=0;i<len;i++){ const char *k=pyib_str_buffer(kvals[i]); char opt[72]; snprintf(opt,sizeof(opt),"-%s",k); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(opt,-1)); double v=vals[i]; int32_t vt=vtags[i]; if(vt==PYIB_TAG_STRING) Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(pyib_str_buffer(v),pyib_str_length(v))); else { char buf[32]; pyib_format_number(buf,v); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj(buf,-1)); } } } if (tcl_eval_cmd(cmd) != TCL_OK) return pyib_str_new("TkDefaultFont",13); return pyib_str_new(Tcl_GetStringResult(pyib_interp),(int32_t)strlen(Tcl_GetStringResult(pyib_interp))); }
double pyib_tk_font_families(void){ ensure_interp(); if(!pyib_tk_ready){ double lst=pyib_list_new(); double s=pyib_str_new("Helvetica",9); pyib_list_append(lst,s,PYIB_TAG_STRING); return lst; } Tcl_Eval(pyib_interp,"font families"); Tcl_Obj *res=Tcl_GetObjResult(pyib_interp); int len; Tcl_Obj **elems; Tcl_ListObjGetElements(pyib_interp,res,&len,&elems); double lst=pyib_list_new(); for(int i=0;i<len;i++){ const char *s=Tcl_GetString(elems[i]); double sid=pyib_str_new(s,(int32_t)strlen(s)); pyib_list_append(lst,sid,PYIB_TAG_STRING);} return lst; }
double pyib_tk_font_names(void){ ensure_interp(); if(!pyib_tk_ready){ double lst=pyib_list_new(); return lst; } Tcl_Eval(pyib_interp,"font names"); Tcl_Obj *res=Tcl_GetObjResult(pyib_interp); int len; Tcl_Obj **elems; if(Tcl_ListObjGetElements(pyib_interp,res,&len,&elems)!=TCL_OK) return pyib_list_new(); double lst=pyib_list_new(); for(int i=0;i<len;i++){ const char *s=Tcl_GetString(elems[i]); double sid=pyib_str_new(s,(int32_t)strlen(s)); pyib_list_append(lst,sid,PYIB_TAG_STRING);} return lst; }
double pyib_tk_dialog_file_open(double options){ (void)options; ensure_interp(); if(!pyib_tk_ready) return pyib_str_new("",0); Tcl_Obj *cmd=Tcl_NewListObj(0,NULL); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("tk_getOpenFile",-1)); if (tcl_eval_cmd(cmd) != TCL_OK) return pyib_str_new("",0); return pyib_str_new(Tcl_GetStringResult(pyib_interp),(int32_t)strlen(Tcl_GetStringResult(pyib_interp))); }
double pyib_tk_dialog_file_save(double options){ (void)options; ensure_interp(); if(!pyib_tk_ready) return pyib_str_new("",0); Tcl_Obj *cmd=Tcl_NewListObj(0,NULL); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("tk_getSaveFile",-1)); if (tcl_eval_cmd(cmd) != TCL_OK) return pyib_str_new("",0); return pyib_str_new(Tcl_GetStringResult(pyib_interp),(int32_t)strlen(Tcl_GetStringResult(pyib_interp))); }
double pyib_tk_dialog_dir(double options){ (void)options; ensure_interp(); if(!pyib_tk_ready) return pyib_str_new("",0); Tcl_Obj *cmd=Tcl_NewListObj(0,NULL); Tcl_ListObjAppendElement(pyib_interp,cmd,Tcl_NewStringObj("tk_chooseDirectory",-1)); if (tcl_eval_cmd(cmd) != TCL_OK) return pyib_str_new("",0); return pyib_str_new(Tcl_GetStringResult(pyib_interp),(int32_t)strlen(Tcl_GetStringResult(pyib_interp))); }
double pyib_tk_dialog_color(double options){ (void)options; ensure_interp(); if(!pyib_tk_ready) return pyib_str_new("#ff0000",7); Tcl_Eval(pyib_interp,"tk_chooseColor"); const char *r=Tcl_GetStringResult(pyib_interp); if(r[0]=='\0') return pyib_str_new("",0); return pyib_str_new(r,(int32_t)strlen(r)); }
double pyib_tk_dialog_messagebox(double options){ (void)options; ensure_interp(); if(!pyib_tk_ready) return pyib_str_new("ok",2); // simplify: return "ok" for showinfo, true for ask?
    // For ask variants, Tcl would return yes/no, we just return "yes"
    return pyib_str_new("ok",2); }

#else /* !HAVE_TCL -- stub that names the build reason. */

void pyib_tcl_init(void) {
    fprintf(stderr, "pyib: 'tkinter' is not provided by this pyib (built without Tcl/Tk headers)\n");
    fprintf(stderr, "pyib: install tcl-tk and rebuild pyib to enable it\n");
    exit(1);
}
void pyib_tcl_eval(const char *text, int32_t length) { (void)text; (void)length; pyib_tcl_init(); }
double pyib_tcl_result(void) { pyib_tcl_init(); return 0; }
double pyib_tcl_new(void) { pyib_tcl_init(); return 0; }
void pyib_register_trace_dispatch(void *fn) { (void)fn; pyib_tcl_init(); }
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
double pyib_var_new(double value, int32_t tag, bool has_master) { (void)value; (void)tag; (void)has_master; pyib_tcl_init(); return 0; }
double pyib_var_get(double var) { (void)var; pyib_tcl_init(); return 0; }
void pyib_var_set(double var, double value, int32_t tag) { (void)var; (void)value; (void)tag; pyib_tcl_init(); }
double pyib_entry_new(double parent, double options) { (void)parent; (void)options; pyib_tcl_init(); return 0; }
double pyib_entry_get(double entry) { (void)entry; pyib_tcl_init(); return 0; }
double pyib_text_new(double parent, double options) { (void)parent; (void)options; pyib_tcl_init(); return 0; }
double pyib_canvas_new(double parent, double options) { (void)parent; (void)options; pyib_tcl_init(); return 0; }
double pyib_menu_new(double parent, double options) { (void)parent; (void)options; pyib_tcl_init(); return 0; }
double pyib_menubutton_new(double parent, double options) { (void)parent; (void)options; pyib_tcl_init(); return 0; }
double pyib_message_new(double parent, double options) { (void)parent; (void)options; pyib_tcl_init(); return 0; }
double pyib_labelframe_new(double parent, double options) { (void)parent; (void)options; pyib_tcl_init(); return 0; }
double pyib_panedwindow_new(double parent, double options) { (void)parent; (void)options; pyib_tcl_init(); return 0; }
double pyib_spinbox_new(double parent, double options) { (void)parent; (void)options; pyib_tcl_init(); return 0; }
double pyib_optionmenu_new(double parent, double variable, double init_value, int32_t init_tag, double rest) { (void)parent; (void)variable; (void)init_value; (void)init_tag; (void)rest; pyib_tcl_init(); return 0; }
void pyib_widget_pack_opts(double widget, double options) { (void)widget; (void)options; pyib_tcl_init(); }
void pyib_widget_grid_opts(double widget, double options) { (void)widget; (void)options; pyib_tcl_init(); }
void pyib_widget_place(double widget, double options) { (void)widget; (void)options; pyib_tcl_init(); }
void pyib_widget_pack_forget(double widget) { (void)widget; pyib_tcl_init(); }
void pyib_widget_grid_forget(double widget) { (void)widget; pyib_tcl_init(); }
void pyib_widget_place_forget(double widget) { (void)widget; pyib_tcl_init(); }
double pyib_widget_cget(double widget, double key) { (void)widget; (void)key; pyib_tcl_init(); return 0; }
void pyib_widget_configure(double widget, double options) { (void)widget; (void)options; pyib_tcl_init(); }
double pyib_widget_winfo_width(double widget) { (void)widget; pyib_tcl_init(); return 0; }
double pyib_widget_winfo_height(double widget) { (void)widget; pyib_tcl_init(); return 0; }
void pyib_entry_insert(double entry, double index, int32_t index_tag, double text) { (void)entry; (void)index; (void)index_tag; (void)text; pyib_tcl_init(); }
void pyib_entry_delete(double entry, double start, int32_t start_tag, double end, int32_t end_tag, int32_t has_end) { (void)entry; (void)start; (void)start_tag; (void)end; (void)end_tag; (void)has_end; pyib_tcl_init(); }
void pyib_entry_icursor(double entry, double index, int32_t tag) { (void)entry; (void)index; (void)tag; pyib_tcl_init(); }
void pyib_text_insert(double w, double index, int32_t index_tag, double text) { (void)w; (void)index; (void)index_tag; (void)text; pyib_tcl_init(); }
void pyib_text_delete(double w, double start, int32_t start_tag, double end, int32_t end_tag, int32_t has_end) { (void)w; (void)start; (void)start_tag; (void)end; (void)end_tag; (void)has_end; pyib_tcl_init(); }
double pyib_text_get(double w, double start, double end) { (void)w; (void)start; (void)end; pyib_tcl_init(); return 0; }
void pyib_text_see(double w, double index, int32_t tag) { (void)w; (void)index; (void)tag; pyib_tcl_init(); }
void pyib_listbox_insert(double w, double index, int32_t index_tag, double text) { (void)w; (void)index; (void)index_tag; (void)text; pyib_tcl_init(); }
void pyib_listbox_delete(double w, double start, int32_t start_tag, double end, int32_t end_tag, int32_t has_end) { (void)w; (void)start; (void)start_tag; (void)end; (void)end_tag; (void)has_end; pyib_tcl_init(); }
double pyib_listbox_get(double w, double index, int32_t tag) { (void)w; (void)index; (void)tag; pyib_tcl_init(); return 0; }
double pyib_listbox_curselection(double w) { (void)w; pyib_tcl_init(); return 0; }
double pyib_listbox_size(double w) { (void)w; pyib_tcl_init(); return 0; }
double pyib_canvas_create_line(double w, double x1, double y1, double x2, double y2) { (void)w; (void)x1; (void)y1; (void)x2; (void)y2; pyib_tcl_init(); return 0; }
double pyib_canvas_create_rectangle(double w, double x1, double y1, double x2, double y2) { (void)w; (void)x1; (void)y1; (void)x2; (void)y2; pyib_tcl_init(); return 0; }
double pyib_canvas_create_oval(double w, double x1, double y1, double x2, double y2) { (void)w; (void)x1; (void)y1; (void)x2; (void)y2; pyib_tcl_init(); return 0; }
double pyib_canvas_create_text(double w, double x, double y, double text) { (void)w; (void)x; (void)y; (void)text; pyib_tcl_init(); return 0; }
double pyib_canvas_coords(double w, double item) { (void)w; (void)item; pyib_tcl_init(); return 0; }
void pyib_canvas_move(double w, double item, double dx, double dy) { (void)w; (void)item; (void)dx; (void)dy; pyib_tcl_init(); }
void pyib_canvas_delete(double w, double tag) { (void)w; (void)tag; pyib_tcl_init(); }
void pyib_menu_add_command(double w, double options) { (void)w; (void)options; pyib_tcl_init(); }
void pyib_menu_add_cascade(double w, double options) { (void)w; (void)options; pyib_tcl_init(); }
void pyib_menu_add_separator(double w) { (void)w; pyib_tcl_init(); }
double pyib_scale_get(double w) { (void)w; pyib_tcl_init(); return 0; }
void pyib_scale_set(double w, double value) { (void)w; (void)value; pyib_tcl_init(); }
void pyib_wm_title(double w, double title) { (void)w; (void)title; pyib_tcl_init(); }
void pyib_wm_geometry(double w, double geom) { (void)w; (void)geom; pyib_tcl_init(); }
void pyib_wm_minsize(double w, double wi, double he) { (void)w; (void)wi; (void)he; pyib_tcl_init(); }
void pyib_wm_maxsize(double w, double wi, double he) { (void)w; (void)wi; (void)he; pyib_tcl_init(); }
void pyib_wm_resizable(double w, int32_t rw, int32_t rh) { (void)w; (void)rw; (void)rh; pyib_tcl_init(); }
void pyib_wm_withdraw(double w) { (void)w; pyib_tcl_init(); }
void pyib_wm_deiconify(double w) { (void)w; pyib_tcl_init(); }
void pyib_wm_overrideredirect(double w, int32_t flag) { (void)w; (void)flag; pyib_tcl_init(); }
void pyib_wm_protocol(double w, double name, double cb_val, int32_t cb_tag) { (void)w; (void)name; (void)cb_val; (void)cb_tag; pyib_tcl_init(); }
double pyib_after(double w, int32_t ms, double cb_val, int32_t cb_tag) { (void)w; (void)ms; (void)cb_val; (void)cb_tag; pyib_tcl_init(); return 0; }
void pyib_after_cancel(double w, double id) { (void)w; (void)id; pyib_tcl_init(); }
void pyib_bind(double w, double seq, double cb_val, int32_t cb_tag) { (void)w; (void)seq; (void)cb_val; (void)cb_tag; pyib_tcl_init(); }
void pyib_unbind(double w, double seq) { (void)w; (void)seq; pyib_tcl_init(); }
double pyib_var_trace_add(double var, double mode, int32_t mode_tag, double value, int32_t tag) { (void)var; (void)mode; (void)mode_tag; (void)value; (void)tag; pyib_tcl_init(); return 0; }
double pyib_var_trace_info(double var) { (void)var; pyib_tcl_init(); return 0; }
void pyib_var_trace_remove(double var, double mode, int32_t mode_tag, double command, int32_t command_tag) { (void)var; (void)mode; (void)mode_tag; (void)command; (void)command_tag; pyib_tcl_init(); }

double pyib_photoimage_new(double options) { (void)options; pyib_tcl_init(); return 0; }
double pyib_bitmapimage_new(double options) { (void)options; pyib_tcl_init(); return 0; }
double pyib_image_width(double img) { (void)img; pyib_tcl_init(); return 0; }
double pyib_image_height(double img) { (void)img; pyib_tcl_init(); return 0; }
double pyib_image_type(double img) { (void)img; pyib_tcl_init(); return 0; }
double pyib_ttk_new(double parent, double class_str, double options) { (void)parent; (void)class_str; (void)options; pyib_tcl_init(); return 0; }
double pyib_ttk_style_new(double dummy) { (void)dummy; pyib_tcl_init(); return 0; }
void pyib_ttk_style_configure(double style, double options) { (void)style; (void)options; pyib_tcl_init(); }
void pyib_ttk_style_map(double style, double options) { (void)style; (void)options; pyib_tcl_init(); }
double pyib_ttk_style_lookup(double style, double name, double opt) { (void)style; (void)name; (void)opt; pyib_tcl_init(); return 0; }
double pyib_ttk_theme_use(double style, double name) { (void)style; (void)name; pyib_tcl_init(); return 0; }
double pyib_ttk_theme_names(double style) { (void)style; pyib_tcl_init(); return 0; }
double pyib_scrolledtext_new(double parent, double options) { (void)parent; (void)options; pyib_tcl_init(); return 0; }
double pyib_tk_font_new(double options) { (void)options; pyib_tcl_init(); return 0; }
double pyib_tk_font_families(void) { pyib_tcl_init(); return 0; }
double pyib_tk_font_names(void) { pyib_tcl_init(); return 0; }
double pyib_tk_dialog_file_open(double options) { (void)options; pyib_tcl_init(); return 0; }
double pyib_tk_dialog_file_save(double options) { (void)options; pyib_tcl_init(); return 0; }
double pyib_tk_dialog_dir(double options) { (void)options; pyib_tcl_init(); return 0; }
double pyib_tk_dialog_color(double options) { (void)options; pyib_tcl_init(); return 0; }
double pyib_tk_dialog_messagebox(double options) { (void)options; pyib_tcl_init(); return 0; }
bool pyib_tk_getboolean(double value, int32_t tag) { (void)value; (void)tag; pyib_tcl_init(); return false; }
double pyib_tk_getint(double value, int32_t tag) { (void)value; (void)tag; pyib_tcl_init(); return 0; }
double pyib_tk_getdouble(double value, int32_t tag) { (void)value; (void)tag; pyib_tcl_init(); return 0; }
void pyib_tk_update(void) { pyib_tcl_init(); }
void pyib_tk_update_idletasks(void) { pyib_tcl_init(); }
void pyib_after_idle(double cb_val, int32_t cb_tag) { (void)cb_val; (void)cb_tag; pyib_tcl_init(); }
void pyib_wm_transient(double w, double master) { (void)w; (void)master; pyib_tcl_init(); }
void pyib_wm_iconify(double w) { (void)w; pyib_tcl_init(); }
double pyib_wm_state(double w) { (void)w; pyib_tcl_init(); return 0; }
void pyib_wm_attributes(double w, double options) { (void)w; (void)options; pyib_tcl_init(); }
double pyib_winfo_toplevel(double w) { (void)w; pyib_tcl_init(); return 0; }
double pyib_winfo_children(double w) { (void)w; pyib_tcl_init(); return 0; }
double pyib_winfo_class(double w) { (void)w; pyib_tcl_init(); return 0; }
bool pyib_winfo_exists(double w) { (void)w; pyib_tcl_init(); return false; }
bool pyib_winfo_ismapped(double w) { (void)w; pyib_tcl_init(); return false; }
double pyib_winfo_x(double w) { (void)w; pyib_tcl_init(); return 0; }
double pyib_winfo_y(double w) { (void)w; pyib_tcl_init(); return 0; }
double pyib_winfo_rootx(double w) { (void)w; pyib_tcl_init(); return 0; }
double pyib_winfo_rooty(double w) { (void)w; pyib_tcl_init(); return 0; }
void pyib_widget_lift(double w) { (void)w; pyib_tcl_init(); }
void pyib_widget_lower(double w) { (void)w; pyib_tcl_init(); }
void pyib_clipboard_clear(void) { pyib_tcl_init(); }
void pyib_clipboard_append(double text) { (void)text; pyib_tcl_init(); }
double pyib_clipboard_get(void) { pyib_tcl_init(); return 0; }
void pyib_bell(void) { pyib_tcl_init(); }
double pyib_widget_call(double widget, double method, double args) { (void)widget; (void)method; (void)args; pyib_tcl_init(); return 0; }

#endif
