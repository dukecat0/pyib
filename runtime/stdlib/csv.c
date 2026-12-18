/* Reading and writing CSV -- the parsing half of `csv`.
 *
 * In C rather than in emitted LLVM for the reason `pyib_str_split` and
 * `pyib_str_join` are: it is a byte scan that builds rows in the list tables,
 * and writing a quote-state machine as builder calls would be a great deal of
 * code that could only be tested by running a compiled program.
 *
 * What it implements is RFC 4180 as CPython's `excel` dialect reads it, which
 * differs from the RFC in the places real files do:
 *
 *   * a record ends at LF, CRLF or a bare CR;
 *   * a quoted field may contain the delimiter, a newline, and a doubled quote
 *     standing for one;
 *   * a quote *inside* an unquoted field is an ordinary character, so `a"b`
 *     parses as `a"b` rather than being an error;
 *   * a blank line is a row with no fields, not a row with one empty field --
 *     which is the one rule that surprises people, and is what CPython does;
 *   * a trailing newline ends the last record rather than starting an empty one.
 *
 * The writing half is `pyib_csv_format_row`, which is the same rules run
 * backwards: quote when the field contains anything that would not survive the
 * round trip, and double any quote inside it.
 */

#include "pyib_rt.h"

#include <stdio.h>
#include <stdlib.h>
#include <string.h>

/* Where one parse is putting its output, and the field it is building.
 *
 * The field buffer grows by doubling and is reused across fields: a CSV of a
 * million cells would otherwise be a million allocations, and the buffer's high
 * water mark is one row's widest field rather than the file. */
typedef struct {
    double rows;
    double row;
    char *field;
    int32_t field_len;
    int32_t field_cap;
} PyibCsvOut;

static void csv_field_push(PyibCsvOut *out, char byte) {
    if (out->field_len == out->field_cap) {
        int32_t capacity = out->field_cap ? out->field_cap * 2 : 64;
        char *grown = (char *)realloc(out->field, (size_t)capacity);
        if (grown == NULL) {
            fprintf(stderr, "pyib: out of memory parsing CSV\n");
            exit(1);
        }
        out->field = grown;
        out->field_cap = capacity;
    }
    out->field[out->field_len++] = byte;
}

/* End the current field and append it to the row being built. */
static void csv_field_end(PyibCsvOut *out) {
    /* An empty field may never have touched the buffer, and `memcpy` from NULL
     * is undefined even for zero bytes. */
    double text = pyib_str_new(out->field_len > 0 ? out->field : "", out->field_len);
    pyib_list_append(out->row, text, PYIB_TAG_STRING);
    out->field_len = 0;
}

/* End the current record and start the next. */
static void csv_row_end(PyibCsvOut *out) {
    pyib_list_append(out->rows, out->row, PYIB_TAG_LIST);
    out->row = pyib_list_new();
}

/* The parser proper: one pass, two states (inside quotes or not).
 *
 * `pending` is the whole of the blank-line rule, and it is worth naming
 * carefully: it means *a field is owed when this record ends*. A delimiter sets
 * it because there is always a field after a comma -- `"a,"` is two fields, the
 * second empty. A newline with nothing owed is a blank line, which CPython
 * reads as a row of no fields rather than a row of one empty one. Trying to
 * answer that from the field buffer's length instead gets `",\n"` wrong.
 *
 * `quote` and `delim` are passed rather than assumed. They are what a dialect
 * would set, and carrying them costs nothing. */
static double csv_parse_bytes(const char *data, int32_t length, int32_t delim, int32_t quote) {
    PyibCsvOut out;
    out.rows = pyib_list_new();
    out.row = pyib_list_new();
    out.field = NULL;
    out.field_len = 0;
    out.field_cap = 0;

    int in_quotes = 0;
    int pending = 0;
    /* Whether the current field has taken any character yet.
     *
     * This is what makes a quote *inside* an unquoted field an ordinary
     * character: `a"b` is the three characters, not the start of a quoted
     * region that swallows the rest of the line. Only a quote at the very start
     * of a field opens one, which is the excel dialect's rule and the reason
     * real files with stray quotes in them read back sanely. */
    int field_started = 0;

    for (int32_t i = 0; i < length; i++) {
        char byte = data[i];
        if (in_quotes) {
            if (byte == (char)quote) {
                /* A doubled quote is one literal quote; a lone one closes the
                 * field. Looking ahead is what tells them apart. */
                if (i + 1 < length && data[i + 1] == (char)quote) {
                    csv_field_push(&out, byte);
                    i++;
                } else {
                    in_quotes = 0;
                }
            } else {
                csv_field_push(&out, byte);
            }
            continue;
        }

        if (byte == (char)quote && !field_started) {
            in_quotes = 1;
            pending = 1;
            field_started = 1;
            continue;
        }
        if (byte == (char)delim) {
            csv_field_end(&out);
            pending = 1;
            field_started = 0;
            continue;
        }
        if (byte == '\n' || byte == '\r') {
            /* CRLF is one terminator, not two. */
            if (byte == '\r' && i + 1 < length && data[i + 1] == '\n') {
                i++;
            }
            if (pending) {
                csv_field_end(&out);
            }
            csv_row_end(&out);
            pending = 0;
            field_started = 0;
            continue;
        }
        csv_field_push(&out, byte);
        pending = 1;
        field_started = 1;
    }

    /* Whatever is left is a final record without a terminator. A file ending in
     * a newline has nothing owed and gets no phantom empty row. An unterminated
     * quoted field is closed here rather than reported: CPython raises
     * `csv.Error`, and pyib has no catchable exception to raise. */
    if (pending || in_quotes) {
        csv_field_end(&out);
        csv_row_end(&out);
    }

    free(out.field);
    return out.rows;
}

