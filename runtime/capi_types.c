/* Fixed-size extension types. Objects use their declared C layout, never the
 * core Object union. Static types live for the process; heap types own metadata. */
#include "capi/type_internal.h"
#include <stdbool.h>

typedef struct {
    char *name, *doc;
    PyTypeObject *owned_base;
    PyBufferProcs buffer;
    PyNumberMethods number;
    PySequenceMethods sequence;
    PyMappingMethods mapping;
} TypeState;
static int error(PyObject *type, const char *message) { PyErr_SetString(type, message); return -1; }
static char *copy_text(const char *s) {
    if (!s) return NULL;
    char *copy = malloc(strlen(s) + 1); if (copy) strcpy(copy, s); else PyErr_NoMemory(); return copy;
}
static void instance_dealloc(PyObject *o) {
    PyTypeObject *type = Py_TYPE(o); type->tp_free(o);
    if (type->tp_flags & Py_TPFLAGS_HEAPTYPE) Py_DECREF(type);
}
/* Static C base destructors do not own a heap-type reference. Heap subtypes
 * must release it after calling that base, with the actual type still visible. */
static void static_base_dealloc(PyObject *o) {
    PyTypeObject *type = Py_TYPE(o), *base = type->tp_base;
    while (base && base->tp_dealloc == static_base_dealloc) base = base->tp_base;
    base->tp_dealloc(o); Py_DECREF(type);
}
int PyType_IsSubtype(PyTypeObject *type, PyTypeObject *base) {
    for (; type; type = type->tp_base) if (type == base) return 1;
    return 0;
}
static size_t member_size(int kind) {
    switch (kind) {
    case Py_T_INT: return sizeof(int);
    case Py_T_LONG: return sizeof(long);
    case Py_T_DOUBLE: return sizeof(double);
    case Py_T_BOOL: return sizeof(char);
    case Py_T_OBJECT: case Py_T_OBJECT_EX: return sizeof(PyObject *);
    case Py_T_LONGLONG: return sizeof(long long);
    case Py_T_PYSSIZET: return sizeof(Py_ssize_t);
    default: return 0;
    }
}
static int validate_type(PyTypeObject *t) {
    if (t->tp_itemsize || t->tp_dictoffset || t->tp_weaklistoffset || t->tp_traverse || t->tp_clear ||
        t->tp_bases || t->tp_dict)
        return error(PyExc_NotImplementedError, "variable layouts, instance dictionaries and GC are not supported");
    PyNumberMethods *n = t->tp_as_number;
    if (n && (n->nb_add || n->nb_subtract || n->nb_multiply || n->nb_remainder || n->nb_divmod || n->nb_power ||
        n->nb_negative || n->nb_positive || n->nb_absolute || n->nb_invert || n->nb_lshift ||
        n->nb_rshift || n->nb_and || n->nb_xor || n->nb_or || n->nb_int || n->nb_reserved || n->nb_float ||
        n->nb_inplace_add || n->nb_inplace_subtract || n->nb_inplace_multiply || n->nb_inplace_remainder ||
        n->nb_inplace_power || n->nb_inplace_lshift || n->nb_inplace_rshift || n->nb_inplace_and ||
        n->nb_inplace_xor || n->nb_inplace_or || n->nb_floor_divide || n->nb_true_divide ||
        n->nb_inplace_floor_divide || n->nb_inplace_true_divide || n->nb_matrix_multiply || n->nb_inplace_matrix_multiply))
        return error(PyExc_NotImplementedError, "only nb_index and nb_bool numeric slots are supported");
    PySequenceMethods *q = t->tp_as_sequence;
    if (q && (q->sq_concat || q->sq_repeat || q->was_sq_slice || q->was_sq_ass_slice || q->sq_inplace_concat || q->sq_inplace_repeat))
        return error(PyExc_NotImplementedError, "sequence concatenation/repetition slots are not supported");
    unsigned long supported = Py_TPFLAGS_HEAPTYPE | Py_TPFLAGS_BASETYPE | Py_TPFLAGS_IMMUTABLETYPE | Py_TPFLAGS_READYING;
    if (t->tp_flags & ~supported) return error(PyExc_NotImplementedError, "unsupported C type flags");
    if (t->tp_basicsize < (Py_ssize_t)sizeof(PyObject)) return error(PyExc_TypeError, "type layout is smaller than PyObject");
    for (PyMethodDef *m = t->tp_methods; m && m->ml_name; m++) if (!pyib_capi_valid_method(m)) return -1;
    for (PyMemberDef *m = t->tp_members; m && m->name; m++) {
        size_t size = member_size(m->type);
        if (!size || (m->flags & ~Py_READONLY)) return error(PyExc_NotImplementedError, "unsupported C member kind or flags");
        if (m->offset < (Py_ssize_t)sizeof(PyObject) || m->offset > t->tp_basicsize ||
            size > (size_t)(t->tp_basicsize - m->offset)) return error(PyExc_TypeError, "C member lies outside the instance layout");
    }
    if (t->tp_as_buffer && t->tp_as_buffer->bf_releasebuffer && !t->tp_as_buffer->bf_getbuffer)
        return error(PyExc_TypeError, "buffer release slot requires a getbuffer slot");
    return 0;
}
int PyType_Ready(PyTypeObject *type) {
    if (!type || !type->tp_name || !*type->tp_name) return error(PyExc_TypeError, "type needs a nonempty name");
    if (type->tp_flags & Py_TPFLAGS_READY) return 0;
    if (type->tp_flags & Py_TPFLAGS_READYING) return error(PyExc_TypeError, "cyclic C type inheritance");
    if (type->ob_type && type->ob_type != &PyType_Type) return error(PyExc_NotImplementedError, "custom metaclasses are not supported");
    type->tp_flags |= Py_TPFLAGS_READYING;
    PyTypeObject c = *type;
    c.tp_base = c.tp_base ? c.tp_base : &PyBaseObject_Type;
    if (PyType_Ready(c.tp_base)) goto failure;
    if (c.tp_base != &PyBaseObject_Type && (!c.tp_base->_pyib_state || !(c.tp_base->tp_flags & Py_TPFLAGS_BASETYPE))) {
        error(PyExc_TypeError, "base must be a subclassable custom type or object"); goto failure;
    }
    if (!(c.tp_flags & Py_TPFLAGS_HEAPTYPE) && (c.tp_base->tp_flags & Py_TPFLAGS_HEAPTYPE)) {
        error(PyExc_TypeError, "static types cannot inherit heap types"); goto failure;
    }
    if (!c.tp_basicsize) c.tp_basicsize = c.tp_base == &PyBaseObject_Type ? (Py_ssize_t)sizeof(PyObject) : c.tp_base->tp_basicsize;
    if (c.tp_base != &PyBaseObject_Type && c.tp_basicsize < c.tp_base->tp_basicsize) {
        error(PyExc_TypeError, "derived layout is smaller than its base"); goto failure;
    }
    int own_buffer = c.tp_as_buffer != NULL;
    PyBufferProcs merged_buffer = {0};
    if (own_buffer) {
        merged_buffer = *c.tp_as_buffer;
        if (c.tp_base->tp_as_buffer) {
            if (!merged_buffer.bf_getbuffer) merged_buffer.bf_getbuffer = c.tp_base->tp_as_buffer->bf_getbuffer;
            if (!merged_buffer.bf_releasebuffer) merged_buffer.bf_releasebuffer = c.tp_base->tp_as_buffer->bf_releasebuffer;
        }
        c.tp_as_buffer = &merged_buffer;
    }
    int own_number = c.tp_as_number != NULL;
    PyNumberMethods merged_number = {0};
    if (own_number) {
        merged_number = *c.tp_as_number;
        if (!merged_number.nb_index && c.tp_base->tp_as_number) merged_number.nb_index = c.tp_base->tp_as_number->nb_index;
        if (!merged_number.nb_bool && c.tp_base->tp_as_number) merged_number.nb_bool = c.tp_base->tp_as_number->nb_bool;
        c.tp_as_number = &merged_number;
    }
    int own_sequence = c.tp_as_sequence != NULL, own_mapping = c.tp_as_mapping != NULL;
    PySequenceMethods merged_sequence = {0}; PyMappingMethods merged_mapping = {0};
    if (own_sequence) {
        merged_sequence = *c.tp_as_sequence;
        if (c.tp_base->tp_as_sequence) {
#define INHERIT(field) if (!merged_sequence.field) merged_sequence.field = c.tp_base->tp_as_sequence->field
            INHERIT(sq_length); INHERIT(sq_item); INHERIT(sq_ass_item); INHERIT(sq_contains);
#undef INHERIT
        }
        c.tp_as_sequence = &merged_sequence;
    }
    if (own_mapping) {
        merged_mapping = *c.tp_as_mapping;
        if (c.tp_base->tp_as_mapping) {
#define INHERIT(field) if (!merged_mapping.field) merged_mapping.field = c.tp_base->tp_as_mapping->field
            INHERIT(mp_length); INHERIT(mp_subscript); INHERIT(mp_ass_subscript);
#undef INHERIT
        }
        c.tp_as_mapping = &merged_mapping;
    }
    if (validate_type(&c)) goto failure;
    if (!c.tp_new) c.tp_new = c.tp_base->tp_new ? c.tp_base->tp_new : PyType_GenericNew;
    if (!c.tp_init) c.tp_init = c.tp_base->tp_init;
    if (!c.tp_alloc) c.tp_alloc = c.tp_base->tp_alloc ? c.tp_base->tp_alloc : PyType_GenericAlloc;
    if (!c.tp_free) c.tp_free = c.tp_base->tp_free ? c.tp_base->tp_free : free;
    if (!c.tp_dealloc) {
        if (c.tp_base == &PyBaseObject_Type || c.tp_base->tp_dealloc == instance_dealloc) c.tp_dealloc = instance_dealloc;
        else if ((c.tp_flags & Py_TPFLAGS_HEAPTYPE) && !(c.tp_base->tp_flags & Py_TPFLAGS_HEAPTYPE)) c.tp_dealloc = static_base_dealloc;
        else c.tp_dealloc = c.tp_base->tp_dealloc;
    }
    if (!c.tp_getattro) c.tp_getattro = c.tp_base->tp_getattro ? c.tp_base->tp_getattro : PyObject_GenericGetAttr;
    if (!c.tp_setattro) c.tp_setattro = c.tp_base->tp_setattro ? c.tp_base->tp_setattro : PyObject_GenericSetAttr;
    if (!c.tp_call) c.tp_call = c.tp_base->tp_call;
    if (!c.tp_repr) c.tp_repr = c.tp_base->tp_repr;
    if (!c.tp_str) c.tp_str = c.tp_base->tp_str;
    if (!c.tp_as_buffer) c.tp_as_buffer = c.tp_base->tp_as_buffer;
    if (!c.tp_as_number) c.tp_as_number = c.tp_base->tp_as_number;
    if (!c.tp_as_sequence) c.tp_as_sequence = c.tp_base->tp_as_sequence;
    if (!c.tp_as_mapping) c.tp_as_mapping = c.tp_base->tp_as_mapping;
    if (!c.tp_iter) c.tp_iter = c.tp_base->tp_iter;
    if (!c.tp_iternext) c.tp_iternext = c.tp_base->tp_iternext;
    if (!c.tp_hash) c.tp_hash = c.tp_richcompare ? PyObject_HashNotImplemented : c.tp_base->tp_hash;
    if (!c.tp_richcompare) c.tp_richcompare = c.tp_base->tp_richcompare;
    TypeState *state = c._pyib_state;
    int fresh = state == NULL;
    if (fresh) state = calloc(1, sizeof(*state));
    if (!state) { PyErr_NoMemory(); goto failure; }
    PyObject *dict = PyDict_New();
    if (!dict) { if (fresh) free(state); goto failure; }
    state->owned_base = (PyTypeObject *)Py_NewRef((PyObject *)c.tp_base);
    if (own_buffer) { state->buffer = merged_buffer; c.tp_as_buffer = &state->buffer; }
    if (own_number) { state->number = merged_number; c.tp_as_number = &state->number; }
    if (own_sequence) { state->sequence = merged_sequence; c.tp_as_sequence = &state->sequence; }
    if (own_mapping) { state->mapping = merged_mapping; c.tp_as_mapping = &state->mapping; }
    c._pyib_state = state; c.tp_dict = dict; c.ob_type = &PyType_Type;
    c.tp_flags = (c.tp_flags & ~Py_TPFLAGS_READYING) | Py_TPFLAGS_READY;
    if (!(c.tp_flags & Py_TPFLAGS_HEAPTYPE)) { c.ob_refcnt = PY_SSIZE_T_MAX; c.tp_flags |= Py_TPFLAGS_IMMUTABLETYPE; }
    *type = c; return 0;
failure:
    type->tp_flags &= ~Py_TPFLAGS_READYING; return -1;
}
PyObject *PyObject_Init(PyObject *o, PyTypeObject *type) {
    if (!o) return PyErr_NoMemory();
    if (PyType_Ready(type)) return NULL;
    o->ob_refcnt = 1; o->ob_type = type;
    if (type->tp_flags & Py_TPFLAGS_HEAPTYPE) Py_INCREF(type);
    return o;
}
PyVarObject *PyObject_InitVar(PyVarObject *o, PyTypeObject *type, Py_ssize_t size) {
    if (size || !type || type->tp_basicsize < (Py_ssize_t)sizeof(PyVarObject)) {
        error(PyExc_NotImplementedError, "variable-size C allocation is not supported"); return NULL;
    }
    if (!PyObject_Init((PyObject *)o, type)) return NULL;
    o->ob_size = 0; return o;
}
PyObject *PyType_GenericAlloc(PyTypeObject *type, Py_ssize_t count) {
    if (PyType_Ready(type)) return NULL;
    if (count || type->tp_itemsize || !type->_pyib_state) {
        error(PyExc_NotImplementedError, "allocation requires a fixed-size custom type"); return NULL;
    }
    PyObject *o = calloc(1, (size_t)type->tp_basicsize); if (!o) return PyErr_NoMemory();
    if (!PyObject_Init(o, type)) { free(o); return NULL; }
    return o;
}
PyObject *_PyObject_New(PyTypeObject *type) { return PyType_GenericAlloc(type, 0); }
PyObject *PyType_GenericNew(PyTypeObject *type, PyObject *args, PyObject *kwargs) {
    (void)args; (void)kwargs;
    if (PyType_Ready(type)) return NULL;
    return type->tp_alloc(type, 0);
}
PyObject *pyib_capi_type_call(PyTypeObject *type, PyObject *args, PyObject *kwargs) {
    if (PyType_Ready(type)) return NULL;
    if (!type->_pyib_state) {
        if (PyExceptionClass_Check((PyObject *)type)) return pyib_capi_exception_new(type, args, kwargs);
        error(PyExc_NotImplementedError, "built-in C type construction is not supported"); return NULL;
    }
    PyObject *o = pyib_capi_checked_result(type->tp_new(type, args, kwargs)); if (!o) return NULL;
    if (PyObject_TypeCheck(o, type)) {
        initproc init = Py_TYPE(o)->tp_init;
        if (init) {
            int status = init(o, args, kwargs);
            if (status < 0) {
                Py_DECREF(o);
                if (!PyErr_Occurred()) error(PyExc_SystemError, "type initializer failed without an exception");
                return NULL;
            }
        } else if (type->tp_new == PyType_GenericNew && (PyTuple_Size(args) || (kwargs && PyDict_Size(kwargs)))) {
            Py_DECREF(o); error(PyExc_TypeError, "type takes no arguments"); return NULL;
        }
    }
    return o;
}
void pyib_capi_type_destroy(PyObject *o) {
    PyTypeObject *t = (PyTypeObject *)o; TypeState *state = t->_pyib_state;
    Py_XDECREF(t->tp_dict);
    if (state) { Py_XDECREF(state->owned_base); free(state->name); free(state->doc); free(state); }
    free(t);
}
static int set_slot(PyTypeObject *t, TypeState *state, int slot, void *p) {
    switch (slot) {
#define FUNCTION(id, field, kind) case id: t->field = (kind)p; break
    FUNCTION(Py_tp_alloc, tp_alloc, allocfunc);
    FUNCTION(Py_tp_call, tp_call, ternaryfunc);
    FUNCTION(Py_tp_clear, tp_clear, inquiry);
    FUNCTION(Py_tp_dealloc, tp_dealloc, destructor);
    FUNCTION(Py_tp_getattro, tp_getattro, getattrofunc);
    FUNCTION(Py_tp_init, tp_init, initproc);
    FUNCTION(Py_tp_iter, tp_iter, getiterfunc);
    FUNCTION(Py_tp_iternext, tp_iternext, iternextfunc);
    FUNCTION(Py_tp_new, tp_new, newfunc);
    FUNCTION(Py_tp_repr, tp_repr, reprfunc);
    FUNCTION(Py_tp_richcompare, tp_richcompare, richcmpfunc);
    FUNCTION(Py_tp_hash, tp_hash, hashfunc);
    FUNCTION(Py_tp_setattro, tp_setattro, setattrofunc);
    FUNCTION(Py_tp_str, tp_str, reprfunc);
    FUNCTION(Py_tp_traverse, tp_traverse, traverseproc);
    FUNCTION(Py_tp_free, tp_free, freefunc);
#undef FUNCTION
    case Py_tp_base: t->tp_base = p; break;
    case Py_tp_doc: t->tp_doc = p; break;
    case Py_tp_methods: t->tp_methods = p; break;
    case Py_tp_members: t->tp_members = p; break;
    case Py_tp_getset: t->tp_getset = p; break;
    case Py_bf_getbuffer: state->buffer.bf_getbuffer = (getbufferproc)p; t->tp_as_buffer = &state->buffer; break;
    case Py_bf_releasebuffer: state->buffer.bf_releasebuffer = (releasebufferproc)p; t->tp_as_buffer = &state->buffer; break;
    case Py_nb_bool: state->number.nb_bool = (inquiry)p; t->tp_as_number = &state->number; break;
#define PROTOCOL(id, table, field, kind) case id: state->table.field = (kind)p; t->tp_as_##table = &state->table; break
    PROTOCOL(Py_sq_length, sequence, sq_length, lenfunc);
    PROTOCOL(Py_sq_item, sequence, sq_item, ssizeargfunc);
    PROTOCOL(Py_sq_ass_item, sequence, sq_ass_item, ssizeobjargproc);
    PROTOCOL(Py_sq_contains, sequence, sq_contains, objobjproc);
    PROTOCOL(Py_mp_length, mapping, mp_length, lenfunc);
    PROTOCOL(Py_mp_subscript, mapping, mp_subscript, binaryfunc);
    PROTOCOL(Py_mp_ass_subscript, mapping, mp_ass_subscript, objobjargproc);
#undef PROTOCOL
    case Py_nb_index: state->number.nb_index = (unaryfunc)p; t->tp_as_number = &state->number; break;
    default: return error(PyExc_NotImplementedError, "unsupported C type specification slot");
    }
    return 0;
}
PyObject *PyType_FromSpecWithBases(PyType_Spec *spec, PyObject *bases) {
    if (!spec || !spec->name || !*spec->name || !spec->slots || spec->basicsize < 0 || spec->itemsize < 0) {
        error(PyExc_TypeError, "invalid C type specification"); return NULL;
    }
    if (spec->flags & ~(Py_TPFLAGS_HEAPTYPE | Py_TPFLAGS_BASETYPE | Py_TPFLAGS_IMMUTABLETYPE)) {
        error(PyExc_NotImplementedError, "unsupported C type specification flags"); return NULL;
    }
    PyTypeObject *t = calloc(1, sizeof(*t)); if (!t) return PyErr_NoMemory();
    t->ob_refcnt = 1; t->ob_type = &PyType_Type; t->tp_basicsize = spec->basicsize; t->tp_itemsize = spec->itemsize;
    t->tp_flags = spec->flags | Py_TPFLAGS_HEAPTYPE;
    TypeState *state = calloc(1, sizeof(*state));
    if (!state) { free(t); return PyErr_NoMemory(); }
    t->_pyib_state = state;
    state->name = copy_text(spec->name); if (!state->name) goto failure;
    t->tp_name = state->name;
    for (PyType_Slot *slot = spec->slots; slot->slot; slot++) {
        for (PyType_Slot *old = spec->slots; old < slot; old++) if (old->slot == slot->slot) {
            error(PyExc_SystemError, "duplicate C type specification slot"); goto failure;
        }
        if (set_slot(t, state, slot->slot, slot->pfunc)) goto failure;
    }
    if (bases) {
        if (!PyTuple_Check(bases) || PyTuple_Size(bases) > 1) { error(PyExc_NotImplementedError, "type bases must be a tuple with at most one base"); goto failure; }
        if (t->tp_base) { error(PyExc_TypeError, "base provided in both slots and bases"); goto failure; }
        if (PyTuple_Size(bases)) {
            PyObject *base = PyTuple_GetItem(bases, 0);
            if (!PyType_Check(base)) { error(PyExc_TypeError, "base must be a type"); goto failure; }
            t->tp_base = (PyTypeObject *)base;
        }
    }
    if (t->tp_doc) { state->doc = copy_text(t->tp_doc); if (!state->doc) goto failure; t->tp_doc = state->doc; }
    if (PyType_Ready(t)) goto failure;
    return (PyObject *)t;
failure:
    Py_DECREF(t); return NULL;
}
PyObject *PyType_FromSpec(PyType_Spec *spec) { return PyType_FromSpecWithBases(spec, NULL); }

