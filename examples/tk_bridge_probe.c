/* The whole tkinter architecture, in one file and no Python.
 *
 * `_tkinter` is not a reimplementation of Tk -- it embeds a Tcl interpreter and
 * pushes command *strings* at it. Anything that can call C can do the same. */
#include <stdio.h>
#include <string.h>
#include <tcl.h>
#include <tk.h>

/* A callback: Tcl calls this C function when the button is pressed. This is the
 * hinge -- it is how a widget event reaches compiled code. */
static int on_click(ClientData data, Tcl_Interp *interp, int objc, Tcl_Obj *const objv[]) {
    (void)data; (void)interp; (void)objc; (void)objv;
    printf("callback fired from Tcl\n");
    return TCL_OK;
}

int main(void) {
    Tcl_Interp *interp = Tcl_CreateInterp();
    if (Tcl_Init(interp) != TCL_OK) {
        printf("Tcl_Init: %s\n", Tcl_GetStringResult(interp));
        return 1;
    }
    if (Tk_Init(interp) != TCL_OK) {
        /* No display is not a failure of the argument -- it is this shell. */
        printf("Tk_Init: %s\n", Tcl_GetStringResult(interp));
    } else {
        printf("Tk_Init: ok\n");
    }

    Tcl_CreateObjCommand(interp, "pyib_cb_0", on_click, NULL, NULL);

    /* Exactly what tkinter emits for `Button(root, text="Hi", command=f)`. */
    const char *script =
        "button .b -text {Hi} -command pyib_cb_0\n"
        "pack .b\n"
        "expr {2 + 3}\n";
    if (Tcl_Eval(interp, script) == TCL_OK) {
        printf("widget built; last result = %s\n", Tcl_GetStringResult(interp));
    } else {
        printf("eval: %s\n", Tcl_GetStringResult(interp));
    }

    /* Invoking the callback the way a real button press would. */
    Tcl_Eval(interp, "pyib_cb_0");
    printf("tcl version = ");
    Tcl_Eval(interp, "info patchlevel");
    printf("%s\n", Tcl_GetStringResult(interp));
    return 0;
}
