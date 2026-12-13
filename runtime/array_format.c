/* Printing a float64 array the way numpy prints one.
 *
 * Split out from the array machinery because it is the part that is hard to be
 * right about and easy to test alone: it takes a buffer of doubles and returns
 * bytes, so it needs no array table, no tag, and no compiled program to
 * exercise. `tests/fuzz_numpy_repr.py` drives it against numpy
 * directly. It joins RUNTIME_SOURCES in build.rs when `arrays.c` does; nothing
 * calls it yet.
 *
 * WHY THIS IS NOT `pyib_format_number`. Everywhere else pyib renders a double
 * as CPython's `repr` does -- the shortest decimal that reads back as the same
 * value. numpy does not: it caps at `precision=8` and trims, so
 * `print(np.array([0.1 + 0.2]))` is `[0.3]` where `print(0.1 + 0.2)` is
 * `0.30000000000000004`. Both are correct for their own library, and a
 * differential test sees the difference immediately, so the two formatters stay
 * separate.
 *
 * WHY IT IS A WHOLE-ARRAY PASS. numpy picks one notation, one precision and one
 * column width for every element, not per element. `[1, 2.5]` prints
 * `[1.  2.5]` -- the `1.` is padded so the points line up. That is why this
 * runs in two passes and why every width below is a max over the array.
 *
 * The rules are numpy's `_core/arrayprint.py`, transcribed and then checked
 * against numpy over 30,028 arrays including random bit patterns. DESIGN.md's
 * *Arrays* section records what the corpus corrected. `tests/numpy_support/
 * repr_model.py` is the same algorithm in Python and is the readable copy.
 */

#include <math.h>
#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

/* Which buffer `format_shaped` was handed. Deliberately the same numbers as
 * `PYIB_DTYPE_*` in arrays.h, and spelled separately so this file keeps
 * compiling and being checked on its own. A `_Static_assert` ties them together
 * once arrays.h is included by the build. */
#define PYIB_FMT_F64 0
#define PYIB_FMT_I64 1
#define PYIB_FMT_BOOL 2
/* Half values arrive widened to doubles after the strided gather. */
#define PYIB_FMT_F16 3
/* float32 values likewise arrive widened (exactly) to doubles. */
#define PYIB_FMT_F32 5

/* Which precision a float column's shortest digits are measured against: the
 * double itself, or the narrower type it was widened from. */
enum { NARROW_NONE = 0, NARROW_HALF = 1, NARROW_SINGLE = 2 };
static int narrow_of(int32_t dtype) {
    return dtype == PYIB_FMT_F16 ? NARROW_HALF : dtype == PYIB_FMT_F32 ? NARROW_SINGLE : NARROW_NONE;
}

/* numpy's defaults. */
#define PYIB_NP_PRECISION 8
#define PYIB_NP_LINE_WIDTH 75
/* Above this many elements numpy stops printing the array and prints a summary
 * of it instead: the first three and the last three of every axis long enough
 * to need it, with `...` standing for the rest. The threshold is on the *total*
 * size, and the edge count is per axis -- so a 2x1000 summarises its columns
 * and keeps both rows, and a 1000x3 summarises its rows and keeps all three
 * columns. */
#define PYIB_NP_SUMMARY_THRESHOLD 1000
#define PYIB_NP_EDGE_ITEMS 3
/* The most elements a summary can show: both axes summarised, six each. */
#define PYIB_NP_MAX_SHOWN (2 * PYIB_NP_EDGE_ITEMS * 2 * PYIB_NP_EDGE_ITEMS)

/* Positional notation is only chosen when every magnitude is under 1e8, so a
 * cell is at most `-99999999.99999999`; exponential is at most
 * `-1.23456789e-308`. 32 covers both with room to spare. */
#define PYIB_CELL_MAX 32

static bool is_finite_double(double v) { return !isnan(v) && !isinf(v); }

/* The exponent `printf` wrote, from the byte after the `e`. Its own parse
 * rather than `atoi` so the sign handling is visible and no locale is
 * consulted; `printf` guarantees a sign and at least two digits. */
static int parse_exponent(const char *text) {
    bool negative = *text == '-';
    if (*text == '+' || *text == '-') {
        text++;
    }
    int value = 0;
    while (*text >= '0' && *text <= '9') {
        value = value * 10 + (*text - '0');
        text++;
    }
    return negative ? -value : value;
}

static const char *non_finite_text(double v) {
    if (isnan(v)) {
        return "nan";
    }
    return v > 0 ? "inf" : "-inf";
}

/* Drop trailing zeros, keeping the decimal point -- numpy's `trim='.'`. Every
 * caller formats with an explicit precision first, so a point is always
 * present and the integer digits cannot be eaten. */
static size_t trim_zeros(char *text, size_t len) {
    while (len > 0 && text[len - 1] == '0') {
        len--;
    }
    text[len] = '\0';
    return len;
}

