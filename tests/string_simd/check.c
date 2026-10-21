/* Public string APIs against borrowed, non-NUL-terminated guard-page inputs.
 * The sole constant row borrows the mmap; only returned runtime rows are freed.
 * stdin: repeated little-endian u32 length + UTF-8 bytes.
 * stdout: three result frames per input (right guard, left guard, unaligned).
 * A frame is u32 character count, 12 boolean bytes, then upper/lower/casefold as
 * u32 length + exact UTF-8 bytes. No text framing: embedded NUL is ordinary data.
 */
#include "pyib_rt.h"

#include <assert.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <unistd.h>

#ifndef MAP_ANONYMOUS
#define MAP_ANONYMOUS MAP_ANON
#endif

static void write_bytes(const void *data, size_t length) {
    if (fwrite(data, 1, length, stdout) != length) {
        perror("write results");
        exit(2);
    }
}

static void write_u32(uint32_t value) {
    unsigned char bytes[4] = {
        (unsigned char)value, (unsigned char)(value >> 8),
        (unsigned char)(value >> 16), (unsigned char)(value >> 24),
    };
    write_bytes(bytes, sizeof bytes);
}

static void write_string(double id) {
    /* Case APIs promise fresh allocation, even when nothing changes. */
    assert(id != 0.0);
    int32_t length = pyib_str_length(id);
    assert(length >= 0);
    write_u32((uint32_t)length);
    write_bytes(pyib_str_buffer(id), (size_t)length);
    pyib_str_release(id);
}

static void check_input(char *data, int32_t length, const char *original) {
    pyib_string_ptrs[0] = data;
    pyib_string_lengths[0] = length;
    pyib_string_char_lengths[0] = -1;
    pyib_string_hashes[0] = 0;
    int32_t count = pyib_str_char_count(0.0);
    assert(count == pyib_str_char_count(0.0));
    write_u32((uint32_t)count);
    double (*const predicates[])(double) = {
        pyib_str_isascii, pyib_str_isalpha, pyib_str_isdecimal,
        pyib_str_isdigit, pyib_str_isnumeric, pyib_str_isalnum,
        pyib_str_isspace, pyib_str_isprintable, pyib_str_islower,
        pyib_str_isupper, pyib_str_istitle, pyib_str_isidentifier,
    };
    for (size_t i = 0; i < sizeof predicates / sizeof predicates[0]; i++) {
        double value = predicates[i](0.0);
        assert(value == 0.0 || value == 1.0);
        unsigned char byte = (unsigned char)value;
        write_bytes(&byte, 1);
    }
    write_string(pyib_str_upper(0.0));
    write_string(pyib_str_lower(0.0));
    write_string(pyib_str_casefold(0.0));
    assert(memcmp(data, original, (size_t)length) == 0);
}

int main(void) {
    const char *const constants[] = {"borrowed"};
    const int32_t lengths[] = {8};
    pyib_str_table_init(constants, lengths, 1);
    long page_size = sysconf(_SC_PAGESIZE);
    assert(page_size > 0);
    size_t page = (size_t)page_size;
    size_t case_number = 0;
    for (;;) {
        unsigned char header[4];
        size_t got = fread(header, 1, sizeof header, stdin);
        if (got == 0 && feof(stdin)) break;
        assert(got == sizeof header);
        uint32_t length = (uint32_t)header[0] | (uint32_t)header[1] << 8
                        | (uint32_t)header[2] << 16 | (uint32_t)header[3] << 24;
        assert(length <= 1024 * 1024);
        char *original = malloc((size_t)length + 1);
        assert(original != NULL);
        assert(fread(original, 1, length, stdin) == length);
        size_t usable = (((size_t)length + 32 + page - 1) / page) * page;
        size_t total = usable + 2 * page;
        char *mapping = mmap(NULL, total, PROT_NONE,
                             MAP_PRIVATE | MAP_ANONYMOUS, -1, 0);
        if (mapping == MAP_FAILED) {
            perror("mmap guarded string");
            return 2;
        }
        char *start = mapping + page;
        if (mprotect(start, usable, PROT_READ | PROT_WRITE) != 0) {
            perror("mprotect guarded string");
            return 2;
        }
        /* For empty right-guard input this pointer is itself inaccessible:
         * even a speculative scalar dereference must be avoided. */
        char *positions[] = {
            start + usable - length, start, start + 1 + case_number % 16,
        };
        for (size_t placement = 0; placement < 3; placement++) {
            memset(start, 0x80, usable);
            memcpy(positions[placement], original, length);
            check_input(positions[placement], (int32_t)length, original);
        }
        /* Do not leave a dangling borrowed pointer between cases. */
        pyib_string_ptrs[0] = (char *)constants[0];
        pyib_string_lengths[0] = lengths[0];
        assert(munmap(mapping, total) == 0);
        free(original);
        case_number++;
    }
    assert(!ferror(stdin));
    return fflush(stdout) == 0 ? 0 : 2;
}
