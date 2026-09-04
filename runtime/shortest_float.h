/* The shortest decimal that reads back as a given double.
 *
 * Split out from `runtime/strings.c` because it is one self-contained
 * algorithm over 128-bit integers with a 10 KB generated table behind it,
 * and because `pyib_format_number` is about *layout* -- which of CPython's two
 * shapes the digits go into -- while this is about which digits they are.
 */

#ifndef PYIB_SHORTEST_FLOAT_H
#define PYIB_SHORTEST_FLOAT_H

#include <stdint.h>

/* The significant digits of the shortest decimal that reads back as `value`,
 * written to `digits` as ASCII, and where the decimal point falls relative to
 * their start written to `decpt`. Returns how many digits there are, at most
 * 17, so `digits` needs 17 bytes and gets no terminator.
 *
 * `decpt` is in the convention `emit_fixed` and `emit_exponential` take: 0.25
 * is digits "25" and decpt 0, 250.0 is digits "25" and decpt 3. The sign is the
 * caller's to write -- this reads `value`'s magnitude and ignores its sign bit.
 *
 * `value` must be finite. Zero has no interval to search and returns a single
 * `0` digit at decpt 1, which `emit_fixed` lays out as `0.0` -- and as `-0.0`
 * for negative zero, whose sign the caller reads with `signbit` rather than a
 * comparison. */
int32_t pyib_shortest_float_digits(double value, char *digits, int32_t *decpt);

#endif /* PYIB_SHORTEST_FLOAT_H */