/* Whether decimal text reads back as `value` in the narrow type. float32
 * uses strtof, which rounds the decimal once and correctly; going through a
 * double first could round twice. */
static bool narrow_roundtrips(int narrow, const char *text, double value) {
    if (narrow == NARROW_SINGLE) return strtof(text, NULL) == (float)value;
    return (_Float16)strtod(text, NULL) == (_Float16)value;
}

/* At powers of two the narrow rounding interval is asymmetric. If libc's
 * nearest short decimal misses it, an adjacent decimal can still round-trip
 * (0.015625 needs 0.01563 rather than the ties-even 0.01562 as a half). */
int pyib_array_format_narrow(char *out, size_t cap, double value, int precision, bool exponential,
                             int narrow) {
    int written = snprintf(out, cap, exponential ? "%.*e" : "%.*f", precision, value);
    if (!isfinite(value) || narrow_roundtrips(narrow, out, value)) return written;
    double nearest = strtod(out, NULL);
    int exponent = exponential ? parse_exponent(strchr(out, 'e') + 1) : 0;
    /* Half decimal exponents are small. Scale directly rather than calling
     * pow, whose indirect call in LLVM 22's arm64 bitcode JIT failed for
     * this integer-derived exponent. The direct scaling needs only a few steps. */
    int power = exponent - precision;
    double step = 1.0;
    while (power > 0) { step *= 10.0; power--; }
    while (power < 0) { step /= 10.0; power++; }
    char trial[64];
    for (int direction = -1; direction <= 1; direction += 2) {
        snprintf(trial, sizeof trial, exponential ? "%.*e" : "%.*f", precision, nearest + direction * step);
        if (narrow_roundtrips(narrow, trial, value))
            return snprintf(out, cap, "%s", trial);
    }
    return written;
}

int pyib_array_format_half(char *out, size_t cap, double value, int precision, bool exponential) {
    return pyib_array_format_narrow(out, cap, value, precision, exponential, NARROW_HALF);
}

/* How many decimals this value keeps after the trim, capped at the precision.
 *
 * numpy asks dragon4 for the shortest digit string that reads back as `v` and
 * then caps it. Formatting at the cap and stripping the zeros the value did not
 * need reaches the same answer, because a double never needs fewer digits than
 * its shortest unique form -- which is what makes this two `snprintf` calls
 * rather than a digit search like `pyib_format_number`'s.
 */
static int decimals_needed(double v, bool exponential, int narrow) {
    char buffer[PYIB_CELL_MAX * 2];
    if (narrow) {
        for (int precision = 0; precision <= PYIB_NP_PRECISION; precision++) {
            pyib_array_format_narrow(buffer, sizeof buffer, v, precision, exponential, narrow);
            if (narrow_roundtrips(narrow, buffer, v)) return precision;
        }
    }
    snprintf(buffer, sizeof buffer, exponential ? "%.*e" : "%.*f",
             PYIB_NP_PRECISION, v);

    char *mantissa_end = strchr(buffer, 'e');
    size_t len = mantissa_end ? (size_t)(mantissa_end - buffer) : strlen(buffer);
    buffer[len] = '\0';
    len = trim_zeros(buffer, len);

    const char *point = strchr(buffer, '.');
    return point ? (int)(len - (size_t)(point - buffer) - 1) : 0;
}

/* Exponential notation when the largest magnitude is big, the smallest is
 * small, or the two are far enough apart that one positional format cannot show
 * both. Zeros and non-finites do not vote -- which is why `[0.001, 2.0]` goes
 * exponential on the ratio while `[0.0001]` alone stays positional. */
static bool use_exponent(const double *values, size_t count, int narrow) {
    double largest = 0.0;
    double smallest = 0.0;
    bool seen = false;
    for (size_t i = 0; i < count; i++) {
        double magnitude = fabs(values[i]);
        if (!is_finite_double(values[i]) || magnitude == 0.0) {
            continue;
        }
        if (!seen || magnitude > largest) {
            largest = magnitude;
        }
        if (!seen || magnitude < smallest) {
            smallest = magnitude;
        }
        seen = true;
    }
    if (!seen) {
        return false;
    }
    /* numpy's cutoff is 10**min(8, finfo(dtype).precision): 1e3 for half,
     * 1e6 for float32, 1e8 for float64. */
    if (narrow == NARROW_SINGLE) {
        /* numpy compares a float32 array's extremes in float32: 1e-4 becomes
         * float32(1e-4), so a stored 1e-4 is not below it, and the ratio is a
         * float32 division. */
        float high = (float)largest, low = (float)smallest;
        return high >= 1e6f || low < 1e-4f || high / low > 1000.0f;
    }
    double cutoff = narrow == NARROW_HALF ? 1e3 : 1e8;
    return largest >= cutoff || smallest < 1e-4 || largest / smallest > 1000.0;
}

/* One output cell per element, all the same width, right-aligned. */
typedef struct {
    char text[PYIB_CELL_MAX];
} Cell;