/* `csv.reader(f)` where `f` is a file: the whole contents in one string. */
double pyib_csv_parse(double text_id, int32_t delim, int32_t quote) {
    return csv_parse_bytes(pyib_str_buffer(text_id), pyib_str_length(text_id), delim, quote);
}

/* `csv.reader(xs)` where `xs` is a sequence of strings.
 *
 * CPython feeds the reader one element at a time and each is a chunk of input,
 * so a quoted field may span elements. Joining with a newline reproduces that
 * exactly -- and any terminator an element already carries is dropped first, so
 * lines read from a file (which keep theirs) do not gain a blank row each.
 */
double pyib_csv_parse_lines(double list_id, int32_t delim, int32_t quote) {
    int32_t list = pyib_list_index(list_id);
    int32_t count = pyib_list_lengths[list];

    int32_t total = 0;
    for (int32_t i = 0; i < count; i++) {
        if (pyib_list_tag_ptrs[list][i] != PYIB_TAG_STRING) {
            fprintf(stderr, "pyib: csv.reader() needs strings, but item %d is not one\n", i);
            exit(1);
        }
        total += pyib_str_length(pyib_list_value_ptrs[list][i]) + 1;
    }

    char *joined = (char *)malloc((size_t)(total > 0 ? total : 1));
    if (joined == NULL) {
        fprintf(stderr, "pyib: out of memory reading CSV\n");
        exit(1);
    }
    int32_t at = 0;
    for (int32_t i = 0; i < count; i++) {
        double text_id = pyib_list_value_ptrs[list][i];
        int32_t length = pyib_str_length(text_id);
        const char *bytes = pyib_str_buffer(text_id);
        /* Drop a terminator the element already carries, so it is not doubled
         * by the one added below. */
        if (length > 0 && bytes[length - 1] == '\n') {
            length--;
        }
        if (length > 0 && bytes[length - 1] == '\r') {
            length--;
        }
        memcpy(joined + at, bytes, (size_t)length);
        at += length;
        joined[at++] = '\n';
    }

    double rows = csv_parse_bytes(joined, at, delim, quote);
    free(joined);
    return rows;
}

/* ------------------------------------------------------------- writing */

/* One writer: where it writes, and -- for a `DictWriter` -- the field order.
 *
 * A table because a writer is two things (a file and a dialect, or a file and a
 * field list) and a value's payload is one number. The payload indexes this;
 * the alternative was making the payload the file id and giving `DictWriter`
 * nowhere to keep its fieldnames.
 *
 * Rows are never reclaimed, for the same reason open files are not: a program
 * makes a handful of writers, not a million. */
typedef struct {
    double file;
    double fieldnames;
    int has_fieldnames;
} PyibCsvWriter;

static PyibCsvWriter *pyib_csv_writers = NULL;
static int32_t pyib_next_csv_writer_id = 0;
static int32_t pyib_csv_writer_capacity = 0;

static double csv_writer_new(double file_id, double fieldnames, int has_fieldnames) {
    if (pyib_next_csv_writer_id >= pyib_csv_writer_capacity) {
        int32_t capacity = pyib_csv_writer_capacity ? pyib_csv_writer_capacity * 2 : 4;
        PyibCsvWriter *grown =
            (PyibCsvWriter *)realloc(pyib_csv_writers, (size_t)capacity * sizeof(PyibCsvWriter));
        if (grown == NULL) {
            fprintf(stderr, "pyib: out of memory making a csv writer\n");
            exit(1);
        }
        pyib_csv_writers = grown;
        pyib_csv_writer_capacity = capacity;
    }
    int32_t id = pyib_next_csv_writer_id;
    pyib_csv_writers[id].file = file_id;
    pyib_csv_writers[id].fieldnames = fieldnames;
    pyib_csv_writers[id].has_fieldnames = has_fieldnames;
    pyib_next_csv_writer_id = id + 1;
    return (double)(uint32_t)id;
}

