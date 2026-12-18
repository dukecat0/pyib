/* Exercise retained callbacks and self-removal with the actual Tcl interpreter.
 * Include the collector to inspect slot reuse, as tests/gc/check.c does. */
#include <assert.h>
#include <stdio.h>
#include <string.h>
#include <tcl.h>
#include "../../runtime/core/collect.c"

static double variable;
static int calls;
static void force_collect(void) { pyib_gc_threshold = 0; pyib_gc_safepoint(); }
static double text(const char *value) { return pyib_str_new(value, (int32_t)strlen(value)); }

static void dispatch(double callback, int32_t tag, double name, double index, double operation) {
    assert(tag == PYIB_TAG_CLOSURE);
    assert(strcmp(pyib_str_buffer(name), "PY_VAR0") == 0);
    assert(pyib_str_length(index) == 0);
    assert(strcmp(pyib_str_buffer(operation), "write") == 0);
    int32_t row = pyib_list_index(callback);
    double captured = pyib_list_value_ptrs[row][0];
    double command = pyib_list_value_ptrs[row][1];
    pyib_var_trace_remove(variable, text("write"), PYIB_TAG_STRING, command, PYIB_TAG_STRING);
    force_collect();
    /* Deleting an active command cannot release its capture or Tcl arguments. */
    assert(strcmp(pyib_str_buffer(captured), "retained") == 0);
    assert(strcmp(pyib_str_buffer(name), "PY_VAR0") == 0);
    assert(strcmp(pyib_str_buffer(operation), "write") == 0);
    calls++;
}

int main(void) {
    pyib_str_table_init(NULL, NULL, 0);
    pyib_gc_init(NULL, NULL, 0);
    pyib_tcl_new();
    variable = pyib_var_new(text("initial"), PYIB_TAG_STRING, true);
    pyib_register_trace_dispatch((void *)dispatch);
    for (int round = 0; round < 300; round++) {
        double captured = text("retained");
        double callback = pyib_list_new();
        pyib_list_append(callback, captured, PYIB_TAG_STRING);
        double command = pyib_var_trace_add(variable, text("write"), PYIB_TAG_STRING, callback, PYIB_TAG_CLOSURE);
        pyib_list_append(callback, command, PYIB_TAG_STRING);
        force_collect();
        assert(strcmp(pyib_str_buffer(captured), "retained") == 0);
        pyib_var_set(variable, text("changed"), PYIB_TAG_STRING);
        force_collect();
        assert(pyib_list_value_ptrs[pyib_id_index_of(callback)] == NULL);
        assert(pyib_string_ptrs[pyib_id_index_of(captured)] == NULL);
        double traces = pyib_var_trace_info(variable);
        assert(pyib_list_lengths[pyib_list_index(traces)] == 0);
    }
    assert(calls == 300);
    assert(pyib_gc_pin_count <= 2);
    int major, minor, patch, type;
    Tcl_GetVersion(&major, &minor, &patch, &type);
    printf("Tcl %d.%d.%d callbacks: retention, active deletion, collection and root reuse passed\n", major, minor, patch);
    return 0;
}