static void build_exponential(const double *values, size_t count, Cell *cells,
                              size_t *width_out, int narrow) {
    int precision = 0;
    for (size_t i = 0; i < count; i++) {
        if (!is_finite_double(values[i])) {
            continue;
        }
        int needed = decimals_needed(values[i], true, narrow);
        if (needed > precision) {
            precision = needed;
        }
    }

    /* The exponent column is as wide as the widest exponent present and never
     * narrower than two digits, so `[1e-5, 1e-200]` prints `1.e-005` beside
     * `1.e-200`. That needs its own pass, before any cell can be written. */
    int exponent_width = 2;
    for (size_t i = 0; i < count; i++) {
        if (!is_finite_double(values[i])) {
            continue;
        }
        char buffer[PYIB_CELL_MAX * 2];
        if (narrow) pyib_array_format_narrow(buffer, sizeof buffer, values[i], precision, true, narrow);
        else snprintf(buffer, sizeof buffer, "%.*e", precision, values[i]);
        const char *marker = strchr(buffer, 'e');
        int exponent = marker ? parse_exponent(marker + 1) : 0;
        int digits = 1;
        for (int magnitude = exponent < 0 ? -exponent : exponent; magnitude >= 10;
             magnitude /= 10) {
            digits++;
        }
        if (digits > exponent_width) {
            exponent_width = digits;
        }
    }
    /* A double's exponent never passes three digits, and the clamp says so to
     * the *compiler* as well as to the reader: without it the `%0*d` below has
     * a width `gcc` must assume could be `INT_MAX`, and it warns that the cell
     * may be truncated. The check is free and the bound is real. */
    if (exponent_width > 3) {
        exponent_width = 3;
    }

    size_t width = 0;
    for (size_t i = 0; i < count; i++) {
        Cell *cell = &cells[i];
        if (!is_finite_double(values[i])) {
            snprintf(cell->text, sizeof cell->text, "%s", non_finite_text(values[i]));
        } else {
            /* Narrower than the cell, deliberately: the mantissa goes into one
             * *with* an exponent behind it, and a source that could fill the
             * cell on its own is a truncation the compiler is right to warn
             * about. It cannot overflow -- `%.*e` at precision 8 is at most
             * `-1.23456789e-308`, sixteen bytes -- and the mantissa left after
             * the split at `e` is shorter still. */
            char buffer[PYIB_CELL_MAX - 8];
            if (narrow) pyib_array_format_narrow(buffer, sizeof buffer, values[i], precision, true, narrow);
            else snprintf(buffer, sizeof buffer, "%.*e", precision, values[i]);
            char *marker = strchr(buffer, 'e');
            int exponent = marker ? parse_exponent(marker + 1) : 0;
            if (marker) {
                *marker = '\0';
            }
            /* trim='.' keeps the point even with nothing behind it: `1.e+20`. */
            const char *point = strchr(buffer, '.');
            /* Clamped for the same reason `exponent_width` is: a double's
             * exponent stops at 308, and saying so bounds what the compiler
             * has to assume this can write. */
            int magnitude = exponent < 0 ? -exponent : exponent;
            if (magnitude > 999) {
                magnitude = 999;
            }
            snprintf(cell->text, sizeof cell->text, "%s%se%c%0*d", buffer,
                     point ? "" : ".", exponent < 0 ? '-' : '+', exponent_width,
                     magnitude);
        }
        size_t len = strlen(cell->text);
        if (len > width) {
            width = len;
        }
    }

    /* Right-align every cell in the shared column. Positional mode pads as it
     * builds, because its padding splits around the point; here the cell is
     * atomic, so the alignment is a pass of its own. */
    for (size_t i = 0; i < count; i++) {
        char padded[PYIB_CELL_MAX];
        snprintf(padded, sizeof padded, "%*s", (int)width, cells[i].text);
        memcpy(cells[i].text, padded, sizeof padded);
    }
    *width_out = width;
}

