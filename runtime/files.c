/* Files open for writing.
 *
 * The read side does not need this file at all: `Path.open()` slurps the whole
 * file and hands back its *contents*, so a read file is a string id and no
 * descriptor outlives the call. Writing cannot work that way -- the bytes have
 * to go somewhere as they are produced -- so a writable file is the one value
 * in pyib backed by a live OS resource.
 *
 * It is a table like every other: the payload of a `PYIB_TAG_WFILE` value is an
 * index into `pyib_write_files`, and the checked accessor turns it back into a
 * row. Ids are not recycled and rows carry no generation, for the same reason
 * the exception table's do not -- a closed file's row stays closed, and there is
 * no allocation pressure to reclaim it from. A program opens a handful of files,
 * not a million.
 *
 * No buffering of our own. `fwrite` goes straight to stdio, whose buffer is
 * flushed when the stream is closed and, for a stream still open, when the
 * process exits normally -- so a program that forgets to `close()` still gets
 * its bytes, which is what CPython does too.
 */

#include "pyib_rt.h"

#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>

FILE **pyib_write_files = NULL;
int32_t pyib_next_write_file_id = 0;
int32_t pyib_write_file_capacity = 0;

#define PYIB_INITIAL_WRITE_FILE_CAPACITY 8

/* The row behind a file id, or a trap.
 *
 * Two failures, and they are different things. An index outside the table is a
 * *pyib* bug -- a payload that was never a file id -- and goes through
 * `pyib_trap_bad_id` like any other bad id. A row holding NULL is a *program*
 * bug: writing to a file it already closed. CPython raises ValueError there;
 * pyib has no catchable exception, so it says so and exits. */
static FILE *pyib_file_handle(double id, const char *what) {
    int32_t index = pyib_id_index_checked(id, "file", pyib_next_write_file_id, NULL);
    FILE *handle = pyib_write_files[index];
    if (handle == NULL) {
        fprintf(stderr, "pyib: %s on a closed file\n", what);
        exit(1);
    }
    return handle;
}

/* Open `path_id` for writing, truncating unless `append`.
 *
 * The path arrives as a string id, and the table's buffers are NUL-terminated,
 * so the buffer is already the `const char *` fopen wants. */
static double pyib_register_write_file(FILE *handle) {
    if (pyib_next_write_file_id >= pyib_write_file_capacity) {
        int32_t capacity = pyib_write_file_capacity ? pyib_write_file_capacity * 2
                                                    : PYIB_INITIAL_WRITE_FILE_CAPACITY;
        FILE **grown = (FILE **)realloc(pyib_write_files, (size_t)capacity * sizeof(FILE *));
        if (grown == NULL) {
            if (handle != stdout && handle != stderr) fclose(handle);
            fprintf(stderr, "pyib: out of memory opening a file\n");
            exit(1);
        }
        pyib_write_files = grown;
        pyib_write_file_capacity = capacity;
    }

    int32_t id = pyib_next_write_file_id;
    pyib_write_files[id] = handle;
    pyib_next_write_file_id = id + 1;
    return (double)(uint32_t)id;
}

double pyib_file_open_write(double path_id, int32_t append) {
    const char *path = pyib_str_buffer(path_id);
    FILE *handle = fopen(path, append ? "ab" : "wb");
    if (handle == NULL) {
        fprintf(stderr, "pyib: cannot open file for writing: %s\n", path);
        exit(1);
    }
    return pyib_register_write_file(handle);
}

/* Borrow the process's actual streams, including their buffering and terminal
 * attachment. Repeated reads and __stdout__/__stderr__ aliases share identity. */
double pyib_file_standard(int32_t descriptor) {
    static double out = -1, err = -1;
    if (descriptor == STDOUT_FILENO) {
        if (out < 0) out = pyib_register_write_file(stdout);
        return out;
    }
    if (descriptor == STDERR_FILENO) {
        if (err < 0) err = pyib_register_write_file(stderr);
        return err;
    }
    fprintf(stderr, "pyib: unsupported standard output descriptor %d\n", descriptor);
    exit(1);
}

void pyib_file_flush(double file_id) {
    if (fflush(pyib_file_handle(file_id, "flush")) != 0) {
        fprintf(stderr, "pyib: failed to flush a file\n");
        exit(1);
    }
}

double pyib_file_fileno(double file_id) {
    int descriptor = fileno(pyib_file_handle(file_id, "fileno"));
    if (descriptor < 0) {
        fprintf(stderr, "pyib: file has no descriptor\n");
        exit(1);
    }
    return (double)descriptor;
}

double pyib_file_isatty(double file_id) {
    return isatty((int)pyib_file_fileno(file_id)) ? 1.0 : 0.0;
}

