/* Reporting an internal invariant violation.
 *
 * Kept in its own translation unit so the message strings and stdio do not get
 * pulled into a program that never traps -- with the bitcode link the optimiser
 * strips per function, so this survives only if something can actually reach it.
 */

#include "pyib_rt.h"

#include <stdio.h>
#include <stdlib.h>

PYIB_COLD void pyib_trap_stack_overflow(const char *unit, int32_t slot,
                                        int32_t capacity) {
    /* Whose bug this is, again: the frame is sized from the code object's
     * `co_stacksize`, so reaching here means the emitter pushed deeper than the
     * bytecode says it can -- an opcode modelled with the wrong net effect on
     * the stack. Before the frames were sized per unit there were 1024 slots to
     * absorb that, and the store simply landed past the alloca: a list literal
     * of 3033 strings came back as a report about Unicode case tables. */
    fprintf(stderr,
            "pyib: internal error: operand stack of %s overflowed -- "
            "push to slot %d of a %d-slot frame\n"
            "this is a bug in pyib, not in the program it compiled\n",
            unit, slot, capacity);
    exit(1);
}

PYIB_COLD void pyib_trap_stack_underflow(const char *unit, int32_t slot,
                                         int32_t capacity) {
    /* The mirror image, and the one that has actually cost time. A generator's
     * entry block zeroed `sp` the way every unit does -- correct for a frame
     * that dies with the call, wrong for one that is saved and resumed -- so
     * the loop's `FOR_ITER` popped a stack it had already emptied. `sp` went to
     * -1 and the next push wrote *below* the buffer, into another generator's
     * locals, because on the heap a frame's neighbour belongs to somebody else.
     * Two days of bisecting source shapes; the trigger was never semantic. */
    fprintf(stderr,
            "pyib: internal error: operand stack of %s underflowed -- "
            "pop from slot %d of a %d-slot frame\n"
            "this is a bug in pyib, not in the program it compiled\n",
            unit, slot, capacity);
    exit(1);
}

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

PYIB_COLD void pyib_trap_math(const char *what) {
    /* Not a compiler bug, unlike its neighbours above: a program asked `math`
     * for something it cannot answer -- a factorial of a negative number, or
     * one whose result stopped being exact. Worded for the person who wrote the
     * program, since it is their call site that has to change. */
    fprintf(stderr, "pyib: math domain error: %s\n", what);
    exit(1);
}