static void build_positional(const double *values, size_t count, Cell *cells,
                             size_t *width_out, int narrow) {
    /* Split each number at its point so the columns size separately. The head
     * carries the sign, so one negative anywhere widens every element. */
    size_t head_width = 0;
    size_t tail_width = 0;
    for (size_t i = 0; i < count; i++) {
        Cell *cell = &cells[i];
        if (!is_finite_double(values[i])) {
            cell->text[0] = '\0';
            continue;
        }
        /* Cell-width for the reason the exponential path gives: this ends up
         * copied into a `Cell`, and positional notation is only chosen when
         * every magnitude is under 1e8, so `%.8f` is at most
         * `-99999999.99999999` -- eighteen bytes. */
        char buffer[PYIB_CELL_MAX];
        int written = narrow ? pyib_array_format_narrow(buffer, sizeof buffer, values[i],
                                                        decimals_needed(values[i], false, narrow), false, narrow) :
                             snprintf(buffer, sizeof buffer, "%.*f", PYIB_NP_PRECISION, values[i]);
        if (strchr(buffer, '.')) trim_zeros(buffer, (size_t)written);
        else strcat(buffer, ".");
        const char *point = strchr(buffer, '.');
        size_t head = (size_t)(point - buffer);
        size_t tail = strlen(point + 1);
        if (head > head_width) {
            head_width = head;
        }
        if (tail > tail_width) {
            tail_width = tail;
        }
        snprintf(cell->text, sizeof cell->text, "%s", buffer);
    }

    size_t width = head_width + 1 + tail_width;
    for (size_t i = 0; i < count; i++) {
        if (!is_finite_double(values[i])) {
            size_t len = strlen(non_finite_text(values[i]));
            if (len > width) {
                width = len;
            }
        }
    }

    /* Second pass: pad each number to the shared columns, then right-align the
     * whole cell. A non-finite has no point, so it is only right-aligned. */
    for (size_t i = 0; i < count; i++) {
        Cell *cell = &cells[i];
        char padded[PYIB_CELL_MAX];
        if (!is_finite_double(values[i])) {
            snprintf(padded, sizeof padded, "%*s", (int)width,
                     non_finite_text(values[i]));
        } else {
            char *point = strchr(cell->text, '.');
            *point = '\0';
            snprintf(padded, sizeof padded, "%*s.%-*s", (int)head_width, cell->text,
                     (int)tail_width, point + 1);
        }
        snprintf(cell->text, sizeof cell->text, "%*s", (int)width, padded);
    }
    *width_out = width;
}


/* ------------------------------------------------------- integers and bools */

/* An integer column is the simple case: no notation to choose and no point to
 * align, so the width is the widest cell and everything is right-justified.
 * The sign rides in the width, which is why `[-1 22]` needs no space of its
 * own while `[  1  22 333]` does. */
static void build_integer(const int64_t *values, size_t count, Cell *cells,
                          size_t *width_out) {
    size_t width = 0;
    for (size_t i = 0; i < count; i++) {
        snprintf(cells[i].text, sizeof cells[i].text, "%lld", (long long)values[i]);
        size_t len = strlen(cells[i].text);
        if (len > width) {
            width = len;
        }
    }
    for (size_t i = 0; i < count; i++) {
        char padded[PYIB_CELL_MAX];
        snprintf(padded, sizeof padded, "%*s", (int)width, cells[i].text);
        memcpy(cells[i].text, padded, sizeof padded);
    }
    *width_out = width;
}

/* A bool array is a column of five, whatever it holds: `[ True False]`, and
 * `[ True]` for one element too. The width is `len("False")` rather than the
 * widest word actually present -- an all-True array still pads -- which is
 * numpy's `BoolFormat` and is checked against it. */
static void build_boolean(const uint8_t *values, size_t count, Cell *cells,
                          size_t *width_out) {
    const size_t width = 5;
    for (size_t i = 0; i < count; i++) {
        snprintf(cells[i].text, sizeof cells[i].text, "%*s", (int)width,
                 values[i] ? "True" : "False");
    }
    *width_out = width;
}

/* ------------------------------------------------------------- emission */

/* The output cursor. `put` writes a byte if it fits and counts it either way,
 * so the return is the length the caller would need -- `snprintf`'s contract,
 * which is what lets a caller size the buffer with a first call. */
typedef struct {
    char *out;
    size_t cap;
    size_t written;
    size_t line_len;
} Emitter;

static void put(Emitter *e, char ch) {
    if (e->written + 1 < e->cap) {
        e->out[e->written] = ch;
    }
    e->written++;
    e->line_len++;
}

static void put_text(Emitter *e, const char *text) {
    for (const char *p = text; *p; p++) {
        put(e, *p);
    }
}

/* Greedy fill at `PYIB_NP_LINE_WIDTH`, reserving the column the closing bracket
 * will take, with continuation lines indented to `indent` and the column
 * padding dropped from a line that ends in it.
 *
 * `indent` is 1 for a 1-D array, whose continuations line up under the opening
 * bracket, and 2 for a row of a 2-D one, which has two brackets above it. */
static void emit_row(Emitter *e, const Cell *cells, size_t count, size_t indent) {
    put(e, '[');
    for (size_t i = 0; i < count; i++) {
        size_t cell_len = strlen(cells[i].text);
        size_t piece = i == 0 ? cell_len : cell_len + 1;
        if (i > 0 && e->line_len + piece > PYIB_NP_LINE_WIDTH - 1) {
            /* The column padding is dropped from a line that ends in it. Counted
             * off the *cell* rather than read back out of the buffer, because
             * this function also runs with `cap == 0` to size the output, and a
             * strip that inspected written bytes would then not happen -- so the
             * size pass would return one more than the fill pass writes, which
             * is a trailing NUL in whatever the caller prints. */
            size_t trailing = 0;
            const char *previous = cells[i - 1].text;
            size_t previous_len = strlen(previous);
            while (trailing < previous_len && previous[previous_len - 1 - trailing] == ' ') {
                trailing++;
            }
            e->written -= trailing;
            put(e, '\n');
            e->line_len = 0;
            for (size_t j = 0; j < indent; j++) {
                put(e, ' ');
            }
        } else if (i > 0) {
            put(e, ' ');
        }
        put_text(e, cells[i].text);
    }
    put(e, ']');
}

