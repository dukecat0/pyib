/* Reporting an internal invariant violation.
 *
 * Kept in its own translation unit so the message strings and stdio do not get
 * pulled into a program that never traps -- with the bitcode link the optimiser
 * strips per function, so this survives only if something can actually reach it.
 */

#include "pyib_rt.h"

#include <stdio.h>
#include <stdlib.h>

PYIB_COLD void pyib_trap_bad_id(const char *kind, int32_t id, int32_t live) {
    /* Deliberately blunt about whose bug this is. Every other failure a
     * compiled program can report is the program's -- an IndexError, a bad
     * conversion. This one is not reachable by any Python source: an id only
     * becomes a table index after the emitter has committed to the value's tag,
     * so getting here means the tag was wrong, which is a miscompile. Saying so
     * saves the user looking for it in their own code. */
    fprintf(stderr,
            "pyib: internal error: %s id %d is out of range (%d live)\n"
            "this is a bug in pyib, not in the program it compiled\n",
            kind, id, live);
    exit(1);
}
