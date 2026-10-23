/* Compile twice with distinct ISA flags; no runtime production dependency. */
#include "bridge.h"
#include "x86simdsort-static-incl.h"
#ifndef SORT_XSS_NAME
#error Set SORT_XSS_NAME when compiling this translation unit
#endif
extern "C" void SORT_XSS_NAME(double *values, size_t n) {
    x86simdsortStatic::qsort(values, n, false);
}