/* `rows` x `columns` of cells, or `columns == 0` for a flat one. A 2-D array is
 * its rows one per line, each indented under the outer bracket.
 *
 * `row_gap_after` is where a summarised 2-D array's `...` line goes -- after
 * that many rows -- or negative when every row is shown. A summarised *column*
 * needs nothing here: its `...` is a cell like any other, so the greedy wrap
 * treats it as one element, which is what numpy does. */
static size_t emit_cells(const Cell *cells, int64_t rows, int64_t columns, char *out,
                         size_t cap, int64_t row_gap_after) {
    Emitter e = {out, cap, 0, 0};
    if (columns == 0) {
        emit_row(&e, cells, (size_t)rows, 1);
    } else {
        put(&e, '[');
        for (int64_t row = 0; row < rows; row++) {
            if (row > 0) {
                put(&e, '\n');
                e.line_len = 0;
                put(&e, ' ');
            }
            if (row == row_gap_after) {
                put_text(&e, "...\n ");
                e.line_len = 1;
            }
            emit_row(&e, cells + row * columns, (size_t)columns, 2);
        }
        put(&e, ']');
    }
    if (cap > 0) {
        out[e.written < cap ? e.written : cap - 1] = '\0';
    }
    return e.written;
}

/* ---------------------------------------------------------------- entries */

/* Bytes of scratch the formatters need for `count` elements. The caller owns
 * that buffer, so this file allocates nothing. */
size_t pyib_array_format_scratch(size_t count) {
    /* One more than the elements, for the `...` a summary inserts. */
    return (count + 1) * sizeof(Cell);
}

/* The real index of the `shown`-th position along an axis of `length`.
 *
 * Identity unless the axis is summarised, and then the first three positions
 * are the first three indices and the last three are the last three. */
static int64_t axis_index(int64_t shown, int64_t length, bool summarised) {
    if (!summarised) {
        return shown;
    }
    return shown < PYIB_NP_EDGE_ITEMS ? shown
                                      : length - (2 * PYIB_NP_EDGE_ITEMS - shown);
}

/* Render `count` doubles, laid out `rows` x `columns`, as `str(np.array(...))`
 * would. `columns == 0` is a flat array. Writes at most `cap` bytes including
 * the NUL and returns the length the full text needs.
 *
 * The cells are built over the *whole* array before any of them is emitted,
 * which is the point: notation, precision and width are shared, so a 2-D array
 * aligns down its columns as well as across its rows.
 */