double pyib_csv_writer_new(double file_id) {
    return csv_writer_new(file_id, 0, 0);
}

double pyib_csv_dictwriter_new(double file_id, double fieldnames) {
    return csv_writer_new(file_id, fieldnames, 1);
}

static PyibCsvWriter *csv_writer_at(double writer_id) {
    int32_t index =
        pyib_id_index_checked(writer_id, "csv writer", pyib_next_csv_writer_id, NULL);
    return &pyib_csv_writers[index];
}

/* One field's text. Everything that is not already a string goes through
 * `str()`, which is what `writerow` does -- except `None`, which CPython writes
 * as the empty string rather than as "None". */
static double csv_field_text(double value, int32_t tag) {
    if (tag == PYIB_TAG_STRING) {
        return value;
    }
    if (tag == PYIB_TAG_NONE) {
        return pyib_str_new("", 0);
    }
    return pyib_str_of(value, tag);
}

/* Whether a field has to be quoted under QUOTE_MINIMAL.
 *
 * The delimiter, the quote character and either newline are what would not
 * survive the round trip unquoted. `only_empty` covers the case that is not
 * about the field's contents at all: a row of one empty field would be written
 * as a blank line, which reads back as a row of *no* fields, so CPython writes
 * `""` instead. */
static int csv_needs_quotes(const char *data, int32_t length, int32_t delim, int32_t quote,
                            int only_empty) {
    if (only_empty) {
        return 1;
    }
    for (int32_t i = 0; i < length; i++) {
        if (data[i] == (char)delim || data[i] == (char)quote || data[i] == '\n'
            || data[i] == '\r') {
            return 1;
        }
    }
    return 0;
}

/* Format one row and write it, terminator included.
 *
 * `\r\n` rather than `\n`: that is the `excel` dialect's lineterminator, and it
 * is what CPython puts on the stream. The file was opened in binary mode, so
 * nothing translates it on the way out -- which is the same thing `newline=''`
 * buys a CPython program. */
static void csv_write_fields(double file_id, const double *values, const int32_t *tags,
                             int32_t count, int32_t delim, int32_t quote) {
    PyibCsvOut out;
    out.rows = 0;
    out.row = 0;
    out.field = NULL;
    out.field_len = 0;
    out.field_cap = 0;

    for (int32_t i = 0; i < count; i++) {
        if (i > 0) {
            csv_field_push(&out, (char)delim);
        }
        double text_id = csv_field_text(values[i], tags[i]);
        const char *data = pyib_str_buffer(text_id);
        int32_t length = pyib_str_length(text_id);
        int only_empty = count == 1 && length == 0;
        if (csv_needs_quotes(data, length, delim, quote, only_empty)) {
            csv_field_push(&out, (char)quote);
            for (int32_t at = 0; at < length; at++) {
                if (data[at] == (char)quote) {
                    csv_field_push(&out, (char)quote);
                }
                csv_field_push(&out, data[at]);
            }
            csv_field_push(&out, (char)quote);
        } else {
            for (int32_t at = 0; at < length; at++) {
                csv_field_push(&out, data[at]);
            }
        }
    }
    csv_field_push(&out, '\r');
    csv_field_push(&out, '\n');

    double line = pyib_str_new(out.field, out.field_len);
    free(out.field);
    pyib_file_write(file_id, line);
}

/* `writer.writerow(row)`. */
void pyib_csv_write_row(double writer_id, double row_id, int32_t delim, int32_t quote) {
    PyibCsvWriter *writer = csv_writer_at(writer_id);
    int32_t row = pyib_list_index(row_id);
    csv_write_fields(writer->file, pyib_list_value_ptrs[row], pyib_list_tag_ptrs[row],
                     pyib_list_lengths[row], delim, quote);
}

/* `writer.writerows(rows)`. */
void pyib_csv_write_rows(double writer_id, double rows_id, int32_t delim, int32_t quote) {
    int32_t rows = pyib_list_index(rows_id);
    int32_t count = pyib_list_lengths[rows];
    for (int32_t i = 0; i < count; i++) {
        if (pyib_list_tag_ptrs[rows][i] != PYIB_TAG_LIST
            && pyib_list_tag_ptrs[rows][i] != PYIB_TAG_TUPLE) {
            fprintf(stderr, "pyib: writerows() needs a sequence of rows, but item %d is not one\n",
                    i);
            exit(1);
        }
        pyib_csv_write_row(writer_id, pyib_list_value_ptrs[rows][i], delim, quote);
    }
}

