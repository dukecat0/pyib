/* Pure Unicode classification shared by native and C-domain representation. */
#include "pyib_rt.h"
#include "case_tables.h"

bool pyib_code_point_printable(uint32_t cp) {
    int32_t low = 0, high = PYIB_PRINTABLE_RANGES;
    while (low < high) {
        int32_t middle = low + (high - low) / 2;
        if (cp < pyib_printable_start[middle]) high = middle;
        else if (cp > pyib_printable_end[middle]) low = middle + 1;
        else return true;
    }
    return false;
}