static size_t format_shaped(int32_t dtype, const void *values, int64_t rows,
                            int64_t columns, void *scratch, char *out, size_t cap) {
    size_t count = (size_t)(columns == 0 ? rows : rows * columns);
    if (count == 0) {
        if (cap > 0) {
            snprintf(out, cap, "[]");
        }
        return 2;
    }

    /* Above the threshold, only the corners are printed -- and only the corners
     * are *measured*, which is the part that would be wrong if the gather were
     * skipped: the shared notation, precision and width come from the elements
     * that appear, so `np.arange(1200)` is four columns wide because 1199 is,
     * not six because 999999 might have been. numpy decides it the same way,
     * from the summarised data. */
    int64_t row_len = columns == 0 ? (int64_t)count : rows;
    bool summarise = count > PYIB_NP_SUMMARY_THRESHOLD;
    bool summarise_rows = summarise && row_len > 2 * PYIB_NP_EDGE_ITEMS;
    bool summarise_columns = summarise && columns > 2 * PYIB_NP_EDGE_ITEMS;
    int64_t shown_rows = summarise_rows ? 2 * PYIB_NP_EDGE_ITEMS : row_len;
    int64_t shown_columns = summarise_columns ? 2 * PYIB_NP_EDGE_ITEMS : columns;

    /* Bounded by construction: an axis is either summarised to six or short
     * enough not to need it, so the most this holds is six by six. */
    unsigned char picked[PYIB_NP_MAX_SHOWN * sizeof(double)];
    size_t item = dtype == PYIB_FMT_BOOL ? 1 : sizeof(double);
    if (summarise_rows || summarise_columns) {
        size_t taken = 0;
        for (int64_t row = 0; row < shown_rows; row++) {
            int64_t source_row = axis_index(row, row_len, summarise_rows);
            int64_t wide = columns == 0 ? 1 : shown_columns;
            for (int64_t column = 0; column < wide; column++) {
                int64_t source = columns == 0
                                     ? source_row
                                     : source_row * columns
                                           + axis_index(column, columns, summarise_columns);
                memcpy(picked + taken * item, (const unsigned char *)values + (size_t)source * item,
                       item);
                taken++;
            }
        }
        values = picked;
        count = taken;
    }

    Cell *cells = (Cell *)scratch;
    size_t width = 0;
    switch (dtype) {
    case PYIB_FMT_I64:
        build_integer((const int64_t *)values, count, cells, &width);
        break;
    case PYIB_FMT_BOOL:
        build_boolean((const uint8_t *)values, count, cells, &width);
        break;
    default:
        if (use_exponent((const double *)values, count, narrow_of(dtype))) {
            build_exponential((const double *)values, count, cells, &width, narrow_of(dtype));
        } else {
            build_positional((const double *)values, count, cells, &width, narrow_of(dtype));
        }
        break;
    }

    /* The gap along a row is an ordinary cell holding `...`, unpadded: numpy
     * does not widen it to the column width, and the wrap counts it as one
     * element. Inserted after the cells are built, so it takes no part in the
     * width. Walked backwards because the rows shift right as it goes. */
    int64_t emitted_columns = columns == 0 ? 0 : shown_columns;
    if (summarise_columns) {
        for (int64_t row = shown_rows - 1; row >= 0; row--) {
            const Cell *from = cells + row * shown_columns;
            Cell *to = cells + row * (shown_columns + 1);
            memmove(to, from, (size_t)shown_columns * sizeof(Cell));
            memmove(to + PYIB_NP_EDGE_ITEMS + 1, to + PYIB_NP_EDGE_ITEMS,
                    (size_t)(shown_columns - PYIB_NP_EDGE_ITEMS) * sizeof(Cell));
            snprintf(to[PYIB_NP_EDGE_ITEMS].text, sizeof to[PYIB_NP_EDGE_ITEMS].text, "...");
        }
        emitted_columns = shown_columns + 1;
    } else if (columns == 0 && summarise_rows) {
        memmove(cells + PYIB_NP_EDGE_ITEMS + 1, cells + PYIB_NP_EDGE_ITEMS,
                (size_t)PYIB_NP_EDGE_ITEMS * sizeof(Cell));
        snprintf(cells[PYIB_NP_EDGE_ITEMS].text, sizeof cells[PYIB_NP_EDGE_ITEMS].text, "...");
        shown_rows = 2 * PYIB_NP_EDGE_ITEMS + 1;
    }

    /* A 2-D array's row gap is a line of its own; a flat one has no rows to
     * separate, and its gap is already a cell. */
    int64_t row_gap = (columns != 0 && summarise_rows) ? PYIB_NP_EDGE_ITEMS : -1;
    return emit_cells(cells, shown_rows, emitted_columns, out, cap, row_gap);
}

size_t pyib_array_format_shaped(int32_t dtype, const void *values, int64_t rows,
                                int64_t columns, void *scratch, char *out, size_t cap) {
    return format_shaped(dtype, values, rows, columns, scratch, out, cap);
}

size_t pyib_array_format_f64(const double *values, size_t count, void *scratch,
                             char *out, size_t cap) {
    return format_shaped(PYIB_FMT_F64, values, (int64_t)count, 0, scratch, out, cap);
}

size_t pyib_array_format_i64(const int64_t *values, size_t count, void *scratch,
                             char *out, size_t cap) {
    return format_shaped(PYIB_FMT_I64, values, (int64_t)count, 0, scratch, out, cap);
}

size_t pyib_array_format_bool(const uint8_t *values, size_t count, void *scratch,
                              char *out, size_t cap) {
    return format_shaped(PYIB_FMT_BOOL, values, (int64_t)count, 0, scratch, out, cap);
}

/* Rank-independent rendering, sharing the existing cell builders and row
 * wrapping. Only visible corner cells vote on width/precision in summaries. */