/* Write one string and return the number of *characters*, which is what
 * CPython's `write` returns -- not the number of bytes, which is what was
 * actually put on the stream. The two differ for non-ASCII text, and the
 * character count is the one a program can compare against `len()`. */
double pyib_file_write(double file_id, double text_id) {
    FILE *handle = pyib_file_handle(file_id, "write");
    int32_t length = pyib_str_length(text_id);
    if (length > 0) {
        const char *data = pyib_str_buffer(text_id);
        if (fwrite(data, 1, (size_t)length, handle) != (size_t)length) {
            fprintf(stderr, "pyib: failed to write to a file\n");
            exit(1);
        }
    }
    return (double)pyib_str_char_count(text_id);
}

/* Every element of a sequence, in order, with nothing between them.
 *
 * That last part is the whole of `writelines`, and the part people expect to be
 * otherwise: it adds no separator, so writing lines with it means the newlines
 * are already in the strings. CPython is the same.
 *
 * A non-string element is a TypeError there. pyib has no catchable exception,
 * so it names the offending index and exits rather than writing whatever the
 * payload's bytes happened to be. */
void pyib_file_writelines(double file_id, double list_id) {
    /* Resolved before the loop so an empty list on a closed file still fails --
     * CPython checks the file, not the work. */
    FILE *handle = pyib_file_handle(file_id, "writelines");
    int32_t list = pyib_list_index(list_id);
    int32_t length = pyib_list_lengths[list];
    for (int32_t i = 0; i < length; i++) {
        if (pyib_list_tag_ptrs[list][i] != PYIB_TAG_STRING) {
            fprintf(stderr, "pyib: writelines() needs strings, but item %d is not one\n", i);
            exit(1);
        }
        double text_id = pyib_list_value_ptrs[list][i];
        int32_t length_bytes = pyib_str_length(text_id);
        if (length_bytes > 0
            && fwrite(pyib_str_buffer(text_id), 1, (size_t)length_bytes, handle)
                   != (size_t)length_bytes) {
            fprintf(stderr, "pyib: failed to write to a file\n");
            exit(1);
        }
    }
}

/* Closing twice is a no-op, as it is in CPython -- the row is emptied on the
 * first close and a second one finds nothing to do. That is deliberately not
 * the same as *writing* to a closed file, which is an error. */
void pyib_file_close(double file_id) {
    int32_t index = pyib_id_index_checked(file_id, "file", pyib_next_write_file_id, NULL);
    FILE *handle = pyib_write_files[index];
    if (handle == NULL) {
        return;
    }
    // Generated print fast paths still use libc's stdout directly. Refuse
    // closing a borrowed standard stream rather than leaving those with a
    // dangling FILE pointer. Ordinary owned files retain normal close behavior.
    if (handle == stdout || handle == stderr) {
        fprintf(stderr, "pyib: closing standard output streams is unsupported\n");
        exit(1);
    }
    pyib_write_files[index] = NULL;
    if (fclose(handle) != 0) {
        fprintf(stderr, "pyib: failed to close a file\n");
        exit(1);
    }
}

/* Translate the universal-newline sequence on the way in, in place.
 *
 * CPython's text mode turns `\r\n` and a bare `\r` into `\n` as it reads; this
 * is that, over a buffer the caller has already read and will adopt as a string.
 * In place because the output is never longer than the input, so the caller's
 * buffer already fits it. Returns the new length. Binary mode skips this.
 */
int32_t pyib_newline_translate(char *data, int32_t length) {
    int32_t out = 0;
    for (int32_t i = 0; i < length; i++) {
        if (data[i] == '\r') {
            data[out++] = '\n';
            /* A following \n is the second half of the same line ending; skip it
             * so `\r\n` collapses to one \n rather than two. */
            if (i + 1 < length && data[i + 1] == '\n') {
                i++;
            }
        } else {
            data[out++] = data[i];
        }
    }
    return out;
}

/* Bytes are immutable list-backed sequences: no UTF-8 decoding or newline
 * translation is allowed here, including NULs and bytes x80 through xFF. */
double pyib_path_read_bytes(double path, int32_t *error) {
    *error = 0;
    FILE *file = fopen(pyib_str_buffer(path), "rb");
    if (file == NULL) { *error = 1; return 0; }
    double result = pyib_list_new();
    unsigned char buffer[8192];
    size_t count;
    while ((count = fread(buffer, 1, sizeof buffer, file)) != 0) {
        for (size_t i = 0; i < count; i++)
            pyib_list_append(result, buffer[i], PYIB_TAG_INT);
    }
    int failed = ferror(file);
    if (fclose(file) != 0) failed = 1;
    if (failed) *error = 1;
    return result;
}