void pyib_capi_exception_destroy(PyObject *o) {
    PyTypeObject *type = Py_TYPE(o);
    PyibException *e = (PyibException *)o;
    Py_XDECREF(e->args); Py_XDECREF(e->traceback); Py_XDECREF(e->context); Py_XDECREF(e->cause);
    type->tp_free(o); Py_DECREF(type);
}
PyObject *pyib_capi_exception_new(PyTypeObject *type, PyObject *args, PyObject *kwargs) {
    if (kwargs && PyDict_Size(kwargs)) {
        error(PyExc_TypeError, "exception constructor takes no keyword arguments"); return NULL;
    }
    PyibException *o;
    if (type->_pyib_state) o = (PyibException *)PyType_GenericAlloc(type, 0);
    else {
        o = calloc(1, sizeof(*o));
        if (o) { o->ob_refcnt = 1; o->ob_type = type; } else PyErr_NoMemory();
    }
    if (o) o->args = Py_NewRef(args);
    return (PyObject *)o;
}
static PyObject *exception_args(PyObject *o, void *closure) {
    (void)closure;
    PyObject *args = ((PyibException *)o)->args;
    return args ? Py_NewRef(args) : PyTuple_New(0);
}
static int set_exception_args(PyObject *o, PyObject *value, void *closure) {
    (void)closure;
    if (!value) return error(PyExc_TypeError, "exception args cannot be deleted");
    PyObject *args;
    args = PySequence_Tuple(value); if (!args) return -1;
    PyObject *old = ((PyibException *)o)->args;
    ((PyibException *)o)->args = args; Py_XDECREF(old); return 0;
}
static PyObject *exception_link(PyObject *o, void *closure) {
    int kind = (int)(intptr_t)closure;
    PyibException *e = (PyibException *)o;
    if (kind == 3) return PyBool_FromLong(e->suppress_context);
    PyObject *value = kind == 0 ? e->cause : kind == 1 ? e->context : e->traceback;
    return Py_NewRef(value ? value : Py_None);
}
static int set_exception_link(PyObject *o, PyObject *value, void *closure) {
    int kind = (int)(intptr_t)closure;
    if (!value) return error(PyExc_TypeError, "exception links cannot be deleted");
    if (kind == 3) {
        if (!PyBool_Check(value)) return error(PyExc_TypeError, "__suppress_context__ must be a bool");
        ((PyibException *)o)->suppress_context = value == Py_True; return 0;
    }
    if (kind == 2) return PyException_SetTraceback(o, value);
    if (value != Py_None && !PyExceptionInstance_Check(value)) return error(PyExc_TypeError, "exception link must be None or an exception");
    if (kind == 0) PyException_SetCause(o, value == Py_None ? NULL : Py_NewRef(value));
    else PyException_SetContext(o, value == Py_None ? NULL : Py_NewRef(value));
    return 0;
}
PyGetSetDef pyib_capi_exception_properties[] = {
    {"args", exception_args, set_exception_args, NULL, NULL},
    {"__cause__", exception_link, set_exception_link, NULL, (void *)0},
    {"__context__", exception_link, set_exception_link, NULL, (void *)1},
    {"__traceback__", exception_link, set_exception_link, NULL, (void *)2},
    {"__suppress_context__", exception_link, set_exception_link, NULL, (void *)3},
    {NULL, NULL, NULL, NULL, NULL}
};
PyObject *PyErr_NewException(const char *name, PyObject *base, PyObject *dict) {
    const char *dot = name ? strrchr(name, '.') : NULL;
    if (!dot || dot == name || !dot[1]) {
        error(PyExc_SystemError, "exception name must be module.Class"); return NULL;
    }
    if (!base) base = PyExc_Exception;
    if (PyTuple_Check(base)) {
        if (PyTuple_Size(base) != 1) {
            error(PyExc_NotImplementedError, "exception multiple inheritance is not supported"); return NULL;
        }
        base = PyTuple_GetItem(base, 0);
    }
    if (!PyExceptionClass_Check(base)) { error(PyExc_TypeError, "exception base must derive from BaseException"); return NULL; }
    if (dict && !PyDict_Check(dict)) { error(PyExc_TypeError, "exception namespace must be a dictionary"); return NULL; }
    PyTypeObject *parent = (PyTypeObject *)base;
    if (parent->_pyib_state && parent->tp_new != pyib_capi_exception_new) {
        error(PyExc_NotImplementedError, "exception base has an unsupported C constructor"); return NULL;
    }
    Py_ssize_t size = parent->tp_basicsize;
    if (size < (Py_ssize_t)sizeof(PyibException)) size = sizeof(PyibException);
    if (size > INT_MAX) { error(PyExc_OverflowError, "exception layout is too large"); return NULL; }
    PyObject *namespace = dict ? Py_NewRef(dict) : PyDict_New();
    if (!namespace) return NULL;
    Py_ssize_t position = 0; PyObject *key, *value;
    while (PyDict_Next(namespace, &position, &key, &value)) {
        if (!PyUnicode_Check(key)) {
            Py_DECREF(namespace); error(PyExc_TypeError, "exception attribute names must be strings"); return NULL;
        }
        Py_ssize_t length; const char *text = PyUnicode_AsUTF8AndSize(key, &length);
        if (length >= 4 && !strncmp(text, "__", 2) && !strcmp(text + length - 2, "__") &&
            strcmp(text, "__module__") && strcmp(text, "__doc__") && strcmp(text, "__qualname__")) {
            Py_DECREF(namespace); error(PyExc_NotImplementedError, "exception protocol overrides are not supported"); return NULL;
        }
    }
    if (!PyDict_GetItemString(namespace, "__module__")) {
        PyObject *module = PyUnicode_FromStringAndSize(name, dot - name);
        if (!module) { Py_DECREF(namespace); return NULL; }
        int status = PyDict_SetItemString(namespace, "__module__", module); Py_DECREF(module);
        if (status) { Py_DECREF(namespace); return NULL; }
    }
    /* Prepare an ordinary owned type, then install the exception base. This
     * controlled layout does not allow general subclassing of builtin unions. */
    PyType_Slot slots[] = {{Py_tp_new, (void *)pyib_capi_exception_new}, {Py_tp_dealloc, (void *)pyib_capi_exception_destroy},
                           {Py_tp_getset, pyib_capi_exception_properties}, {0, NULL}};
    PyType_Spec spec = {name, (int)size, 0, Py_TPFLAGS_BASETYPE, slots};
    PyObject *result = PyType_FromSpec(&spec);
    if (!result) { Py_DECREF(namespace); return NULL; }
    PyTypeObject *type = (PyTypeObject *)result;
    TypeState *state = type->_pyib_state;
    Py_DECREF(state->owned_base);
    state->owned_base = (PyTypeObject *)Py_NewRef(base); type->tp_base = parent;
    position = 0;
    while (PyDict_Next(namespace, &position, &key, &value)) {
        if (PyDict_SetItem(type->tp_dict, key, value)) { Py_DECREF(namespace); Py_DECREF(result); return NULL; }
    }
    Py_DECREF(namespace); return result;
}
void *PyType_GetSlot(PyTypeObject *t, int slot) {
    if (!t || PyType_Ready(t)) return NULL;
    switch (slot) {
#define SLOT(id, field) case id: return (void *)t->field
    SLOT(Py_tp_alloc, tp_alloc); SLOT(Py_tp_base, tp_base); SLOT(Py_tp_call, tp_call); SLOT(Py_tp_clear, tp_clear);
    SLOT(Py_tp_dealloc, tp_dealloc); SLOT(Py_tp_doc, tp_doc); SLOT(Py_tp_getattro, tp_getattro);
    SLOT(Py_tp_iter, tp_iter); SLOT(Py_tp_iternext, tp_iternext);
    SLOT(Py_tp_init, tp_init); SLOT(Py_tp_methods, tp_methods); SLOT(Py_tp_new, tp_new);
    SLOT(Py_tp_repr, tp_repr); SLOT(Py_tp_setattro, tp_setattro); SLOT(Py_tp_str, tp_str);
    SLOT(Py_tp_richcompare, tp_richcompare);
    SLOT(Py_tp_hash, tp_hash);
    SLOT(Py_tp_traverse, tp_traverse); SLOT(Py_tp_members, tp_members); SLOT(Py_tp_getset, tp_getset); SLOT(Py_tp_free, tp_free);
#undef SLOT
    case Py_bf_getbuffer: return t->tp_as_buffer ? (void *)t->tp_as_buffer->bf_getbuffer : NULL;
    case Py_bf_releasebuffer: return t->tp_as_buffer ? (void *)t->tp_as_buffer->bf_releasebuffer : NULL;
    case Py_nb_bool: return t->tp_as_number ? (void *)t->tp_as_number->nb_bool : NULL;
#define PROTOCOL(id, table, field) case id: return t->tp_as_##table ? (void *)t->tp_as_##table->field : NULL
    PROTOCOL(Py_sq_length, sequence, sq_length); PROTOCOL(Py_sq_item, sequence, sq_item);
    PROTOCOL(Py_sq_ass_item, sequence, sq_ass_item); PROTOCOL(Py_sq_contains, sequence, sq_contains);
    PROTOCOL(Py_mp_length, mapping, mp_length); PROTOCOL(Py_mp_subscript, mapping, mp_subscript);
    PROTOCOL(Py_mp_ass_subscript, mapping, mp_ass_subscript);
#undef PROTOCOL
    case Py_nb_index: return t->tp_as_number ? (void *)t->tp_as_number->nb_index : NULL;
    default: error(PyExc_SystemError, "unknown C type slot"); return NULL;
    }
}
static const char *attribute_name(PyObject *name) {
    Py_ssize_t n; const char *s = PyUnicode_AsUTF8AndSize(name, &n);
    if (s && memchr(s, 0, (size_t)n)) { error(PyExc_AttributeError, "attribute name contains NUL"); return NULL; }
    return s;
}
static PyObject *get_member(PyObject *o, PyMemberDef *m) {
    char *p = (char *)o + m->offset;
    switch (m->type) {
#define INTEGER(kind, ctype, make) case kind: { ctype value; memcpy(&value, p, sizeof(value)); return make(value); }
    INTEGER(Py_T_INT, int, PyLong_FromLong); INTEGER(Py_T_LONG, long, PyLong_FromLong);
    INTEGER(Py_T_LONGLONG, long long, PyLong_FromLongLong); INTEGER(Py_T_PYSSIZET, Py_ssize_t, PyLong_FromSsize_t);
    INTEGER(Py_T_DOUBLE, double, PyFloat_FromDouble); INTEGER(Py_T_BOOL, char, PyBool_FromLong);
#undef INTEGER
    case Py_T_OBJECT: case Py_T_OBJECT_EX: {
        PyObject *value; memcpy(&value, p, sizeof(value));
        if (!value && m->type == Py_T_OBJECT_EX) { error(PyExc_AttributeError, "uninitialized object member"); return NULL; }
        return Py_NewRef(value ? value : Py_None);
    }
    default: error(PyExc_NotImplementedError, "unsupported C member kind"); return NULL;
    }
}
static int set_member(PyObject *o, PyMemberDef *m, PyObject *value) {
    if (m->flags & Py_READONLY) return error(PyExc_AttributeError, "member is read-only");
    char *p = (char *)o + m->offset;
    if (m->type == Py_T_OBJECT || m->type == Py_T_OBJECT_EX) {
        PyObject *old; memcpy(&old, p, sizeof(old));
        if (!old && !value && m->type == Py_T_OBJECT_EX) return error(PyExc_AttributeError, "uninitialized object member");
        Py_XINCREF(value); memcpy(p, &value, sizeof(value)); Py_XDECREF(old); return 0;
    }
    if (!value) return error(PyExc_TypeError, "cannot delete a numeric member");
    switch (m->type) {
    case Py_T_INT: { long long v = PyLong_AsLongLong(value); if (PyErr_Occurred()) return -1;
        if (v < INT_MIN || v > INT_MAX) return error(PyExc_OverflowError, "integer does not fit C int");
        int n = (int)v; memcpy(p, &n, sizeof(n)); return 0; }
#define NUMBER(kind, ctype, convert) case kind: { ctype v = convert(value); if (PyErr_Occurred()) return -1; memcpy(p, &v, sizeof(v)); return 0; }
    NUMBER(Py_T_LONG, long, PyLong_AsLong); NUMBER(Py_T_LONGLONG, long long, PyLong_AsLongLong);
    NUMBER(Py_T_PYSSIZET, Py_ssize_t, PyLong_AsSsize_t); NUMBER(Py_T_DOUBLE, double, PyFloat_AsDouble);
#undef NUMBER
    case Py_T_BOOL: { if (!PyBool_Check(value)) return error(PyExc_TypeError, "boolean member requires bool");
        char v = value == Py_True; memcpy(p, &v, sizeof(v)); return 0; }
    default: return error(PyExc_NotImplementedError, "unsupported C member kind");
    }
}
PyObject *PyObject_GenericGetAttr(PyObject *o, PyObject *name) {
    const char *text = attribute_name(name); if (!text || !o) return NULL;
    if (PyType_Check(o)) {
        PyTypeObject *t = (PyTypeObject *)o;
        if (!strcmp(text, "__name__")) { const char *last = strrchr(t->tp_name, '.'); return PyUnicode_FromString(last ? last + 1 : t->tp_name); }
        if (!strcmp(text, "__doc__")) {
            PyObject *doc = t->tp_dict ? PyDict_GetItemString(t->tp_dict, text) : NULL;
            return doc ? Py_NewRef(doc) : t->tp_doc ? PyUnicode_FromString(t->tp_doc) : Py_NewRef(Py_None);
        }
        for (; t; t = t->tp_base) if (t->tp_dict) { PyObject *v = PyDict_GetItemString(t->tp_dict, text); if (v) return Py_NewRef(v); }
    } else for (PyTypeObject *t = Py_TYPE(o); t; t = t->tp_base) {
        for (PyGetSetDef *g = t->tp_getset; g && g->name; g++) if (!strcmp(g->name, text)) {
            if (!g->get) { error(PyExc_AttributeError, "attribute is not readable"); return NULL; }
            return g->get(o, g->closure);
        }
        for (PyMemberDef *m = t->tp_members; m && m->name; m++) if (!strcmp(m->name, text)) return get_member(o, m);
        for (PyMethodDef *m = t->tp_methods; m && m->ml_name; m++) if (!strcmp(m->ml_name, text)) return PyCFunction_New(m, o);
        PyObject *v = PyDict_GetItemString(t->tp_dict, text); if (v) return Py_NewRef(v);
    }
    error(PyExc_AttributeError, "object has no such attribute"); return NULL;
}
int PyObject_GenericSetAttr(PyObject *o, PyObject *name, PyObject *value) {
    const char *text = attribute_name(name); if (!text || !o) return -1;
    if (PyType_Check(o)) {
        PyTypeObject *t = (PyTypeObject *)o;
        if (!(t->tp_flags & Py_TPFLAGS_HEAPTYPE) || (t->tp_flags & Py_TPFLAGS_IMMUTABLETYPE)) return error(PyExc_TypeError, "type attributes are immutable");
        if (!strcmp(text, "__index__") || !strcmp(text, "__bool__") || !strcmp(text, "__len__") || !strcmp(text, "__getitem__") || !strcmp(text, "__setitem__") || !strcmp(text, "__delitem__") || !strcmp(text, "__contains__") || !strcmp(text, "__iter__") || !strcmp(text, "__next__") || !strcmp(text, "__eq__") || !strcmp(text, "__ne__") || !strcmp(text, "__lt__") || !strcmp(text, "__le__") || !strcmp(text, "__gt__") || !strcmp(text, "__ge__") || !strcmp(text, "__hash__") || !strcmp(text, "__repr__") || !strcmp(text, "__str__")) return error(PyExc_NotImplementedError, "changing protocol slots through class attributes is unsupported");
        if (!t->_pyib_state || !value) return error(PyExc_NotImplementedError, "class attribute deletion is not supported");
        for (PyTypeObject *base = t; base && base->_pyib_state; base = base->tp_base) {
            for (PyMethodDef *m = base->tp_methods; m && m->ml_name; m++) if (!strcmp(text, m->ml_name)) return error(PyExc_NotImplementedError, "replacing C descriptors is not supported");
            for (PyMemberDef *m = base->tp_members; m && m->name; m++) if (!strcmp(text, m->name)) return error(PyExc_NotImplementedError, "replacing C descriptors is not supported");
            for (PyGetSetDef *g = base->tp_getset; g && g->name; g++) if (!strcmp(text, g->name)) return error(PyExc_NotImplementedError, "replacing C descriptors is not supported");
        }
        return PyDict_SetItemString(t->tp_dict, text, value);
    }
    for (PyTypeObject *t = Py_TYPE(o); t; t = t->tp_base) {
        for (PyGetSetDef *g = t->tp_getset; g && g->name; g++) if (!strcmp(g->name, text)) {
            if (!g->set) return error(PyExc_AttributeError, "attribute is read-only");
            int status = g->set(o, value, g->closure);
            if (status < 0 && !PyErr_Occurred()) return error(PyExc_SystemError, "property setter failed without an exception");
            return status;
        }
        for (PyMemberDef *m = t->tp_members; m && m->name; m++) if (!strcmp(m->name, text)) return set_member(o, m, value);
    }
    return error(PyExc_AttributeError, "object has no writable attribute");
}