typedef struct {
    int32_t ndim, dtype;
    const int64_t *shape;
    int64_t strides[64];
    bool summary;
    const void *source;
    unsigned char *picked;
    size_t item, taken;
    Cell *cells;
    size_t cursor;
} NdFormat;
static int64_t shown_extent(const NdFormat *p, int32_t axis) {
    return p->summary && p->shape[axis] > 6 ? 6 : p->shape[axis];
}
static void pick_nd(NdFormat *p, int32_t axis, int64_t offset) {
    if (axis == p->ndim) {
        memcpy(p->picked + p->taken++ * p->item, (const unsigned char *)p->source + (size_t)offset * p->item, p->item);
        return;
    }
    int64_t shown = shown_extent(p, axis);
    for (int64_t i = 0; i < shown; i++) {
        int64_t at = shown < p->shape[axis] && i >= 3 ? p->shape[axis] - 6 + i : i;
        pick_nd(p, axis + 1, offset + at * p->strides[axis]);
    }
}
static void render_nd(Emitter *e, NdFormat *p, int32_t axis) {
    int64_t shown = shown_extent(p, axis);
    bool abbreviated = shown < p->shape[axis];
    if (axis == p->ndim - 1) {
        if (!abbreviated) {
            emit_row(e, p->cells + p->cursor, (size_t)shown, (size_t)axis + 1);
            p->cursor += (size_t)shown;
        } else {
            Cell row[7];
            memcpy(row, p->cells + p->cursor, 3 * sizeof(Cell));
            strcpy(row[3].text, "...");
            memcpy(row + 4, p->cells + p->cursor + 3, 3 * sizeof(Cell));
            p->cursor += 6;
            emit_row(e, row, 7, (size_t)axis + 1);
        }
        return;
    }
    put(e, '[');
    int64_t entries = shown + (abbreviated ? 1 : 0);
    for (int64_t i = 0; i < entries; i++) {
        if (i) {
            for (int32_t line = 0; line < p->ndim - axis - 1; line++) put(e, '\n');
            e->line_len = 0;
            for (int32_t indent = 0; indent <= axis; indent++) put(e, ' ');
        }
        if (abbreviated && i == 3) put_text(e, "...");
        else render_nd(e, p, axis + 1);
    }
    put(e, ']');
}
size_t pyib_array_format_ndim(int32_t dtype, const void *values, int32_t ndim, const int64_t *shape,
                             char *out, size_t cap) {
    NdFormat p = {.ndim = ndim, .dtype = dtype, .shape = shape, .source = values,
                  .item = dtype == PYIB_FMT_BOOL ? 1 : 8};
    int64_t count = 1;
    for (int32_t axis = ndim - 1; axis >= 0; axis--) {
        p.strides[axis] = count;
        count *= shape[axis];
    }
    if (!count) { if (cap) snprintf(out, cap, "[]"); return 2; }
    p.summary = count > PYIB_NP_SUMMARY_THRESHOLD;
    size_t shown = 1;
    for (int32_t axis = 0; axis < ndim; axis++) shown *= (size_t)shown_extent(&p, axis);
    p.picked = malloc(shown * p.item);
    p.cells = malloc(shown * sizeof(Cell));
    if (!p.picked || !p.cells) { fprintf(stderr, "pyib: array: out of memory while printing\n"); exit(1); }
    pick_nd(&p, 0, 0);
    size_t width = 0;
    if (dtype == PYIB_FMT_BOOL) build_boolean(p.picked, shown, p.cells, &width);
    else if (dtype == PYIB_FMT_I64) build_integer((const int64_t *)p.picked, shown, p.cells, &width);
    else if (use_exponent((const double *)p.picked, shown, narrow_of(dtype)))
        build_exponential((const double *)p.picked, shown, p.cells, &width, narrow_of(dtype));
    else build_positional((const double *)p.picked, shown, p.cells, &width, narrow_of(dtype));
    Emitter emitter = {.out = out, .cap = cap};
    render_nd(&emitter, &p, 0);
    if (cap) out[emitter.written < cap ? emitter.written : cap - 1] = 0;
    free(p.picked); free(p.cells);
    return emitter.written;
}

/* ------------------------------------------------------------------ repr */

/* `repr(a)` for an array of one or more dimensions, without the `array(` and
 * `)` around it: the `lst` numpy's `_array_repr_implementation` wraps.
 *
 * A transcription of numpy's `_formatArray` with `separator=", "`, a hanging
 * indent of `len("array(") + 1` and a line width of 75 less the `)` suffix --
 * kept apart from `render_nd`, which is `str()` and has its own corpus behind
 * it, rather than threading a separator through that and risking the str
 * output. The cells are the same: `pick_nd` gathers what a summary shows and
 * the `build_*` functions pad them to one width, in the order numpy's
 * recursion visits them (the leading three, then the trailing three). Cells
 * never hold a newline, so `_extendLine_pretty` is `_extendLine` here. */
typedef struct {
    char *p;
    size_t n, cap;
} ReprText;

static void repr_add(ReprText *s, const char *text, size_t n) {
    if (s->n + n + 1 > s->cap) {
        size_t cap = s->cap ? s->cap : 64;
        while (s->n + n + 1 > cap) cap *= 2;
        char *grown = realloc(s->p, cap);
        if (!grown) { fprintf(stderr, "pyib: array: out of memory while printing\n"); exit(1); }
        s->p = grown;
        s->cap = cap;
    }
    memcpy(s->p + s->n, text, n);
    s->n += n;
    s->p[s->n] = 0;
}
static void repr_addz(ReprText *s, const char *text) { repr_add(s, text, strlen(text)); }
static void repr_spaces(ReprText *s, size_t n) {
    for (size_t i = 0; i < n; i++) repr_add(s, " ", 1);
}

/* numpy's `_extendLine`: wrap before `word` when it would pass `width`, unless
 * the line holds nothing but its indent, where wrapping would not help. */
