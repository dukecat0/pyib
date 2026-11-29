/* Native dtype objects and scalar classes share immutable dtype metadata.
 * Their payloads are not heap handles: aliases, parameters and containers can
 * carry them without another allocation/collector table. The flag distinguishes
 * callable scalar classes from non-callable dtype instances. */
#include "pyib_rt.h"
#include <math.h>
#include <stdio.h>
#include <string.h>

typedef struct { const char *name; char kind, letter; int32_t size, number; } Dtype;
static const Dtype dtypes[] = {
    {"float64", 'f', 'd', 8, 12},
    {"int64", 'i', sizeof(long) == 8 ? 'l' : 'q', 8, sizeof(long) == 8 ? 7 : 9},
    {"bool", 'b', '?', 1, 0},
    {"float16", 'f', 'e', 2, 23},
    {"int8", 'i', 'b', 1, 1},
    {"float32", 'f', 'f', 4, 11},
};
static int32_t dtype_value(double value) {
    if (!isfinite(value) || value < 0 || value > PYIB_NUMPY_TYPE_FLAG + PYIB_DTYPE_F32 || trunc(value) != value)
        pyib_array_trap("numpy: invalid dtype object");
    int32_t code = (int32_t)value & ~PYIB_NUMPY_TYPE_FLAG;
    if (code > PYIB_DTYPE_F32) pyib_array_trap("numpy: invalid dtype object");
    return code;
}
static char native_order(void) {
    uint16_t value = 1;
    return *(const uint8_t *)&value ? '<' : '>';
}
static int32_t parse_name(const char *name) {
    char order = 0;
    if (*name == '=' || *name == '<' || *name == '>' || *name == '|') order = *name++;
    int32_t code = -1;
    if (!strcmp(name,"float") || !strcmp(name,"float64") || !strcmp(name,"double") || !strcmp(name,"f8") || !strcmp(name,"d")) code = PYIB_DTYPE_F64;
    if (!strcmp(name,"int") || !strcmp(name,"int64") || !strcmp(name,"i8") || !strcmp(name,"q") || (sizeof(long)==8 && !strcmp(name,"l"))) code = PYIB_DTYPE_I64;
    if (!strcmp(name,"bool") || !strcmp(name,"bool_") || !strcmp(name,"?") || !strcmp(name,"b1")) code = PYIB_DTYPE_BOOL;
    if (!strcmp(name,"float16") || !strcmp(name,"half") || !strcmp(name,"f2") || !strcmp(name,"e")) code = PYIB_DTYPE_F16;
    if (!strcmp(name,"int8") || !strcmp(name,"byte") || !strcmp(name,"i1") || !strcmp(name,"b")) code = PYIB_DTYPE_I8;
    if (!strcmp(name,"float32") || !strcmp(name,"single") || !strcmp(name,"f4") || !strcmp(name,"f")) code = PYIB_DTYPE_F32;
    if (code >= 0 && dtypes[code].size > 1 && order && order != '=' && order != native_order()) return -1;
    return code;
}
int32_t pyib_numpy_dtype_code(double value, int32_t tag, int32_t fallback) {
    if (tag == PYIB_TAG_NONE) return fallback;
    if (tag == PYIB_TAG_NUMPY_DTYPE) return dtype_value(value);
    if (tag == PYIB_TAG_STRING) {
        int32_t code = parse_name(pyib_str_buffer(value));
        if (code >= 0) return code;
        pyib_array_trap("numpy: unsupported dtype name or byte order");
    }
    /* Python's own scalar types, as NumPy maps them: bool, int64, float64. */
    if (tag == PYIB_TAG_CLASS) {
        int32_t type = (int32_t)value;
        if (type == PYIB_TYPE_BOOL) return PYIB_DTYPE_BOOL;
        if (type == PYIB_TYPE_INT) return PYIB_DTYPE_I64;
        if (type == PYIB_TYPE_FLOAT) return PYIB_DTYPE_F64;
    }
    pyib_array_trap("numpy: dtype needs a dtype object, scalar class, or supported name");
    return -1;
}
double pyib_numpy_dtype(double value, int32_t tag) {
    return (double)pyib_numpy_dtype_code(value, tag, PYIB_DTYPE_F64);
}
double pyib_numpy_scalar_construct(double type, double value, int32_t tag) {
    int32_t code = dtype_value(type);
    if (!((int32_t)type & PYIB_NUMPY_TYPE_FLAG)) pyib_array_trap("numpy: dtype objects are not callable; use dtype.type");
    if (tag == PYIB_TAG_ARRAY && !pyib_array_is_scalar(value) && pyib_array_dtype(value) == code) return value;
    if (tag == PYIB_TAG_STRING) {
        if (code == PYIB_DTYPE_BOOL) value = pyib_str_length(value) != 0;
        else {
            double parsed;
            bool integer = code == PYIB_DTYPE_I8 || code == PYIB_DTYPE_I64;
            if (!pyib_str_parse_number(value, integer, &parsed)) pyib_array_trap("numpy: invalid numeric scalar string");
            value = parsed;
        }
        tag = PYIB_TAG_FLOAT;
    }
    double result = pyib_numpy_array(value, tag, (double)code, PYIB_TAG_NUMPY_DTYPE);
    if (pyib_array_ndim(result) == 0) {
        double scalar = pyib_array_scalar_copy(result);
        pyib_array_release(result);
        return scalar;
    }
    return result;
}
bool pyib_numpy_dtype_equal(double lhs, int32_t lhs_tag, double rhs, int32_t rhs_tag) {
    if (lhs_tag != PYIB_TAG_NUMPY_DTYPE) return pyib_numpy_dtype_equal(rhs, rhs_tag, lhs, lhs_tag);
    int32_t left = dtype_value(lhs);
    if (rhs_tag == PYIB_TAG_NUMPY_DTYPE) return left == dtype_value(rhs);
    if (rhs_tag == PYIB_TAG_STRING && !((int32_t)lhs & PYIB_NUMPY_TYPE_FLAG)) return left == parse_name(pyib_str_buffer(rhs));
    return false;
}
int32_t pyib_numpy_dtype_text(double value, bool repr, char *out, int32_t cap) {
    const char *name = dtypes[dtype_value(value)].name;
    if ((int32_t)value & PYIB_NUMPY_TYPE_FLAG) return snprintf(out, (size_t)cap, "<class 'numpy.%s'>", name);
    return snprintf(out, (size_t)cap, repr ? "dtype('%s')" : "%s", name);
}
double pyib_numpy_dtype_attribute(double value, const char *name, int32_t *tag) {
    int32_t code = dtype_value(value);
    const Dtype *dtype = &dtypes[code];
    bool type = ((int32_t)value & PYIB_NUMPY_TYPE_FLAG) != 0;
    *tag = PYIB_TAG_STRING;
    if (type) {
        const char *text = !strcmp(name,"__name__") ? dtype->name : !strcmp(name,"__module__") ? "numpy" : NULL;
        if (!text) pyib_array_trap("numpy: unsupported scalar class attribute");
        return pyib_str_new(text, (int32_t)strlen(text));
    }
    if (!strcmp(name,"type")) { *tag = PYIB_TAG_NUMPY_DTYPE; return code + PYIB_NUMPY_TYPE_FLAG; }
    if (!strcmp(name,"itemsize") || !strcmp(name,"alignment")) { *tag = PYIB_TAG_INT; return dtype->size; }
    if (!strcmp(name,"num")) { *tag = PYIB_TAG_INT; return dtype->number; }
    if (!strcmp(name,"isnative")) { *tag = PYIB_TAG_BOOL; return 1; }
    if (!strcmp(name,"hasobject")) { *tag = PYIB_TAG_BOOL; return 0; }
    char text[32];
    if (!strcmp(name,"name")) snprintf(text, sizeof text, "%s", dtype->name);
    else if (!strcmp(name,"kind")) snprintf(text, sizeof text, "%c", dtype->kind);
    else if (!strcmp(name,"char")) snprintf(text, sizeof text, "%c", dtype->letter);
    else if (!strcmp(name,"byteorder")) snprintf(text, sizeof text, "%c", dtype->size == 1 ? '|' : '=');
    else if (!strcmp(name,"str")) snprintf(text, sizeof text, "%c%c%d", dtype->size == 1 ? '|' : native_order(), dtype->kind, dtype->size);
    else pyib_array_trap("numpy: unsupported dtype attribute");
    return pyib_str_new(text, (int32_t)strlen(text));
}