/* `DictWriter.writeheader()`: the field names, in the order they were given. */
void pyib_csv_write_header(double writer_id, int32_t delim, int32_t quote) {
    PyibCsvWriter *writer = csv_writer_at(writer_id);
    if (!writer->has_fieldnames) {
        fprintf(stderr, "pyib: writeheader() needs a DictWriter\n");
        exit(1);
    }
    pyib_csv_write_row(writer_id, writer->fieldnames, delim, quote);
}

/* `DictWriter.writerow(mapping)`: the values in fieldname order.
 *
 * A key the mapping does not carry is written as the empty string, which is
 * `restval`'s default. CPython raises ValueError for a key the *fieldnames* do
 * not carry; pyib has no catchable exception, so it says so and exits rather
 * than dropping the value silently. */
void pyib_csv_write_dict(double writer_id, double dict_id, int32_t delim, int32_t quote) {
    PyibCsvWriter *writer = csv_writer_at(writer_id);
    if (!writer->has_fieldnames) {
        fprintf(stderr, "pyib: this writer takes a sequence, not a mapping\n");
        exit(1);
    }
    int32_t fields = pyib_list_index(writer->fieldnames);
    int32_t count = pyib_list_lengths[fields];
    int32_t dict = pyib_dict_index(dict_id);

    if (pyib_dict_lengths[dict] > count) {
        fprintf(stderr, "pyib: this row has keys the DictWriter's fieldnames do not\n");
        exit(1);
    }

    double *values = (double *)malloc((size_t)(count > 0 ? count : 1) * sizeof(double));
    int32_t *tags = (int32_t *)malloc((size_t)(count > 0 ? count : 1) * sizeof(int32_t));
    if (values == NULL || tags == NULL) {
        fprintf(stderr, "pyib: out of memory writing a csv row\n");
        exit(1);
    }
    for (int32_t i = 0; i < count; i++) {
        double key = pyib_list_value_ptrs[fields][i];
        int32_t at = pyib_dict_find(dict_id, key, pyib_list_tag_ptrs[fields][i]);
        if (at < 0) {
            values[i] = pyib_str_new("", 0);
            tags[i] = PYIB_TAG_STRING;
            continue;
        }
        values[i] = pyib_dict_values[dict][at];
        tags[i] = pyib_dict_value_tags[dict][at];
    }
    csv_write_fields(writer->file, values, tags, count, delim, quote);
    free(values);
    free(tags);
}

/* `csv.DictReader(...)`: the parsed rows as a list of dicts.
 *
 * The first row is the field names and is consumed rather than yielded. A short
 * row leaves the remaining keys mapping to `None`, which is `restval`'s default.
 *
 * Values past the last field name are dropped, and that is the one place this
 * knowingly differs from CPython: there they are collected under the `restkey`
 * key, which defaults to `None`, and a `None` dict key is a shape pyib's dict
 * hashing does not model. A ragged row longer than its header is rare enough,
 * and visible enough in the output, that dropping the tail beats refusing every
 * DictReader in the language. */
double pyib_csv_rows_to_dicts(double rows_id) {
    int32_t rows = pyib_list_index(rows_id);
    int32_t count = pyib_list_lengths[rows];
    double out = pyib_list_new();
    if (count == 0) {
        return out;
    }

    double header_id = pyib_list_value_ptrs[rows][0];
    int32_t header = pyib_list_index(header_id);
    int32_t fields = pyib_list_lengths[header];

    for (int32_t i = 1; i < count; i++) {
        double row_id = pyib_list_value_ptrs[rows][i];
        int32_t row = pyib_list_index(row_id);
        int32_t width = pyib_list_lengths[row];
        /* A blank line inside a CSV is a row of no fields, and CPython's
         * DictReader skips those rather than yielding a dict of empties. */
        if (width == 0) {
            continue;
        }
        double mapping = pyib_dict_new();
        for (int32_t f = 0; f < fields; f++) {
            double key = pyib_list_value_ptrs[header][f];
            if (f < width) {
                pyib_dict_store(mapping, key, PYIB_TAG_STRING, pyib_list_value_ptrs[row][f],
                                pyib_list_tag_ptrs[row][f]);
            } else {
                pyib_dict_store(mapping, key, PYIB_TAG_STRING, 0, PYIB_TAG_NONE);
            }
        }
        pyib_list_append(out, mapping, PYIB_TAG_DICT);
    }
    return out;
}