static void repr_extend(ReprText *s, ReprText *line, const char *word, size_t width, size_t indent) {
    bool wrap = line->n + strlen(word) > width && line->n > indent;
    if (wrap) {
        size_t n = line->n;
        while (n > 0 && line->p[n - 1] == ' ') n--;
        repr_add(s, line->p, n);
        repr_add(s, "\n", 1);
        line->n = 0;
        repr_spaces(line, indent);
    }
    repr_addz(line, word);
}

static ReprText repr_recurse(NdFormat *p, int32_t axis, size_t hang, size_t width) {
    ReprText s = {0};
    if (axis == p->ndim) {
        repr_addz(&s, p->cells[p->cursor++].text);
        return s;
    }
    size_t next_hang = hang + 1, next_width = width - 1;
    int64_t length = p->shape[axis];
    bool summary = p->summary && length > 2 * PYIB_NP_EDGE_ITEMS;
    int64_t leading = summary ? PYIB_NP_EDGE_ITEMS : 0;
    int64_t trailing = summary ? PYIB_NP_EDGE_ITEMS : length;
    if (p->ndim - axis == 1) {
        /* The separator stripped is ",", as wide as the "]" it is measured
         * against, so the element width is one short of the line's. */
        size_t elem_width = width - 1;
        ReprText line = {0};
        repr_spaces(&line, hang);
        for (int64_t i = 0; i < leading + (summary ? 1 : 0) + trailing; i++) {
            bool last = i == leading + (summary ? 1 : 0) + trailing - 1;
            if (summary && i == leading) {
                repr_extend(&s, &line, "...", elem_width, hang);
            } else {
                ReprText word = repr_recurse(p, axis + 1, next_hang, next_width);
                repr_extend(&s, &line, word.p, elem_width, hang);
                free(word.p);
            }
            if (!last) repr_add(&line, ", ", 2);
        }
        repr_add(&s, line.p, line.n);
        free(line.p);
    } else {
        int32_t newlines = p->ndim - axis - 1;
        int64_t entries = leading + (summary ? 1 : 0) + trailing;
        for (int64_t i = 0; i < entries; i++) {
            repr_spaces(&s, hang);
            if (summary && i == leading) {
                repr_addz(&s, "...");
            } else {
                ReprText nested = repr_recurse(p, axis + 1, next_hang, next_width);
                repr_add(&s, nested.p, nested.n);
                free(nested.p);
            }
            if (i != entries - 1) {
                repr_add(&s, ",", 1);
                for (int32_t line = 0; line < newlines; line++) repr_add(&s, "\n", 1);
            }
        }
    }
    /* Drop the hanging indent the first line was built with, and bracket. */
    ReprText out = {0};
    repr_add(&out, "[", 1);
    repr_add(&out, s.p + hang, s.n - hang);
    repr_add(&out, "]", 1);
    free(s.p);
    return out;
}

size_t pyib_array_format_repr(int32_t dtype, const void *values, int32_t ndim, const int64_t *shape,
                              size_t prefix_len, char *out, size_t cap) {
    NdFormat p = {.ndim = ndim, .dtype = dtype, .shape = shape, .source = values,
                  .item = dtype == PYIB_FMT_BOOL ? 1 : 8};
    int64_t count = 1;
    for (int32_t axis = ndim - 1; axis >= 0; axis--) {
        p.strides[axis] = count;
        count *= shape[axis];
    }
    if (!count) { if (cap) snprintf(out, cap, "[]"); return 2; }
    p.summary = count > PYIB_NP_SUMMARY_THRESHOLD;
    size_t shown = 1;
    for (int32_t axis = 0; axis < ndim; axis++) shown *= (size_t)shown_extent(&p, axis);
    p.picked = malloc(shown * p.item);
    p.cells = malloc(shown * sizeof(Cell));
    if (!p.picked || !p.cells) { fprintf(stderr, "pyib: array: out of memory while printing\n"); exit(1); }
    pick_nd(&p, 0, 0);
    size_t width = 0;
    if (dtype == PYIB_FMT_BOOL) build_boolean(p.picked, shown, p.cells, &width);
    else if (dtype == PYIB_FMT_I64) build_integer((const int64_t *)p.picked, shown, p.cells, &width);
    else if (use_exponent((const double *)p.picked, shown, narrow_of(dtype)))
        build_exponential((const double *)p.picked, shown, p.cells, &width, narrow_of(dtype));
    else build_positional((const double *)p.picked, shown, p.cells, &width, narrow_of(dtype));
    /* numpy's linewidth, less the one-character ")" suffix; the hanging
     * indent skips the "[" and the "array(" before it. */
    ReprText text = repr_recurse(&p, 0, prefix_len + 1, PYIB_NP_LINE_WIDTH - 1);
    free(p.picked); free(p.cells);
    if (cap) snprintf(out, cap, "%s", text.p);
    size_t needed = text.n;
    free(text.p);
    return needed;
}
