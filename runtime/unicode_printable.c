/* Pure Unicode classification shared by native and C-domain representation. */
#include "pyib_rt.h"
#include "case_tables.h"

bool pyib_code_point_printable(uint32_t cp) {
    return (pyib_unicode_flags(cp) & PYIB_UF_PRINTABLE) != 0;
}
