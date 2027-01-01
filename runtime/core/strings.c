/* The string table and every operation over it.
 *
 * UTF-8 operations are checked against CPython by the differential suite.
 * Allocation and table ownership stay here; Python exceptions are raised by
 * the compiler at the original call site.
 */

#include "pyib_rt.h"

#include "case_tables.h"

#include "pool.h"
#include "vm_table.h"

#if defined(__SSE2__)
#include <emmintrin.h>
#elif defined(__aarch64__)
#include <arm_neon.h>
#endif

#include <float.h>
#include <errno.h>
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

/* The bytes `str.split()` with no separator breaks on: space, tab, newline,
 * carriage return, form feed, vertical tab. ASCII only, like every other
 * character-level decision here. */
static bool is_space_byte(char byte) {
    switch (byte) {
    case ' ':
    case '\t':
    case '\n':
    case '\r':
    case '\f':
    case '\v':
        return true;
    default:
        return false;
    }
}

/* ------------------------------------------------------- buffer allocation */

/* String buffers come from pool.c, with their size carried in four bytes ahead
 * of the data, because `pyib_pool_free` needs the block's size back and the
 * string table records only a logical length. The header is where nothing can
 * rewrite it.
 *
 * It costs less than it looks like. This platform's `malloc` rounds a small
 * request up to a 16-byte grain of its own, so a seven-byte string occupied 16
 * bytes before the pool existed and occupies 16 now.
 *
 * Constants never come from here -- they point into the generated module's
 * `.rodata`, and `pyib_str_release` refuses them by id, which is what keeps a
 * `.rodata` address from reaching `str_free` and being read four bytes early.
 */
#define PYIB_STR_HEADER ((int32_t)sizeof(uint32_t))

char *pyib_str_alloc(int32_t bytes) {
    if (bytes < 0) {
        bytes = 0;
    }
    uint32_t total = (uint32_t)bytes + (uint32_t)PYIB_STR_HEADER;
    char *block = (char *)pyib_pool_alloc(total);
    memcpy(block, &total, sizeof total);
    return block + PYIB_STR_HEADER;
}

/* Return a buffer from `pyib_str_alloc` to the pool. */
static void str_free(char *data) {
    char *block = data - PYIB_STR_HEADER;
    uint32_t total;
    memcpy(&total, block, sizeof total);
    pyib_pool_free(block, total);
}

/* Copy string *content*, for the sizes strings actually come in.
 *
 * Every content copy in this file used to be `memcpy`, and `memcpy` with a
 * length the compiler cannot see is a call: the platform's implementation
 * dispatches on size before it moves a byte, which is the right trade at a
 * kilobyte and the wrong one at five bytes. A profile of a string benchmark --
 * `word + "-" + str(i % 97)`, 30M times -- put 15% of the program inside
 * `_platform_memmove`, all of it moving fewer than ten bytes at a time.
 *
 * Measured on this machine over 30M copies of 2 to 8 bytes: 5.3 ns a copy
 * through libc, 1.2 ns through this.
 *
 * The shape is the usual one: two overlapping loads and two overlapping stores
 * of the widest type that fits, which covers every length in a range without a
 * loop and without a branch per byte. Both stores land inside the `n` bytes the
 * caller asked for -- the second is at `n - width`, not past it -- so this needs
 * no more room than `memcpy` does. Past 16 bytes libc's dispatch has something
 * to dispatch to, and it is called.
 *
 * Overlapping copies are not supported, exactly as `memcpy` does not support
 * them; every caller here is filling a buffer it has just allocated. */
static inline void str_copy(char *dst, const char *src, size_t n) {
    if (n >= 16) {
        memcpy(dst, src, n);
    } else if (n >= 8) {
        uint64_t head;
        uint64_t tail;
        memcpy(&head, src, 8);
        memcpy(&tail, src + n - 8, 8);
        memcpy(dst, &head, 8);
        memcpy(dst + n - 8, &tail, 8);
    } else if (n >= 4) {
        uint32_t head;
        uint32_t tail;
        memcpy(&head, src, 4);
        memcpy(&tail, src + n - 4, 4);
        memcpy(dst, &head, 4);
        memcpy(dst + n - 4, &tail, 4);
    } else if (n >= 2) {
        uint16_t head;
        uint16_t tail;
        memcpy(&head, src, 2);
        memcpy(&tail, src + n - 2, 2);
        memcpy(dst, &head, 2);
        memcpy(dst + n - 2, &tail, 2);
    } else if (n == 1) {
        dst[0] = src[0];
    }
}

char **pyib_string_ptrs = NULL;
int32_t *pyib_string_lengths = NULL;
int32_t *pyib_string_char_lengths = NULL;
/* Content hashes, filled lazily by `pyib_hash_value` in equal.c; 0 is "not yet
 * hashed". See the note on the column in pyib_rt.h. */
uint32_t *pyib_string_hashes = NULL;
/* The generation column (runtime/pyib_id.h). Zero-initialised and bumped by
 * `pyib_str_release` before a row is recycled, so an id issued against the
 * previous occupant fails the generation compare in `pyib_id_index_checked`. */
uint32_t *pyib_string_gens = NULL;
/* Class identity for marker subclasses. The bytes remain ordinary immutable
 * strings, so hashing, comparison and GC use the same storage and lifetime. */
static int32_t *string_classes = NULL;
static int32_t empty_string_id = -1;
int32_t pyib_next_string_id = 0;
int32_t pyib_string_table_capacity = 0;
int32_t pyib_string_constant_count = 0;

/* The head of the free list, or -1. Freed rows are threaded through
 * `pyib_string_lengths`, which costs nothing: a row with no buffer has no
 * length to record. DESIGN.md#memory Layer 1. */
static int32_t pyib_string_free_head = -1;

/* Matches INITIAL_STRING_TABLE_CAPACITY in src/compiler/types.rs. */
#define PYIB_INITIAL_STRING_TABLE_CAPACITY 256

/* The id-to-table-slot accessors live in the header now that print.c and
 * equal.c index the same table; these are the local spellings. */
#define str_ptr(id) pyib_str_buffer(id)
#define str_len(id) pyib_str_length(id)

/* Grow so that `id` is addressable. One doubling, because ids are handed out
 * one at a time -- the same assumption emit_grow_id_table makes. */
static void str_reserve(int32_t id) {
    if (id < pyib_string_table_capacity) {
        return;
    }
    int32_t old_cap = pyib_string_table_capacity;
    int32_t capacity = old_cap == 0
                           ? PYIB_INITIAL_STRING_TABLE_CAPACITY
                           : old_cap * 2;
    pyib_vm_col_ensure((void **)&pyib_string_ptrs, sizeof(char *), old_cap, capacity);
    pyib_vm_col_ensure((void **)&pyib_string_lengths, sizeof(int32_t), old_cap, capacity);
    pyib_vm_col_ensure((void **)&pyib_string_char_lengths, sizeof(int32_t), old_cap, capacity);
    pyib_vm_col_ensure((void **)&pyib_string_gens, sizeof(uint32_t), old_cap, capacity);
    pyib_vm_col_ensure((void **)&pyib_string_hashes, sizeof(uint32_t), old_cap, capacity);
    pyib_vm_col_ensure((void **)&string_classes, sizeof(int32_t), old_cap, capacity);
    pyib_string_table_capacity = capacity;
}

/* The watermark half, deliberately out of line.
 *
 * `pyib_str_adopt` is inlined into generated code by the bitcode link, and it
 * only stays inlined while it is small. Leaving the watermark path in
 * `str_take_row` made it big enough to fall out of the inliner and cost 25% of
 * a string-allocating loop -- the same trade pool.h records for
 * `pyib_pool_alloc`, and the same fix: the branch that runs every time stays
 * inline, the one that runs once per table growth does not. */
__attribute__((noinline)) static int32_t str_fresh_row(void) {
    int32_t id = pyib_next_string_id;
    str_reserve(id);
    pyib_string_gens[id] = 0;
    pyib_string_hashes[id] = 0;
    pyib_next_string_id = id + 1;
    pyib_gc_add_allocation_debt(1);
    return id;
}

/* A row to build a string in, and the generation it will wear.
 *
 * A recycled row when the free list has one, and the watermark otherwise. The
 * generation is already sitting in the row: `pyib_str_release` bumps it on the
 * way out (Task 3), and a row that has never been used starts at 0. */
static int32_t str_take_row(void) {
    int32_t id = pyib_string_free_head;
    if (id >= 0) {
        pyib_string_free_head = pyib_string_lengths[id];
        return id;
    }
    return str_fresh_row();
}

void pyib_str_table_init(const char *const *data, const int32_t *lengths, int32_t count) {
    empty_string_id = -1;
    pyib_vm_col_release((void **)&pyib_string_ptrs, sizeof(char *));
    pyib_vm_col_release((void **)&pyib_string_lengths, sizeof(int32_t));
    pyib_vm_col_release((void **)&pyib_string_char_lengths, sizeof(int32_t));
    pyib_vm_col_release((void **)&pyib_string_gens, sizeof(uint32_t));
    pyib_vm_col_release((void **)&pyib_string_hashes, sizeof(uint32_t));
    pyib_vm_col_release((void **)&string_classes, sizeof(int32_t));
    pyib_string_table_capacity = 0;
    pyib_next_string_id = 0;
    pyib_string_free_head = -1;
    if (count <= 0) {
        /* No constants: the tables stay null with capacity 0 and grow lazily. */
        return;
    }
    pyib_vm_col_ensure((void **)&pyib_string_ptrs, sizeof(char *), 0, count);
    pyib_vm_col_ensure((void **)&pyib_string_lengths, sizeof(int32_t), 0, count);
    pyib_vm_col_ensure((void **)&pyib_string_char_lengths, sizeof(int32_t), 0, count);
    pyib_vm_col_ensure((void **)&pyib_string_gens, sizeof(uint32_t), 0, count);
    pyib_vm_col_ensure((void **)&pyib_string_hashes, sizeof(uint32_t), 0, count);
    pyib_vm_col_ensure((void **)&string_classes, sizeof(int32_t), 0, count);
    for (int32_t i = 0; i < count; i++) {
        /* Constants point at static globals in the generated module, so the
         * table borrows them; only runtime strings are owned. */
        pyib_string_ptrs[i] = (char *)data[i];
        pyib_string_lengths[i] = lengths[i];
        pyib_string_char_lengths[i] = -1;
        /* Not yet hashed. A constant is hashed at most once however many times
         * it is used as a key, which is the case this column exists for. */
        pyib_string_hashes[i] = 0;
        /* Generation 0, and permanently: a constant's id is baked into the
         * generated module as a bare index, so this is the one range of the
         * table whose ids carry nothing above the index. `pyib_str_release`
         * refuses them, so the row never comes back round to be bumped. */
        pyib_string_gens[i] = 0;
        string_classes[i] = PYIB_TYPE_STR;
        if (lengths[i] == 0) empty_string_id = i;
    }
    pyib_string_table_capacity = count;
    pyib_next_string_id = count;
    /* The free list belonged to the table this one replaces.
     *
     * A compiled program calls this once, before anything has been released,
     * so the head is already -1 there and this is a no-op. The runtime tests
     * are the caller that re-initialises a table a previous test has used, and
     * a head left over from that one names a row index that is now a
     * *constant* -- so the next `pyib_str_adopt` popped it, overwrote a
     * borrowed `.rodata` row, and then read the next link out of
     * `pyib_string_lengths` past the end of the array these lines just
     * malloc'd. It surfaced as one string's text appearing under another's id,
     * in whichever test happened to take the table lock next.
     *
     * Resetting it here rather than in the harness because it is this
     * function's own invariant: a table with no released rows has no free
     * list, and every other column is being rebuilt on exactly that basis. */
    pyib_string_free_head = -1;
    // Where the borrowed ids stop. Everything below this points at a static
    // global in the generated module and is not the table's to free; everything
    // above it was malloc'd here. `regions.c` is the first thing that needed to
    // know the difference -- before reclamation existed, nothing was freed and
    // the distinction never came up.
    pyib_string_constant_count = count;
}

/* Append a buffer the table takes ownership of. It must have room for
 * `length + 1` bytes; the terminator is written here.
 *
 * This is what the emitter's `emit_register_string` did, and having it matters:
 * a builder that has already malloc'd its output would otherwise have to hand
 * it to `pyib_str_new`, which copies -- turning one allocation per string
 * operation into two plus a free. That cost is measurable on a string-heavy
 * loop, so `lower`, `upper` and `replace` below all build in place and adopt.
 */
double pyib_str_adopt(char *buffer, int32_t length) {
    pyib_table_lock();
    int32_t id = str_take_row();
    buffer[length] = '\0';
    pyib_string_ptrs[id] = buffer;
    pyib_string_lengths[id] = length;
    /* Counted on demand; see pyib_str_char_count. */
    pyib_string_char_lengths[id] = -1;
    /* Hashed on demand; see `hash_at` in equal.c. A recycled row's previous
     * occupant left its own hash here, so this must be cleared with the rest of
     * the row rather than left to the release. */
    pyib_string_hashes[id] = 0;
    string_classes[id] = PYIB_TYPE_STR;
    double packed = pyib_id_pack(id, pyib_string_gens[id]);
    pyib_table_unlock();
    return packed;
}

double pyib_str_new(const char *data, int32_t length) {
    char *buffer = pyib_str_alloc(length + 1);
    if (length > 0) {
        str_copy(buffer, data, (size_t)length);
    }
    return pyib_str_adopt(buffer, length);
}

int32_t pyib_str_type_id(double value) {
    return string_classes[pyib_str_index(value)];
}

double pyib_str_subclass(double text, int32_t class_index) {
    double value = pyib_str_new(str_ptr(text), str_len(text));
    string_classes[pyib_str_index(value)] = class_index;
    return value;
}

/* str(subclass) returns an exact str; str(exact_str) preserves identity. */
static double str_base(double value) {
    if (pyib_str_type_id(value) == PYIB_TYPE_STR) return value;
    if (str_len(value) == 0 && empty_string_id >= 0) return empty_string_id;
    return pyib_str_new(str_ptr(value), str_len(value));
}

/* Release one runtime string's buffer, leaving an empty row.
 *
 * Ids below the constant watermark are *borrowed* from static globals in the
 * generated module, so freeing one would free a `.rodata` address. The check
 * belongs here, with the table that knows which ids it owns -- `regions.c`
 * decides *when* a value dies and each table decides what that costs.
 */
void pyib_str_release(double packed) {
    int32_t id = pyib_id_index_of(packed);
    pyib_table_lock();
    if (id < pyib_string_constant_count || id >= pyib_next_string_id) {
        pyib_table_unlock();
        return;
    }
    /* Already free. A double release would otherwise put the row on the list
     * twice, and the second hand-out would alias the first. */
    if (pyib_string_ptrs[id] == NULL) {
        pyib_table_unlock();
        return;
    }
    str_free(pyib_string_ptrs[id]);
    pyib_string_ptrs[id] = NULL;
    /* -1 is "not counted yet", which is what an empty row should say rather
     * than "zero characters". */
    pyib_string_char_lengths[id] = -1;
    pyib_string_hashes[id] = 0;
    /* Bump the generation before the row is reachable again, so an id issued
     * against this occupant no longer matches the next one. Masked to the 21
     * generation bits, so a row reused 2^21 times wraps back to 0 -- the trade
     * recorded in pyib_id.h. */
    pyib_string_gens[id] = (pyib_string_gens[id] + 1) & PYIB_ID_GEN_MASK;
    pyib_string_lengths[id] = pyib_string_free_head;
    pyib_string_free_head = id;
    pyib_table_unlock();
}

/* `len(s)` and `s[i]`, which Python defines over *characters* where everything
 * else here works in bytes.
 *
 * The character count is cached in a third column of the table rather than
 * recomputed, because iteration asks for it once and then indexes n times. It
 * is filled lazily -- `pyib_str_adopt` writes -1 -- so building a string that
 * nobody measures costs nothing, which matters because concatenation is on hot
 * paths and would otherwise pay a second pass over every byte it just copied.
 *
 * The cached count also buys the fast path in `pyib_str_char_at`: when it equals
 * the byte length every character is one byte, so the i-th character is at
 * offset i and indexing is O(1). That is the case for all ASCII, which is what
 * keeps `for c in s` linear.
 */
/* How many characters `length` bytes of UTF-8 hold.
 *
 * A byte begins a character exactly when it is not a continuation byte, and a
 * continuation byte is 0x80..0xBF -- which read as *signed* is -128..-65. So
 * the whole test is "greater than -65", one comparison per byte with no
 * masking and no branch.
 *
 * Which is what makes it worth a vector. `pcmpgtb` answers it for sixteen
 * bytes at once and leaves -1 in each lane that started a character, so
 * subtracting the result from an accumulator counts them; `psadbw` adds the
 * accumulator's bytes up at the end. The lanes are bytes, so the accumulator
 * is drained every 255 chunks before one can wrap.
 *
 * Nothing here is past SSE2, which every x86-64 has, so this needs no build
 * flag and no runtime check. The alternative that suggests itself --
 * `pmovmskb` and a popcount -- is half the speed unless the build asks for
 * SSE4.2, because `__builtin_popcount` without it is a dozen instructions.
 *
 * clang does vectorise the plain loop, but into a masked add that measured
 * 11.6 us over 64 KB against 3.1 for this. Measured over lengths 8 to 65536,
 * ASCII and two-byte alike: 1.3x at 32 bytes, 2.5x at 128, 3.9x at 1 KB and
 * above, and a fraction slower under 16, where the tail loop does all of it.
 *
 * AArch64 uses the same byte accumulators with CMGT, SUB and UADDLV. Clang's
 * auto-vectorised scalar loop widens every comparison to 32-bit lanes; keeping
 * byte lanes until the reduction removes that work. The 255-chunk limit keeps
 * every lane <=255 even for all-ASCII input. Small strings keep the plain loop
 * below: the extra loop setup does not pay there. */
#if defined(__aarch64__)
static int32_t count_characters_neon(const char *bytes, int32_t length) {
    int32_t at = 0;
    int32_t chars = 0;
    while (length - at >= 16) {
        uint8x16_t counts = vdupq_n_u8(0);
        int32_t chunks = (length - at) / 16;
        if (chunks > 255) chunks = 255;
        for (int32_t k = 0; k < chunks; k++, at += 16) {
            int8x16_t chunk = vld1q_s8((const int8_t *)bytes + at);
            counts = vsubq_u8(counts, vcgtq_s8(chunk, vdupq_n_s8(-65)));
        }
        chars += vaddlvq_u8(counts);
    }
    for (; at < length; at++) {
        chars += (((unsigned char)bytes[at] & 0xC0) != 0x80);
    }
    return chars;
}
#endif

static int32_t count_characters(const char *bytes, int32_t length) {
#if defined(__aarch64__)
    if (length >= 64) return count_characters_neon(bytes, length);
#endif
    int32_t chars = 0;
    int32_t at = 0;
#if defined(__SSE2__)
    const __m128i continuation_bound = _mm_set1_epi8(-65);
    const __m128i zero = _mm_setzero_si128();
    while (at + 16 <= length) {
        __m128i counts = zero;
        int32_t chunks = 0;
        while (chunks < 255 && at + 16 <= length) {
            __m128i chunk = _mm_loadu_si128((const __m128i *)(bytes + at));
            /* -1 per lane that starts a character, so subtracting adds one. */
            counts = _mm_sub_epi8(counts, _mm_cmpgt_epi8(chunk, continuation_bound));
            at += 16;
            chunks++;
        }
        __m128i halves = _mm_sad_epu8(counts, zero);
        chars += _mm_cvtsi128_si32(halves)
                 + _mm_cvtsi128_si32(_mm_shuffle_epi32(halves, 0x4E));
    }
#endif
    for (; at < length; at++) {
        /* Every byte that is not a continuation byte begins a character. */
        if (((unsigned char)bytes[at] & 0xC0) != 0x80) {
            chars++;
        }
    }
    return chars;
}

int32_t pyib_str_char_count(double id) {
    int32_t index = pyib_str_index(id);
    int32_t cached = pyib_string_char_lengths[index];
    if (cached >= 0) {
        return cached;
    }
    int32_t chars = count_characters(pyib_string_ptrs[index], pyib_string_lengths[index]);
    pyib_string_char_lengths[index] = chars;
    return chars;
}

/* The `index`-th character of a string, as a fresh one-character string. This
 * is both `s[i]` and the element `for c in s` yields.
 *
 * `index` counts characters and has already been bounds-checked by the caller
 * against `pyib_str_char_count`. For a string that is all single-byte the offset
 * is the index. Otherwise the bytes are walked -- from the last position this
 * thread looked up in the same string when that is not past `index`, so `for c
 * in s` and `s[i]` in a counting loop are linear rather than O(n^2). A BPE
 * tokenizer decoding 200 KB of text spent 19 s here before the cursor, 0.02 s
 * after. The cursor is keyed by the packed id, whose generation changes when a
 * row is recycled, and by the buffer, so a stale entry is never trusted. It is
 * plain static rather than `_Thread_local`: the JIT's linker cannot resolve a
 * TLS relocation in the runtime archive, and string tables are not shared
 * across native threads anyway. */
static double cursor_subject = -1.0;
static const char *cursor_bytes;
static int32_t cursor_index;
static int32_t cursor_offset;

double pyib_str_char_at(double subject, int32_t index) {
    int32_t id = pyib_str_index(subject);
    const char *bytes = pyib_string_ptrs[id];
    int32_t length = pyib_string_lengths[id];

    if (pyib_str_char_count(subject) == length) {
        return pyib_str_new(bytes + index, 1);
    }

    int32_t offset = 0;
    int32_t seen = 0;
    if (__builtin_expect(!pyib_multithreaded, 1)
        && cursor_subject == subject && cursor_bytes == bytes && cursor_index <= index) {
        offset = cursor_offset;
        seen = cursor_index;
    }
    for (; seen < index && offset < length;) {
        offset++;
        while (offset < length && ((unsigned char)bytes[offset] & 0xC0) == 0x80) {
            offset++;
        }
        seen++;
    }
    if (__builtin_expect(!pyib_multithreaded, 1)) {
        cursor_subject = subject;
        cursor_bytes = bytes;
        cursor_index = index;
        cursor_offset = offset;
    }
    int32_t width = 1;
    while (offset + width < length && ((unsigned char)bytes[offset + width] & 0xC0) == 0x80) {
        width++;
    }
    return pyib_str_new(bytes + offset, width);
}

/* `s[start:end:step]`, over characters -- both `s[1:3]` and every stepped
 * form, which all lower to one `Inst::Slice` and arrive here.
 *
 * The bounds follow `PySlice_AdjustIndices` exactly: negatives wrap once,
 * then clamp into range, so an out-of-range bound slices what exists rather
 * than erroring, and an omitted bound means the walk's natural end. A zero
 * step is CPython's ValueError; pyib has nothing catchable, so it traps.
 *
 * Indices count characters, not bytes -- `s[::-1]` reverses code points --
 * which for an all-single-byte string is the offset itself and for anything
 * else costs a walk per selected character. Sequential access could cache
 * the walk; a non-ASCII string long enough for that to matter is not a shape
 * this compiler is aimed at. */
double pyib_str_slice(double subject, double start_value, bool start_none,
                      double end_value, bool end_none,
                      double step_value, bool step_none) {
    int32_t n = pyib_str_char_count(subject);
    int32_t step = step_none ? 1 : (int32_t)step_value;
    if (step == 0) {
        fprintf(stderr, "pyib: slice step cannot be zero\n");
        exit(1);
    }

    int32_t start, end;
    /* An omitted bound IS its natural end -- 0 and n forwards, n-1 and -1
     * backwards -- and must not go through the wrap-and-clamp below: the
     * backwards end of -1 wrapped would become n-1, turning `s[::-1]` into
     * `s[-1:-1:-1]`, the empty string. Only bounds the program wrote wrap. */
    if (step > 0) {
        if (start_none) {
            start = 0;
        } else {
            start = (int32_t)start_value;
            if (start < 0) {
                start += n;
                if (start < 0) start = 0;
            } else if (start > n) {
                start = n;
            }
        }
        if (end_none) {
            end = n;
        } else {
            end = (int32_t)end_value;
            if (end < 0) {
                end += n;
                if (end < 0) end = 0;
            } else if (end > n) {
                end = n;
            }
        }
    } else {
        if (start_none) {
            start = n - 1;
        } else {
            start = (int32_t)start_value;
            if (start < 0) {
                start += n;
                if (start < 0) start = -1;
            } else if (start >= n) {
                start = n - 1;
            }
        }
        if (end_none) {
            end = -1;
        } else {
            end = (int32_t)end_value;
            if (end < 0) {
                end += n;
                if (end < 0) end = -1;
            } else if (end >= n) {
                end = n - 1;
            }
        }
    }

    int64_t count = 0;
    for (int64_t i = start; step > 0 ? i < end : i > end; i += step) {
        count++;
    }
    if (count == 0) {
        return pyib_str_new("", 0);
    }

    int32_t id = pyib_str_index(subject);
    const char *bytes = pyib_string_ptrs[id];
    int32_t length = pyib_string_lengths[id];
    /* When the character count equals the byte length every character is one
     * byte, so character index and byte offset are the same number -- the
     * same fast path `pyib_str_char_at` takes. */
    bool ascii = n == length;

    char *out = pyib_str_alloc((int32_t)(count * 4 + 1));
    if (out == NULL) {
        fprintf(stderr, "pyib: out of memory in string slice\n");
        exit(1);
    }
    int32_t used = 0;
    for (int64_t i = start; step > 0 ? i < end : i > end; i += step) {
        int32_t offset, width;
        if (ascii) {
            offset = (int32_t)i;
            width = 1;
        } else {
            offset = 0;
            for (int32_t seen = 0; seen < i;) {
                offset++;
                while (offset < length &&
                       ((unsigned char)bytes[offset] & 0xC0) == 0x80) {
                    offset++;
                }
                seen++;
            }
            width = 1;
            while (offset + width < length &&
                   ((unsigned char)bytes[offset + width] & 0xC0) == 0x80) {
                width++;
            }
        }
        str_copy(out + used, bytes + offset, (size_t)width);
        used += width;
    }
    return pyib_str_adopt(out, used);
}

/* ---------------------------------------------------------- comparison */

bool pyib_string_eq(double lhs, double rhs) {
    /* Same id is trivially equal, and skips the table loads. The converse does
     * not hold: ids are not canonical. */
    if (lhs == rhs) {
        return true;
    }
    int32_t lhs_len = str_len(lhs);
    if (lhs_len != str_len(rhs)) {
        return false;
    }
    return memcmp(str_ptr(lhs), str_ptr(rhs), (size_t)lhs_len) == 0;
}

int32_t pyib_string_cmp(double lhs, double rhs) {
    int32_t lhs_len = str_len(lhs);
    int32_t rhs_len = str_len(rhs);
    int32_t min_len = lhs_len < rhs_len ? lhs_len : rhs_len;
    int prefix = memcmp(str_ptr(lhs), str_ptr(rhs), (size_t)min_len);
    if (prefix != 0) {
        return prefix;
    }
    /* Shared prefix is identical, so the shorter string sorts first. */
    return lhs_len - rhs_len;
}

/* ------------------------------------------------------------- searching */

/* Whether `needle` occurs at `offset`. An empty needle matches anywhere. */
static bool matches_at(const char *subject, int32_t offset, const char *needle, int32_t needle_len) {
    return memcmp(subject + offset, needle, (size_t)needle_len) == 0;
}

/* The first offset at or after `from` where `needle` occurs, or -1.
 *
 * Every search in this file goes through here, so `find`, `in`, `count`,
 * `replace`, `split` and `partition` all get the same scan. What they had
 * before was a `matches_at` at every offset -- a `memcmp` call per byte of
 * haystack, which is O(n*m) and, worse, defeats the vectorised compare libc
 * already has. The anchor is the fix: `memchr` finds candidate positions for
 * the needle's *first byte* a cache line at a time (glibc's is SIMD), and only
 * a position that clears it costs a `memcmp` of the rest.
 *
 * That is a constant-factor win, not an asymptotic one -- the worst case is
 * still O(n*m), on an adversarial pattern like "aaaa...b" in "aaaa...a" where
 * every position anchors. Real needles do not look like that, and a
 * two-way/Crochemore-Perrin scan buys the worst case at the price of a
 * preprocessing pass that the short needles pyib actually sees would not repay.
 * Measured on a 4 KB haystack with an 11-byte needle only at the end: 38.6 ms
 * to 0.7 ms over 20k searches.
 *
 * The empty needle is found at `from`, which is what the counted loops this
 * replaces did (a zero-length `memcmp` compares equal everywhere) and what
 * CPython reports for `"abc".find("")`. */
static int32_t str_search(const char *hay, int32_t hay_len, const char *needle,
                          int32_t needle_len, int32_t from) {
    if (from < 0) {
        from = 0;
    }
    if (needle_len == 0) {
        return from <= hay_len ? from : -1;
    }
    /* `last` is the final offset a needle of this length can start at, so the
     * subtraction cannot go negative before it is compared. */
    int32_t last = hay_len - needle_len;
    if (last < from) {
        return -1;
    }
    const char first = needle[0];
    int32_t cursor = from;
    while (cursor <= last) {
        const char *hit = memchr(hay + cursor, (unsigned char)first, (size_t)(last - cursor + 1));
        if (hit == NULL) {
            return -1;
        }
        int32_t offset = (int32_t)(hit - hay);
        /* The anchor already settled byte 0, so only the tail is compared. */
        if (memcmp(hay + offset + 1, needle + 1, (size_t)(needle_len - 1)) == 0) {
            return offset;
        }
        cursor = offset + 1;
    }
    return -1;
}

#if defined(__aarch64__)
/* Keep this out of the small scanner below: inlining the vector machinery
 * makes that scanner too big for clang to specialise a short literal needle's
 * memcmp into loads. The call is amortised over at least 128 candidate starts. */
__attribute__((noinline))
static int32_t str_rsearch_neon(const char *hay, const char *needle,
                               int32_t needle_len, int32_t offset) {
    const char first = needle[0];
    /* Probe the rightmost positions directly: a trailing delimiter and short
     * inputs should not pay vector setup. Every later load covers sixteen
     * legal starts, so even the load of their last bytes stays inside hay. */
    for (int32_t tried = 0; tried < 4 && offset >= 0; tried++, offset--) {
        if (hay[offset] == first
            && memcmp(hay + offset + 1, needle + 1, (size_t)(needle_len - 1)) == 0) {
            return offset;
        }
    }
    const uint8x16_t firsts = vdupq_n_u8((unsigned char)first);
    /* Prefer an anchor different from the first byte. Testing both ends of
     * "aba" in a run of 'a' rejects nothing. Limit this search so a long needle
     * does not buy an unbounded preprocessing pass. */
    int32_t probe = needle_len - 1;
    if (needle[probe] == first) {
        for (int32_t j = 1; j < needle_len && j < 16; j++) {
            if (needle[j] != first) {
                probe = j;
                break;
            }
        }
    }
    const uint8x16_t probes = vdupq_n_u8((unsigned char)needle[probe]);
    for (; offset >= 15; offset -= 16) {
        int32_t base = offset - 15;
        uint8x16_t hits = vceqq_u8(vld1q_u8((const uint8_t *)hay + base), firsts);
        if (probe != 0) {
            hits = vandq_u8(hits, vceqq_u8(
                vld1q_u8((const uint8_t *)hay + base + probe), probes));
        }
        if (vmaxvq_u8(hits) == 0) continue;
        /* Only blocks with a candidate need the scalar walk. Descending order
         * preserves overlapping matches and avoids endian-specific lane masks. */
        for (int32_t lane = 15; lane >= 0; lane--) {
            int32_t candidate = base + lane;
            if (hay[candidate] == first
                && hay[candidate + probe] == needle[probe]
                && memcmp(hay + candidate + 1, needle + 1,
                          (size_t)(needle_len - 1)) == 0) {
                return candidate;
            }
        }
    }
    for (; offset >= 0; offset--) {
        if (hay[offset] == first
            && memcmp(hay + offset + 1, needle + 1, (size_t)(needle_len - 1)) == 0) {
            return offset;
        }
    }
    return -1;
}
#endif

/* The last offset at which `needle` starts at or before `before`, or -1 --
 * `str_search` scanning the other way, for `rsplit` and `rpartition`.
 *
 * AArch64 filters long scans sixteen candidate starts at a time. Short inputs
 * and other targets keep the backward byte loop: `memrchr` is a GNU extension
 * this runtime does not otherwise depend on. */
static int32_t str_rsearch(const char *hay, int32_t hay_len, const char *needle,
                           int32_t needle_len, int32_t before) {
    if (needle_len == 0) {
        return before < 0 ? -1 : (before <= hay_len ? before : hay_len);
    }
    int32_t start = before;
    if (start > hay_len - needle_len) {
        start = hay_len - needle_len;
    }
#if defined(__aarch64__)
    if (start >= 127) return str_rsearch_neon(hay, needle, needle_len, start);
#endif
    const char first = needle[0];
    for (int32_t offset = start; offset >= 0; offset--) {
        if (hay[offset] == first
            && memcmp(hay + offset + 1, needle + 1, (size_t)(needle_len - 1)) == 0) {
            return offset;
        }
    }
    return -1;
}

bool pyib_str_startswith(double subject, double affix) {
    int32_t affix_len = str_len(affix);
    if (affix_len > str_len(subject)) {
        return false;
    }
    return matches_at(str_ptr(subject), 0, str_ptr(affix), affix_len);
}

bool pyib_str_endswith(double subject, double affix) {
    int32_t subject_len = str_len(subject);
    int32_t affix_len = str_len(affix);
    if (affix_len > subject_len) {
        return false;
    }
    return matches_at(str_ptr(subject), subject_len - affix_len, str_ptr(affix), affix_len);
}

/* Remove one exact affix, not a set of characters as strip does. UTF-8 can
 * be matched by bytes here: a complete affix ends on a character boundary.
 * Always copy, including misses and empty affixes, so the result has its own
 * lifetime when the compiler tracks it as a fresh allocation. */
double pyib_str_removeprefix(double subject, double affix) {
    int32_t length = str_len(subject);
    int32_t removed = pyib_str_startswith(subject, affix) ? str_len(affix) : 0;
    return pyib_str_new(str_ptr(subject) + removed, length - removed);
}

double pyib_str_removesuffix(double subject, double affix) {
    int32_t length = str_len(subject);
    int32_t removed = pyib_str_endswith(subject, affix) ? str_len(affix) : 0;
    return pyib_str_new(str_ptr(subject), length - removed);
}

double pyib_str_count(double subject, double needle) {
    const char *source = str_ptr(subject);
    const char *pattern = str_ptr(needle);
    int32_t length = str_len(subject);
    int32_t needle_len = str_len(needle);
    /* An empty needle matches at every position including the one past the
     * end, which is CPython's len(s) + 1. Kept out of the scan below, whose
     * "step over the hit" would not advance on a zero-length needle. */
    if (needle_len == 0) {
        return (double)pyib_str_char_count(subject) + 1.0;
    }
    /* Occurrences do not overlap, so a hit steps over the whole needle. */
    int32_t hits = 0;
    for (int32_t cursor = 0; cursor + needle_len <= length;) {
        int32_t found = str_search(source, length, pattern, needle_len, cursor);
        if (found < 0) {
            break;
        }
        hits++;
        cursor = found + needle_len;
    }
    return (double)hits;
}

double pyib_str_find(double subject, double needle) {
    return (double)str_search(str_ptr(subject), str_len(subject), str_ptr(needle),
                              str_len(needle), 0);
}

/* Search bounds are Python character indices, clipped before any integer
 * conversion. Keep start > len distinct: even an empty needle must miss there.
 * mode: 0 = find, 1 = rfind, 2 = non-overlapping count. */
double pyib_str_search_range(double subject, double needle, double start,
                             double end, int32_t mode) {
    int32_t chars = pyib_str_char_count(subject);
    if (start < 0) start += chars;
    if (end < 0) end += chars;
    if (start < 0) start = 0;
    if (end < 0) end = 0;
    if (end > chars) end = chars;
    if (start > end) return mode == 2 ? 0 : -1;
    int32_t first = (int32_t)start, last = (int32_t)end;
    const char *source = str_ptr(subject);
    int32_t length = str_len(subject), first_byte = first, last_byte = last;
    if (chars != length) {
        int32_t index = 0, byte = 0;
        for (; byte < length && index < first; byte++) {
            if (((unsigned char)source[byte] & 0xC0) != 0x80) index++;
        }
        while (byte < length && ((unsigned char)source[byte] & 0xC0) == 0x80) byte++;
        first_byte = byte;
        for (; byte < length && index < last; byte++) {
            if (((unsigned char)source[byte] & 0xC0) != 0x80) index++;
        }
        while (byte < length && ((unsigned char)source[byte] & 0xC0) == 0x80) byte++;
        last_byte = byte;
    }
    int32_t needle_len = str_len(needle), span = last_byte - first_byte;
    if (needle_len == 0) return mode == 2 ? (double)last - first + 1
                                            : (mode == 1 ? last : first);
    const char *hay = source + first_byte, *pattern = str_ptr(needle);
    if (mode == 2) {
        int32_t hits = 0;
        for (int32_t cursor = 0; cursor <= span - needle_len;) {
            int32_t hit = str_search(hay, span, pattern, needle_len, cursor);
            if (hit < 0) break;
            hits++;
            cursor = hit + needle_len;
        }
        return hits;
    }
    int32_t found = mode == 1 ? str_rsearch(hay, span, pattern, needle_len, span)
                              : str_search(hay, span, pattern, needle_len, 0);
    if (found < 0) return -1;
    return first + (chars == length ? found : count_characters(hay, found));
}

/* ------------------------------------------------------------- rewriting */

/* ------------------------------------------------------------ case mapping */

/* `.upper()` and `.lower()` follow CPython, which means real Unicode case
 * mapping rather than the a-z shift these used to do. The tables in
 * `case_tables.h` are generated from CPython's own database, so the two agree by
 * construction; `tests/cases/strings_utf8.py` sweeps every code point to check it.
 *
 * Case mapping is not a per-byte operation and not even length-preserving:
 * `ß` uppercases to `SS` and `İ` lowercases to two code points, so the result is
 * sized in a counting pass and filled in a second, the way `replace` is.
 *
 * Bytes that are not valid UTF-8 pass through untouched. pyib strings are byte
 * strings underneath -- `Path.open()` reads arbitrary files into one -- so
 * mangling them would be worse than leaving them alone. */

/* Decode one code point at `i`. Returns the bytes consumed, and 1 with `*cp`
 * set to the raw byte for anything that is not well-formed UTF-8. */
static int32_t utf8_decode(const char *s, int32_t length, int32_t i, uint32_t *cp) {
    unsigned char lead = (unsigned char)s[i];
    int32_t extra;
    uint32_t value;
    if (lead < 0x80) {
        *cp = lead;
        return 1;
    } else if ((lead & 0xE0) == 0xC0) {
        extra = 1;
        value = lead & 0x1Fu;
    } else if ((lead & 0xF0) == 0xE0) {
        extra = 2;
        value = lead & 0x0Fu;
    } else if ((lead & 0xF8) == 0xF0) {
        extra = 3;
        value = lead & 0x07u;
    } else {
        *cp = lead;
        return 1;
    }
    if (i + extra >= length) {
        *cp = lead;
        return 1;
    }
    for (int32_t k = 1; k <= extra; k++) {
        unsigned char byte = (unsigned char)s[i + k];
        if ((byte & 0xC0) != 0x80) {
            *cp = lead;
            return 1;
        }
        value = (value << 6) | (byte & 0x3Fu);
    }
    *cp = value;
    return extra + 1;
}

/* --------------------------------------------------------------- ord, chr */

/* The code-point helpers are defined below (they sit with the case mapping
 * that uses them); these two only need the signatures. */
static int32_t utf8_decode(const char *s, int32_t length, int32_t i, uint32_t *cp);
static int32_t utf8_encode(char *out, uint32_t cp);

/* `ord(s)`: the code point of a single character, as an int payload. A string
 * of any other length is a TypeError in CPython, which the runtime cannot
 * raise -- so it traps, with the message CPython would have given.
 *
 * The decode is the same helper the case mapping and `pyib_str_char_at` walk
 * with, and `ord(chr(i))` round-trips for exactly the code points `chr`
 * accepts -- the two share the boundary checks by construction. */
double pyib_str_ord(double id) {
    const char *bytes = pyib_str_buffer(id);
    int32_t length = pyib_str_length(id);
    if (length == 0) {
        pyib_trap_math("ord() expected a character, but got string of length 0");
    }
    uint32_t cp;
    int32_t width = utf8_decode(bytes, length, 0, &cp);
    if (width != length) {
        pyib_trap_math("ord() expected a character, but got a string of length 1");
    }
    return (double)cp;
}

/* `chr(i)`: the one-character string for a code point, as a fresh string id.
 * The accepted range is CPython's: 0..0x10FFFF, surrogates refused. */
double pyib_str_chr(double value) {
    int32_t cp = (int32_t)value;
    if (cp < 0 || cp > 0x10FFFF || (cp >= 0xD800 && cp <= 0xDFFF)) {
        pyib_trap_math("chr() arg not in range(0x110000)");
    }
    char buffer[4];
    int32_t width = utf8_encode(buffer, (uint32_t)cp);
    return pyib_str_new(buffer, width);
}

/* Encode `cp`, or measure it when `out` is NULL. */
static int32_t utf8_encode(char *out, uint32_t cp) {
    if (cp < 0x80) {
        if (out) {
            out[0] = (char)cp;
        }
        return 1;
    }
    if (cp < 0x800) {
        if (out) {
            out[0] = (char)(0xC0 | (cp >> 6));
            out[1] = (char)(0x80 | (cp & 0x3F));
        }
        return 2;
    }
    if (cp < 0x10000) {
        if (out) {
            out[0] = (char)(0xE0 | (cp >> 12));
            out[1] = (char)(0x80 | ((cp >> 6) & 0x3F));
            out[2] = (char)(0x80 | (cp & 0x3F));
        }
        return 3;
    }
    if (out) {
        out[0] = (char)(0xF0 | (cp >> 18));
        out[1] = (char)(0x80 | ((cp >> 12) & 0x3F));
        out[2] = (char)(0x80 | ((cp >> 6) & 0x3F));
        out[3] = (char)(0x80 | (cp & 0x3F));
    }
    return 4;
}

/* Which case table a mapping reads. `CASE_TITLE` is not
 * `CASE_UPPER`: U+01C4 uppercases to itself and titlecases to U+01C5, and
 * `.title()` and `.capitalize()` want the second answer. */
typedef enum { CASE_LOWER, CASE_UPPER, CASE_TITLE, CASE_FOLD } pyib_case_dir;

/* One code point's replacement. Writes to `out` when it is not NULL and returns
 * the byte count either way, so the sizing and filling passes cannot disagree. */
static int32_t map_case(char *out, uint32_t cp, pyib_case_dir dir) {
    const uint32_t *exp_cp = dir == CASE_UPPER ? pyib_upper_exp_cp
        : dir == CASE_TITLE ? pyib_title_exp_cp
        : dir == CASE_FOLD ? pyib_casefold_exp_cp
        : pyib_lower_exp_cp;
    const uint16_t *exp_offset = dir == CASE_UPPER ? pyib_upper_exp_offset
        : dir == CASE_TITLE ? pyib_title_exp_offset
        : dir == CASE_FOLD ? pyib_casefold_exp_offset
        : pyib_lower_exp_offset;
    const uint8_t *exp_len = dir == CASE_UPPER ? pyib_upper_exp_len
        : dir == CASE_TITLE ? pyib_title_exp_len
        : dir == CASE_FOLD ? pyib_casefold_exp_len
        : pyib_lower_exp_len;
    const uint8_t *exp_bytes = dir == CASE_UPPER ? pyib_upper_exp_bytes
        : dir == CASE_TITLE ? pyib_title_exp_bytes
        : dir == CASE_FOLD ? pyib_casefold_exp_bytes
        : pyib_lower_exp_bytes;
    int32_t exp_count = dir == CASE_UPPER ? PYIB_UPPER_EXPANSIONS
        : dir == CASE_TITLE ? PYIB_TITLE_EXPANSIONS
        : dir == CASE_FOLD ? PYIB_CASEFOLD_EXPANSIONS
        : PYIB_LOWER_EXPANSIONS;

    /* Expansions first: a code point in this table has no simple mapping. */
    for (int32_t i = 0; i < exp_count; i++) {
        if (exp_cp[i] == cp) {
            if (out) {
                memcpy(out, exp_bytes + exp_offset[i], exp_len[i]);
            }
            return exp_len[i];
        }
    }

    const uint32_t *start = dir == CASE_UPPER ? pyib_upper_start
        : dir == CASE_TITLE ? pyib_title_start
        : dir == CASE_FOLD ? pyib_casefold_start
        : pyib_lower_start;
    const uint16_t *count = dir == CASE_UPPER ? pyib_upper_count
        : dir == CASE_TITLE ? pyib_title_count
        : dir == CASE_FOLD ? pyib_casefold_count
        : pyib_lower_count;
    const int32_t *delta = dir == CASE_UPPER ? pyib_upper_delta
        : dir == CASE_TITLE ? pyib_title_delta
        : dir == CASE_FOLD ? pyib_casefold_delta
        : pyib_lower_delta;
    int32_t lo = 0;
    int32_t hi = (dir == CASE_UPPER ? PYIB_UPPER_RANGES
        : dir == CASE_TITLE ? PYIB_TITLE_RANGES
        : dir == CASE_FOLD ? PYIB_CASEFOLD_RANGES
        : PYIB_LOWER_RANGES) - 1;
    while (lo <= hi) {
        int32_t mid = lo + (hi - lo) / 2;
        if (cp < start[mid]) {
            hi = mid - 1;
        } else if (cp >= start[mid] + count[mid]) {
            lo = mid + 1;
        } else {
            return utf8_encode(out, (uint32_t)((int32_t)cp + delta[mid]));
        }
    }
    return utf8_encode(out, cp);
}

static bool in_ranges(uint32_t cp, const uint32_t *start, const uint32_t *end, int32_t count) {
    int32_t lo = 0;
    int32_t hi = count - 1;
    while (lo <= hi) {
        int32_t mid = lo + (hi - lo) / 2;
        if (cp < start[mid]) {
            hi = mid - 1;
        } else if (cp > end[mid]) {
            lo = mid + 1;
        } else {
            return true;
        }
    }
    return false;
}

#define PYIB_CASED(cp) in_ranges((cp), pyib_cased_start, pyib_cased_end, PYIB_CASED_RANGES)
#define PYIB_IGNORABLE(cp) \
    in_ranges((cp), pyib_ignorable_start, pyib_ignorable_end, PYIB_IGNORABLE_RANGES)

/* Greek capital sigma is the one character in Unicode whose *lowercase* depends
 * on its neighbours: it becomes final sigma at the end of a word and ordinary
 * sigma inside one, so `"ΣΊΣΥΦΟΣ".lower()` is `σίσυφος` and not `σίσυφοσ`.
 *
 * Unicode states the condition as: preceded by a cased letter and then any
 * number of case-ignorable characters, and *not* followed by any number of
 * case-ignorable characters and then a cased letter. `preceded` is accumulated
 * by the caller as it walks; the lookahead is here.
 *
 * A per-character test cannot see this, which is why the sweep in
 * `tests/fuzz_case.py` missed it and a fixed test with a whole Greek word did
 * not. */
static bool final_sigma(const char *source, int32_t length, int32_t after, bool preceded) {
    if (!preceded) {
        return false;
    }
    for (int32_t i = after; i < length;) {
        uint32_t cp;
        i += utf8_decode(source, length, i, &cp);
        if (PYIB_IGNORABLE(cp)) {
            continue;
        }
        return !PYIB_CASED(cp);
    }
    return true;
}

/* Case-map a string whose bytes are all ASCII, or return NULL if one is not.
 *
 * The general path below is correct and expensive: per code point it decodes
 * UTF-8, walks the expansion table looking for a code point with no simple
 * mapping, then binary-searches the range table, the cased table and the
 * case-ignorable table -- and does the whole thing twice, once to size the
 * output and once to fill it. On `"alpha".upper()` that was ~890ns, which made
 * `.upper()` alone 134ms of `benchmark_strings`'s 246ms, more than half.
 *
 * None of it can fire on ASCII. Every ASCII letter has a simple one-byte
 * mapping, no expansion in either table is reachable from a code point under
 * 0x80, and final sigma needs U+03A3. So the output length equals the input
 * length, the sizing pass has nothing to discover, and the mapping is a byte
 * test -- one pass and one allocation. Its non-ASCII early exit prevents
 * auto-vectorisation, so NEON and SSE2 handle full blocks explicitly below.
 *
 * The scan for a non-ASCII byte is folded into the same pass rather than run
 * first: bailing out mid-way costs one `free` on a path that then does the full
 * decode anyway, which is cheaper than reading every string twice to find out
 * that the common case was the common case.
 */
#if defined(__aarch64__)
static char *map_case_ascii_neon(const char *source, int32_t length, bool upper) {
    char *buffer = pyib_str_alloc(length + 1);
    int32_t i = 0;
    const uint8x16_t first = vdupq_n_u8(upper ? 'a' : 'A');
    for (; length - i >= 16; i += 16) {
        uint8x16_t bytes = vld1q_u8((const uint8_t *)source + i);
        if (vmaxvq_u8(bytes) >= 0x80) {
            str_free(buffer);
            return NULL;
        }
        uint8x16_t letters = vcleq_u8(vsubq_u8(bytes, first), vdupq_n_u8(25));
        vst1q_u8((uint8_t *)buffer + i,
                 veorq_u8(bytes, vandq_u8(letters, vdupq_n_u8(32))));
    }
    for (; i < length; i++) {
        unsigned char byte = (unsigned char)source[i];
        if (byte >= 0x80) {
            str_free(buffer);
            return NULL;
        }
        buffer[i] = upper ? (char)(byte >= 'a' && byte <= 'z' ? byte - 32 : byte)
                          : (char)(byte >= 'A' && byte <= 'Z' ? byte + 32 : byte);
    }
    return buffer;
}
#endif

#if defined(__SSE2__)
/* Callers check the high bits before using these signed ASCII comparisons. */
static inline __m128i ascii_range_sse2(__m128i bytes, int low, int high) {
    return _mm_and_si128(_mm_cmpgt_epi8(bytes, _mm_set1_epi8((char)(low - 1))),
                         _mm_cmpgt_epi8(_mm_set1_epi8((char)(high + 1)), bytes));
}
#endif

static char *map_case_ascii(const char *source, int32_t length, bool upper) {
#if defined(__aarch64__)
    if (length >= 16) return map_case_ascii_neon(source, length, upper);
#endif
    char *buffer = pyib_str_alloc(length + 1);
    int32_t i = 0;
#if defined(__SSE2__)
    for (; length - i >= 16; i += 16) {
        __m128i bytes = _mm_loadu_si128((const __m128i *)(source + i));
        if (_mm_movemask_epi8(bytes) != 0) {
            str_free(buffer);
            return NULL;
        }
        __m128i letters = ascii_range_sse2(bytes, upper ? 'a' : 'A', upper ? 'z' : 'Z');
        _mm_storeu_si128((__m128i *)(buffer + i),
                        _mm_xor_si128(bytes, _mm_and_si128(letters, _mm_set1_epi8(32))));
    }
#endif
    for (; i < length; i++) {
        unsigned char byte = (unsigned char)source[i];
        if (byte >= 0x80) {
            str_free(buffer);
            return NULL;
        }
        if (upper) {
            buffer[i] = (char)(byte >= 'a' && byte <= 'z' ? byte - 32 : byte);
        } else {
            buffer[i] = (char)(byte >= 'A' && byte <= 'Z' ? byte + 32 : byte);
        }
    }
    return buffer;
}

static double map_case_string(double subject, bool upper) {
    int32_t length = str_len(subject);
    const char *source = str_ptr(subject);

    char *ascii = map_case_ascii(source, length, upper);
    if (ascii != NULL) {
        return pyib_str_adopt(ascii, length);
    }

    /* Both passes have to make the same decision for every character, so the
     * sigma context is recomputed identically rather than remembered. */
    int32_t total = 0;
    bool preceded = false;
    for (int32_t i = 0; i < length;) {
        uint32_t cp;
        int32_t width = utf8_decode(source, length, i, &cp);
        i += width;
        if (!upper && cp == 0x3A3 && final_sigma(source, length, i, preceded)) {
            total += utf8_encode(NULL, 0x3C2);
        } else {
            total += map_case(NULL, cp, upper ? CASE_UPPER : CASE_LOWER);
        }
        if (!PYIB_IGNORABLE(cp)) {
            preceded = PYIB_CASED(cp);
        }
    }

    char *buffer = pyib_str_alloc(total + 1);
    int32_t out = 0;
    preceded = false;
    for (int32_t i = 0; i < length;) {
        uint32_t cp;
        int32_t width = utf8_decode(source, length, i, &cp);
        i += width;
        if (!upper && cp == 0x3A3 && final_sigma(source, length, i, preceded)) {
            out += utf8_encode(buffer + out, 0x3C2);
        } else {
            out += map_case(buffer + out, cp, upper ? CASE_UPPER : CASE_LOWER);
        }
        if (!PYIB_IGNORABLE(cp)) {
            preceded = PYIB_CASED(cp);
        }
    }
    return pyib_str_adopt(buffer, total);
}

double pyib_str_lower(double subject) {
    return map_case_string(subject, false);
}

double pyib_str_upper(double subject) {
    return map_case_string(subject, true);
}

/* New strings must have independent storage even when no character changes:
 * callers track these methods as fresh allocations. */
double pyib_str_casefold(double subject) {
    const char *source = str_ptr(subject);
    int32_t length = str_len(subject);
    char *ascii = map_case_ascii(source, length, false);
    if (ascii != NULL) return pyib_str_adopt(ascii, length);
    int64_t total = 0;
    for (int32_t i = 0; i < length;) {
        uint32_t cp;
        int32_t width = utf8_decode(source, length, i, &cp);
        total += width == 1 && cp >= 0x80 ? 1 : map_case(NULL, cp, CASE_FOLD);
        i += width;
    }
    if (total >= INT32_MAX) {
        fprintf(stderr, "pyib: str.casefold result exceeds native string size\n");
        exit(1);
    }
    char *buffer = pyib_str_alloc((int32_t)total + 1);
    int32_t out = 0;
    for (int32_t i = 0; i < length;) {
        uint32_t cp;
        int32_t width = utf8_decode(source, length, i, &cp);
        if (width == 1 && cp >= 0x80) buffer[out++] = source[i];
        else out += map_case(buffer + out, cp, CASE_FOLD);
        i += width;
    }
    return pyib_str_adopt(buffer, (int32_t)total);
}

double pyib_str_isidentifier(double subject) {
    const char *source = str_ptr(subject);
    int32_t length = str_len(subject);
    if (length == 0) return 0;
    for (int32_t i = 0; i < length;) {
        uint32_t cp;
        int32_t width = utf8_decode(source, length, i, &cp);
        if ((width == 1 && cp >= 0x80) || (width == 2 && cp < 0x80)
            || (width == 3 && (cp < 0x800 || (cp >= 0xD800 && cp <= 0xDFFF)))
            || (width == 4 && (cp < 0x10000 || cp > 0x10FFFF))) return 0;
        bool valid = i == 0
            ? in_ranges(cp, pyib_xid_start_start, pyib_xid_start_end, PYIB_XID_START_RANGES)
            : in_ranges(cp, pyib_xid_continue_start, pyib_xid_continue_end, PYIB_XID_CONTINUE_RANGES);
        if (!valid) return 0;
        i += width;
    }
    return 1;
}

/* A column counts code points, including combining and wide characters.
 * Only CR/LF reset it; other control characters occupy one column in Python. */
double pyib_str_expandtabs(double subject, int32_t tabsize) {
    const char *source = str_ptr(subject);
    int32_t length = str_len(subject);
    int64_t total = 0, column = 0;
    for (int32_t i = 0; i < length;) {
        uint32_t cp;
        int32_t width = utf8_decode(source, length, i, &cp);
        if (cp == '\t') {
            int64_t spaces = tabsize > 0 ? tabsize - column % tabsize : 0;
            total += spaces;
            column += spaces;
        } else {
            total += width;
            column = cp == '\r' || cp == '\n' ? 0 : column + 1;
        }
        if (total >= INT32_MAX) {
            fprintf(stderr, "pyib: str.expandtabs result exceeds native string size\n");
            exit(1);
        }
        i += width;
    }
    char *buffer = pyib_str_alloc((int32_t)total + 1);
    int32_t out = 0;
    column = 0;
    for (int32_t i = 0; i < length;) {
        uint32_t cp;
        int32_t width = utf8_decode(source, length, i, &cp);
        if (cp == '\t') {
            int32_t spaces = tabsize > 0 ? (int32_t)(tabsize - column % tabsize) : 0;
            memset(buffer + out, ' ', (size_t)spaces);
            out += spaces;
            column += spaces;
        } else {
            memcpy(buffer + out, source + i, (size_t)width);
            out += width;
            column = cp == '\r' || cp == '\n' ? 0 : column + 1;
        }
        i += width;
    }
    return pyib_str_adopt(buffer, (int32_t)total);
}

static int32_t translate_lookup(double table, int32_t table_tag, uint32_t cp,
                                double *out_val, int32_t *out_tag) {
    if (table_tag == PYIB_TAG_DICT) {
        int32_t found = pyib_dict_find(table, (double)cp, PYIB_TAG_INT);
        if (found < 0) return 0;
        int32_t id = pyib_dict_index(table);
        *out_val = pyib_dict_values[id][found];
        *out_tag = pyib_dict_value_tags[id][found];
        return 1;
    }
    if (table_tag == PYIB_TAG_LIST || table_tag == PYIB_TAG_TUPLE) {
        int32_t row = pyib_list_index(table);
        if ((int64_t)cp >= (int64_t)pyib_list_lengths[row]) return 0;
        *out_val = pyib_list_value_ptrs[row][cp];
        *out_tag = pyib_list_tag_ptrs[row][cp];
        return 1;
    }
    fprintf(stderr, "pyib: str.translate() table must be a dict, list, or tuple\n");
    exit(1);
}

double pyib_str_translate(double subject, double table, int32_t table_tag) {
    const char *source = str_ptr(subject);
    int32_t length = str_len(subject);
    int64_t total = 0;
    for (int32_t i = 0; i < length;) {
        uint32_t cp;
        int32_t width = utf8_decode(source, length, i, &cp);
        double mapped_val = 0;
        int32_t mapped_tag = PYIB_TAG_NONE;
        if (translate_lookup(table, table_tag, cp, &mapped_val, &mapped_tag)) {
            if (mapped_tag == PYIB_TAG_NONE) {
                /* deleted */
            } else if (mapped_tag == PYIB_TAG_INT || mapped_tag == PYIB_TAG_BOOL) {
                int64_t code = (int64_t)mapped_val;
                if (code < 0 || code > 0x10FFFF) {
                    fprintf(stderr, "pyib: str.translate() character mapping must be in range(0x110000)\n");
                    exit(1);
                }
                char tmp[4];
                total += utf8_encode(tmp, (uint32_t)code);
            } else if (mapped_tag == PYIB_TAG_STRING) {
                total += str_len(mapped_val);
            } else {
                fprintf(stderr, "pyib: str.translate() mapping value must be int, str, or None\n");
                exit(1);
            }
        } else {
            total += width;
        }
        if (total >= INT32_MAX) {
            fprintf(stderr, "pyib: str.translate result exceeds native string size\n");
            exit(1);
        }
        i += width;
    }
    char *buffer = pyib_str_alloc((int32_t)total + 1);
    int32_t out = 0;
    for (int32_t i = 0; i < length;) {
        uint32_t cp;
        int32_t width = utf8_decode(source, length, i, &cp);
        double mapped_val = 0;
        int32_t mapped_tag = PYIB_TAG_NONE;
        if (translate_lookup(table, table_tag, cp, &mapped_val, &mapped_tag)) {
            if (mapped_tag == PYIB_TAG_NONE) {
                /* deleted */
            } else if (mapped_tag == PYIB_TAG_INT || mapped_tag == PYIB_TAG_BOOL) {
                out += utf8_encode(buffer + out, (uint32_t)(int64_t)mapped_val);
            } else if (mapped_tag == PYIB_TAG_STRING) {
                int32_t rlen = str_len(mapped_val);
                if (rlen > 0) {
                    memcpy(buffer + out, str_ptr(mapped_val), (size_t)rlen);
                    out += rlen;
                }
            }
        } else {
            memcpy(buffer + out, source + i, (size_t)width);
            out += width;
        }
        i += width;
    }
    return pyib_str_adopt(buffer, (int32_t)total);
}

#define PYIB_UPPERCASE(cp) \
    in_ranges((cp), pyib_uppercase_start, pyib_uppercase_end, PYIB_UPPERCASE_RANGES)
#define PYIB_LOWERCASE(cp) \
    in_ranges((cp), pyib_lowercase_start, pyib_lowercase_end, PYIB_LOWERCASE_RANGES)

/* `.title()`, `.capitalize()` and `.swapcase()`, which are one walk apart.
 *
 * Each decides per code point which of the three tables to read, and the three
 * rules are CPython's, in `do_title`, `do_capitalize` and `do_swapcase`:
 *
 *   title       titlecase where the previous character was not *cased*,
 *               lowercase everywhere else
 *   capitalize  titlecase the first code point, lowercase the rest
 *   swapcase    uppercase what is lowercase, lowercase what is uppercase,
 *               and leave everything else -- which is not "cased, flipped":
 *               U+01C5 is cased and is neither, and swapcase does not touch it
 *
 * Titlecase rather than uppercase is the whole reason the third table exists;
 * `.title()` built on `.upper()` would answer U+01C4 where CPython answers
 * U+01C5, which is a wrong answer rather than a missing one.
 *
 * Lowercasing here goes through the same final-sigma rule `map_case_string`
 * uses, because CPython's `lower_ucs4` -- which is what all three reach for --
 * is the sigma-aware one. Two passes, sized then filled, deciding identically
 * because both recompute rather than remember. */
typedef enum { WALK_TITLE, WALK_CAPITALIZE, WALK_SWAPCASE } pyib_case_walk;

static double walk_case_string(double subject, pyib_case_walk walk) {
    int32_t length = str_len(subject);
    const char *source = str_ptr(subject);

    int32_t total = 0;
    for (int32_t pass = 0; pass < 2; pass++) {
        char *buffer = NULL;
        if (pass == 1) {
            buffer = pyib_str_alloc(total + 1);
        }
        int32_t out = 0;
        bool preceded = false;      /* the previous code point was cased */
        bool previous_cased = false; /* what `.title()` branches on */
        bool first = true;
        for (int32_t i = 0; i < length;) {
            uint32_t cp;
            int32_t width = utf8_decode(source, length, i, &cp);
            i += width;

            pyib_case_dir dir;
            bool copy = false;
            if (walk == WALK_SWAPCASE) {
                if (PYIB_UPPERCASE(cp)) {
                    dir = CASE_LOWER;
                } else if (PYIB_LOWERCASE(cp)) {
                    dir = CASE_UPPER;
                } else {
                    dir = CASE_LOWER;
                    copy = true;
                }
            } else if (walk == WALK_CAPITALIZE) {
                dir = first ? CASE_TITLE : CASE_LOWER;
            } else {
                dir = previous_cased ? CASE_LOWER : CASE_TITLE;
            }

            int32_t wrote;
            if (copy) {
                wrote = utf8_encode(pass == 1 ? buffer + out : NULL, cp);
            } else if (dir == CASE_LOWER && cp == 0x3A3 &&
                       final_sigma(source, length, i, preceded)) {
                wrote = utf8_encode(pass == 1 ? buffer + out : NULL, 0x3C2);
            } else {
                wrote = map_case(pass == 1 ? buffer + out : NULL, cp, dir);
            }
            out += wrote;

            previous_cased = PYIB_CASED(cp);
            if (!PYIB_IGNORABLE(cp)) {
                preceded = PYIB_CASED(cp);
            }
            first = false;
        }
        if (pass == 0) {
            total = out;
        } else {
            return pyib_str_adopt(buffer, total);
        }
    }
    return subject; /* unreachable */
}

double pyib_str_title(double subject) {
    return walk_case_string(subject, WALK_TITLE);
}

double pyib_str_capitalize(double subject) {
    return walk_case_string(subject, WALK_CAPITALIZE);
}

double pyib_str_swapcase(double subject) {
    return walk_case_string(subject, WALK_SWAPCASE);
}

#define PYIB_ALPHA(cp) in_ranges((cp), pyib_alpha_start, pyib_alpha_end, PYIB_ALPHA_RANGES)
#define PYIB_DECIMAL(cp) \
    in_ranges((cp), pyib_decimal_start, pyib_decimal_end, PYIB_DECIMAL_RANGES)
#define PYIB_DIGIT(cp) in_ranges((cp), pyib_digit_start, pyib_digit_end, PYIB_DIGIT_RANGES)
#define PYIB_NUMERIC(cp) \
    in_ranges((cp), pyib_numeric_start, pyib_numeric_end, PYIB_NUMERIC_RANGES)
#define PYIB_SPACE(cp) in_ranges((cp), pyib_space_start, pyib_space_end, PYIB_SPACE_RANGES)
#define PYIB_PRINTABLE(cp) \
    in_ranges((cp), pyib_printable_start, pyib_printable_end, PYIB_PRINTABLE_RANGES)

/* The `str.is*()` family. Eleven methods and three rules between them.
 *
 * MOST are "every character has the property, and there is at least one" --
 * `isalpha`, `isdecimal`, `isdigit`, `isnumeric`, `isalnum`, `isspace`. The
 * empty string is false for all of these, which is the "at least one" half
 * doing the work and is easy to get wrong by writing the obvious loop.
 *
 * TWO are about *cased* characters rather than all of them: `islower` and
 * `isupper` ask that there be at least one cased character and that none of
 * them is of the other case. A digit does not make `"a1".islower()` false, and
 * a titlecase letter -- cased, neither upper nor lower -- makes both false.
 *
 * `istitle` is its own rule: every cased character must be uppercase-or-title
 * where the previous character was not cased, and lowercase where it was, with
 * at least one cased character somewhere.
 *
 * TWO are true for the empty string, and are the only two: `isascii` and
 * `isprintable`. That is not an oversight in CPython -- both are "nothing here
 * violates it" rather than "something here satisfies it" -- and a shared
 * helper that assumed otherwise would answer False for `"".isascii()`.
 *
 * `isidentifier` is deliberately not here: it is a grammar question over
 * XID_Start and XID_Continue rather than a character class, and a version that
 * approximated it would be a wrong answer rather than a missing method. */
typedef enum {
    IS_ALPHA,
    IS_DECIMAL,
    IS_DIGIT,
    IS_NUMERIC,
    IS_ALNUM,
    IS_SPACE,
    IS_LOWER,
    IS_UPPER,
    IS_TITLE,
    IS_ASCII,
    IS_PRINTABLE
} pyib_str_class;

static bool class_holds(uint32_t cp, pyib_str_class which) {
    switch (which) {
        case IS_ALPHA: return PYIB_ALPHA(cp);
        case IS_DECIMAL: return PYIB_DECIMAL(cp);
        case IS_DIGIT: return PYIB_DIGIT(cp);
        case IS_NUMERIC: return PYIB_NUMERIC(cp);
        /* CPython's `isalnum` is the union of the four, not a table of its
         * own: a character counts if any one of alpha, decimal, digit or
         * numeric does. */
        case IS_ALNUM:
            return PYIB_ALPHA(cp) || PYIB_DECIMAL(cp) || PYIB_DIGIT(cp) || PYIB_NUMERIC(cp);
        case IS_SPACE: return PYIB_SPACE(cp);
        case IS_ASCII: return cp < 0x80;
        case IS_PRINTABLE: return PYIB_PRINTABLE(cp);
        default: return false;
    }
}

static double classify_string(double subject, pyib_str_class which) {
    int32_t length = str_len(subject);
    const char *source = str_ptr(subject);

    /* Unlike the Unicode predicates, ASCII membership is a property of bytes.
     * No decoder is needed, including for the scalar tail and other targets. */
    int32_t i = 0;
    if (which == IS_ASCII) {
#if defined(__aarch64__)
        for (; length - i >= 16; i += 16) {
            if (vmaxvq_u8(vld1q_u8((const uint8_t *)source + i)) >= 0x80) return 0.0;
        }
#elif defined(__SSE2__)
        for (; length - i >= 16; i += 16) {
            if (_mm_movemask_epi8(_mm_loadu_si128((const __m128i *)(source + i))) != 0) {
                return 0.0;
            }
        }
#endif
        for (; i < length; i++) {
            if ((unsigned char)source[i] >= 0x80) return 0.0;
        }
        return 1.0;
    }
    /* Only isprintable remains vacuously true here. */
    if (length == 0) return which == IS_PRINTABLE ? 1.0 : 0.0;

    bool any_cased = false;
    bool previous_cased = false;
#if defined(__aarch64__)
    /* Consume whole ASCII blocks, then resume the Unicode walk at exactly the
     * first unconsumed byte. A non-ASCII block is not partially consumed: it
     * can contain a multibyte code point or a Unicode titlecase letter. */
    for (; length - i >= 16; i += 16) {
        uint8x16_t bytes = vld1q_u8((const uint8_t *)source + i);
        if (vmaxvq_u8(bytes) >= 0x80) break;
        uint8x16_t valid;
        switch (which) {
        case IS_ALPHA:
            valid = vcleq_u8(vsubq_u8(vorrq_u8(bytes, vdupq_n_u8(32)),
                                     vdupq_n_u8('a')), vdupq_n_u8(25));
            break;
        case IS_DECIMAL:
        case IS_DIGIT:
        case IS_NUMERIC:
            valid = vcleq_u8(vsubq_u8(bytes, vdupq_n_u8('0')), vdupq_n_u8(9));
            break;
        case IS_ALNUM:
            valid = vorrq_u8(
                vcleq_u8(vsubq_u8(vorrq_u8(bytes, vdupq_n_u8(32)),
                                  vdupq_n_u8('a')), vdupq_n_u8(25)),
                vcleq_u8(vsubq_u8(bytes, vdupq_n_u8('0')), vdupq_n_u8(9)));
            break;
        case IS_SPACE:
            /* Python includes ASCII separators 0x1C..0x1F as whitespace. */
            valid = vorrq_u8(vceqq_u8(bytes, vdupq_n_u8(' ')), vorrq_u8(
                vcleq_u8(vsubq_u8(bytes, vdupq_n_u8(9)), vdupq_n_u8(4)),
                vcleq_u8(vsubq_u8(bytes, vdupq_n_u8(28)), vdupq_n_u8(3))));
            break;
        case IS_PRINTABLE:
            valid = vcleq_u8(vsubq_u8(bytes, vdupq_n_u8(32)), vdupq_n_u8(94));
            break;
        case IS_LOWER:
        case IS_UPPER:
        case IS_TITLE: {
            uint8x16_t lower = vcleq_u8(vsubq_u8(bytes, vdupq_n_u8('a')), vdupq_n_u8(25));
            uint8x16_t upper = vcleq_u8(vsubq_u8(bytes, vdupq_n_u8('A')), vdupq_n_u8(25));
            uint8x16_t cased = vorrq_u8(lower, upper);
            any_cased |= vmaxvq_u8(cased) != 0;
            if (which == IS_TITLE) {
                /* Lane 0 inherits the preceding block's final character;
                 * every other lane inherits the character immediately left. */
                uint8x16_t preceding = vextq_u8(
                    vdupq_n_u8(previous_cased ? 255 : 0), cased, 15);
                valid = vmvnq_u8(vorrq_u8(vandq_u8(upper, preceding),
                                          vbicq_u8(lower, preceding)));
                previous_cased = vgetq_lane_u8(cased, 15) != 0;
            } else {
                valid = vmvnq_u8(which == IS_LOWER ? upper : lower);
            }
            break;
        }
        default:
            /* IS_ASCII returned above; keep the switch exhaustive. */
            valid = vdupq_n_u8(255);
            break;
        }
        if (vminvq_u8(valid) == 0) return 0.0;
    }
#elif defined(__SSE2__)
    /* Leave a non-ASCII block entirely unconsumed so the Unicode walker
     * inherits exactly the state of the preceding complete ASCII blocks. */
    if (length >= 16) {
        for (; length - i >= 16; i += 16) {
            __m128i bytes = _mm_loadu_si128((const __m128i *)(source + i));
            if (_mm_movemask_epi8(bytes) != 0) break;
            __m128i valid;
            switch (which) {
            case IS_ALPHA:
                valid = ascii_range_sse2(_mm_or_si128(bytes, _mm_set1_epi8(32)), 'a', 'z');
                break;
            case IS_DECIMAL:
            case IS_DIGIT:
            case IS_NUMERIC:
                valid = ascii_range_sse2(bytes, '0', '9');
                break;
            case IS_ALNUM:
                valid = _mm_or_si128(
                    ascii_range_sse2(_mm_or_si128(bytes, _mm_set1_epi8(32)), 'a', 'z'),
                    ascii_range_sse2(bytes, '0', '9'));
                break;
            case IS_SPACE:
                /* Python includes the ASCII separators 0x1C..0x1F. */
                valid = _mm_or_si128(_mm_cmpeq_epi8(bytes, _mm_set1_epi8(' ')),
                    _mm_or_si128(ascii_range_sse2(bytes, 9, 13),
                                 ascii_range_sse2(bytes, 28, 31)));
                break;
            case IS_PRINTABLE:
                valid = ascii_range_sse2(bytes, 32, 126);
                break;
            case IS_LOWER:
            case IS_UPPER:
            case IS_TITLE: {
                uint32_t lower = (uint32_t)_mm_movemask_epi8(ascii_range_sse2(bytes, 'a', 'z'));
                uint32_t upper = (uint32_t)_mm_movemask_epi8(ascii_range_sse2(bytes, 'A', 'Z'));
                uint32_t cased = lower | upper;
                any_cased |= cased != 0;
                if (which == IS_TITLE) {
                    /* Bit k describes byte k. Shifting by one gives every byte
                     * its left neighbor's state; bit 0 inherits the prior block.
                     * Punctuation resets state, including NUL and ASCII digits. */
                    uint32_t preceding = (cased << 1) | (uint32_t)previous_cased;
                    if ((upper & preceding) || (lower & ~preceding)) return 0.0;
                    previous_cased = (cased & 0x8000) != 0;
                } else if (which == IS_LOWER ? upper != 0 : lower != 0) {
                    return 0.0;
                }
                continue;
            }
            default:
                /* IS_ASCII returned above. */
                valid = _mm_set1_epi8(-1);
                break;
            }
            if (_mm_movemask_epi8(valid) != 0xFFFF) return 0.0;
        }
    }
#endif

    if (which == IS_LOWER || which == IS_UPPER) {
        for (; i < length;) {
            uint32_t cp;
            i += utf8_decode(source, length, i, &cp);
            bool upper = PYIB_UPPERCASE(cp);
            bool lower = PYIB_LOWERCASE(cp);
            if (!upper && !lower) {
                /* Not cased in the sense this asks about -- a digit, a space,
                 * or a titlecase letter -- so it neither helps nor hurts. */
                if (PYIB_CASED(cp)) {
                    return 0.0; /* titlecase: cased, and of neither case */
                }
                continue;
            }
            if (which == IS_LOWER ? upper : lower) {
                return 0.0;
            }
            any_cased = true;
        }
        return any_cased ? 1.0 : 0.0;
    }

    if (which == IS_TITLE) {
        for (; i < length;) {
            uint32_t cp;
            i += utf8_decode(source, length, i, &cp);
            bool upper = PYIB_UPPERCASE(cp);
            bool lower = PYIB_LOWERCASE(cp);
            bool titlecase = PYIB_CASED(cp) && !upper && !lower;
            if (upper || titlecase) {
                if (previous_cased) {
                    return 0.0;
                }
                any_cased = true;
                previous_cased = true;
            } else if (lower) {
                if (!previous_cased) {
                    return 0.0;
                }
                any_cased = true;
                previous_cased = true;
            } else {
                previous_cased = false;
            }
        }
        return any_cased ? 1.0 : 0.0;
    }

    for (; i < length;) {
        uint32_t cp;
        i += utf8_decode(source, length, i, &cp);
        if (!class_holds(cp, which)) {
            return 0.0;
        }
    }
    return 1.0;
}

double pyib_str_isalpha(double s) { return classify_string(s, IS_ALPHA); }
double pyib_str_isdecimal(double s) { return classify_string(s, IS_DECIMAL); }
double pyib_str_isdigit(double s) { return classify_string(s, IS_DIGIT); }
double pyib_str_isnumeric(double s) { return classify_string(s, IS_NUMERIC); }
double pyib_str_isalnum(double s) { return classify_string(s, IS_ALNUM); }

/* One code point, for `re`: 0 is `\w` (alnum or `_`, CPython's
 * SRE_UNI_IS_WORD), 1 is `\d` (a decimal digit), 2 is `\s`. */
bool pyib_cp_is(uint32_t cp, int32_t which) {
    switch (which) {
        case 0: return cp == '_' || class_holds(cp, IS_ALNUM);
        case 1: return PYIB_DECIMAL(cp);
        default: return PYIB_SPACE(cp);
    }
}

/* The simple (one code point) lower or upper case of `cp`, for `re`'s
 * IGNORECASE: a character whose full mapping expands keeps itself. */
uint32_t pyib_cp_simple_case(uint32_t cp, bool upper) {
    char buffer[16];
    int32_t bytes = map_case(buffer, cp, upper ? CASE_UPPER : CASE_LOWER);
    uint32_t out;
    if (utf8_decode(buffer, bytes, 0, &out) != bytes) return cp;
    return out;
}
double pyib_str_isspace(double s) { return classify_string(s, IS_SPACE); }
double pyib_str_islower(double s) { return classify_string(s, IS_LOWER); }
double pyib_str_isupper(double s) { return classify_string(s, IS_UPPER); }
double pyib_str_istitle(double s) { return classify_string(s, IS_TITLE); }
double pyib_str_isascii(double s) { return classify_string(s, IS_ASCII); }
double pyib_str_isprintable(double s) { return classify_string(s, IS_PRINTABLE); }

/* For `repr()`, which lives in print.c and needs both of these but neither
 * table nor decoder: CPython escapes exactly the code points `isprintable()`
 * is false for, so the two have to agree by construction rather than by two
 * lists that drift. Returns the character's byte width and writes the code
 * point, so the caller can walk a string without a UTF-8 decoder of its own. */
int32_t pyib_next_code_point(const char *s, int32_t length, int32_t at, uint32_t *cp) {
    return utf8_decode(s, length, at, cp);
}

/* The ASCII whitespace str.strip() removes with no argument. */
static bool is_space(unsigned char byte) {
    return byte == ' ' || byte == '\t' || byte == '\n' || byte == '\r' || byte == 0x0b ||
           byte == 0x0c;
}

static bool in_chars(unsigned char byte, const char *chars, int32_t chars_len) {
    /* A linear scan: the argument is a handful of characters in every real use,
     * and a lookup table would cost more to build than the scan saves. */
    for (int32_t i = 0; i < chars_len; i++) {
        if ((unsigned char)chars[i] == byte) {
            return true;
        }
    }
    return false;
}

static double strip_impl(double subject, const char *chars, int32_t chars_len, bool use_chars,
                         bool left, bool right) {
    const char *source = str_ptr(subject);
    int32_t start = 0;
    int32_t end = str_len(subject);
    if (left) {
        while (start < end) {
            unsigned char byte = (unsigned char)source[start];
            if (!(use_chars ? in_chars(byte, chars, chars_len) : is_space(byte))) {
                break;
            }
            start++;
        }
    }
    if (right) {
        while (end > start) {
            unsigned char byte = (unsigned char)source[end - 1];
            if (!(use_chars ? in_chars(byte, chars, chars_len) : is_space(byte))) {
                break;
            }
            end--;
        }
    }
    return pyib_str_new(source + start, end - start);
}

double pyib_str_strip_ws(double subject, bool left, bool right) {
    return strip_impl(subject, NULL, 0, false, left, right);
}

double pyib_str_strip_chars(double subject, double chars, bool left, bool right) {
    return strip_impl(subject, str_ptr(chars), str_len(chars), true, left, right);
}

/* Bounded replacement, including insertion at Unicode character boundaries. */
double pyib_str_replace_count(double subject, double from, double to, int32_t limit) {
    const char *source = str_ptr(subject), *old = str_ptr(from), *replacement = str_ptr(to);
    int32_t length = str_len(subject), old_len = str_len(from), new_len = str_len(to);
    if (limit < 0) limit = INT32_MAX;
    int32_t hits = 0;
    if (old_len == 0) {
        int64_t positions = (int64_t)pyib_str_char_count(subject) + 1;
        hits = positions < limit ? (int32_t)positions : limit;
    } else {
        for (int32_t cursor = 0; hits < limit && cursor <= length - old_len;) {
            int32_t found = str_search(source, length, old, old_len, cursor);
            if (found < 0) break;
            hits++;
            cursor = found + old_len;
        }
    }
    int64_t total = (int64_t)length + (int64_t)hits * (new_len - old_len);
    if (total >= INT32_MAX) {
        fprintf(stderr, "pyib: str.replace result exceeds native string size\n");
        exit(1);
    }
    char *buffer = pyib_str_alloc((int32_t)total + 1);
    int32_t out = 0, cursor = 0;
    for (int32_t count = 0; count < hits; count++) {
        int32_t found = old_len ? str_search(source, length, old, old_len, cursor) : cursor;
        str_copy(buffer + out, source + cursor, (size_t)(found - cursor));
        out += found - cursor;
        str_copy(buffer + out, replacement, (size_t)new_len);
        out += new_len;
        cursor = found + old_len;
        if (old_len == 0 && cursor < length) {
            uint32_t cp;
            int32_t width = utf8_decode(source, length, cursor, &cp);
            str_copy(buffer + out, source + cursor, (size_t)width);
            cursor += width;
            out += width;
        }
    }
    str_copy(buffer + out, source + cursor, (size_t)(length - cursor));
    return pyib_str_adopt(buffer, (int32_t)total);
}

double pyib_str_replace(double subject, double from, double to) {
    return pyib_str_replace_count(subject, from, to, -1);
}

/* -------------------------------------------------- padding (center, ljust, rjust, zfill) */

/* The width is a *character* count, so the pad is `width - characters`, not
 * `width - bytes`. The pad argument is validated by `pad_impl`, which is the
 * only place the fill string is read, so a one-byte default can share the
 * space, and a pad argument of more than one character is the TypeError CPython
 * raises -- which the runtime cannot, so it traps with the same words. */
static double pad_impl(double subject, int32_t width, double pad, bool has_pad, int32_t left,
                       int32_t right) {
    int32_t chars = pyib_str_char_count(subject);
    if (width <= chars) {
        return pyib_str_new(str_ptr(subject), str_len(subject));
    }
    const char *pad_bytes;
    int32_t pad_len;
    if (has_pad) {
        pad_bytes = str_ptr(pad);
        pad_len = str_len(pad);
        if (pyib_str_char_count(pad) != 1) {
            pyib_trap_math("The fill character must be exactly one character long");
        }
    } else {
        pad_bytes = " ";
        pad_len = 1;
    }
    int32_t source_len = str_len(subject);
    int32_t total = source_len + (left + right) * pad_len;
    char *buffer = pyib_str_alloc(total + 1);
    int32_t out = 0;
    for (int32_t i = 0; i < left; i++) {
        str_copy(buffer + out, pad_bytes, (size_t)pad_len);
        out += pad_len;
    }
    str_copy(buffer + out, str_ptr(subject), (size_t)source_len);
    out += source_len;
    for (int32_t i = 0; i < right; i++) {
        str_copy(buffer + out, pad_bytes, (size_t)pad_len);
        out += pad_len;
    }
    return pyib_str_adopt(buffer, total);
}

/* `s.ljust(width[, fill])`. */
double pyib_str_ljust(double subject, int32_t width, bool has_pad, double pad) {
    int32_t chars = pyib_str_char_count(subject);
    if (width <= chars) {
        return pyib_str_new(str_ptr(subject), str_len(subject));
    }
    return pad_impl(subject, width, pad, has_pad, 0, width - chars);
}

/* `s.rjust(width[, fill])`. */
double pyib_str_rjust(double subject, int32_t width, bool has_pad, double pad) {
    int32_t chars = pyib_str_char_count(subject);
    if (width <= chars) {
        return pyib_str_new(str_ptr(subject), str_len(subject));
    }
    return pad_impl(subject, width, pad, has_pad, width - chars, 0);
}

/* `s.center(width[, fill])`. The left pad is `extra / 2` plus one more when
 * *both* the shortfall and the width are odd -- CPython's `left = extra / 2 +
 * (extra & width & 1)` -- so the surplus pad lands on the left, not the right. */
double pyib_str_center(double subject, int32_t width, bool has_pad, double pad) {
    int32_t chars = pyib_str_char_count(subject);
    if (width <= chars) {
        return pyib_str_new(str_ptr(subject), str_len(subject));
    }
    int32_t extra = width - chars;
    int32_t left = extra / 2 + (extra & width & 1);
    return pad_impl(subject, width, pad, has_pad, left, extra - left);
}

/* `s.zfill(width)`.
 *
 * The pad goes *after* a leading `+` or `-`, which is the rule in CPython's
 * source and not what the docstring says; both a bare `+` and a bare `-` get
 * their zeros. */
double pyib_str_zfill(double subject, int32_t width) {
    const char *source = str_ptr(subject);
    int32_t length = str_len(subject);
    if (width <= pyib_str_char_count(subject)) {
        return pyib_str_new(source, length);
    }
    int32_t leading = 0;
    if (length > 0 && (source[0] == '+' || source[0] == '-')) {
        leading = 1;
    }
    int32_t zeros = width - pyib_str_char_count(subject);
    int32_t total = length + zeros;
    char *buffer = pyib_str_alloc(total + 1);
    int32_t out = 0;
    if (leading) {
        buffer[out++] = source[0];
    }
    for (int32_t i = 0; i < zeros; i++) {
        buffer[out++] = '0';
    }
    str_copy(buffer + out, source + leading, (size_t)(length - leading));
    return pyib_str_adopt(buffer, total);
}

/* ------------------------------------------------------------- building */

double pyib_str_concat(double lhs, double rhs) {
    int32_t lhs_len = str_len(lhs);
    int32_t rhs_len = str_len(rhs);
    int32_t total = lhs_len + rhs_len;
    char *buffer = pyib_str_alloc(total + 1);
    str_copy(buffer, str_ptr(lhs), (size_t)lhs_len);
    str_copy(buffer + lhs_len, str_ptr(rhs), (size_t)rhs_len);
    return pyib_str_adopt(buffer, total);
}

double pyib_str_repeat(double subject, int32_t count) {
    if (count <= 0) {
        return pyib_str_adopt(pyib_str_alloc(1), 0);
    }
    int32_t src_len = str_len(subject);
    if (src_len == 0) {
        return pyib_str_adopt(pyib_str_alloc(1), 0);
    }
    int32_t total = src_len * count;
    char *buffer = pyib_str_alloc(total + 1);
    const char *src = str_ptr(subject);
    for (int32_t i = 0; i < count; i++) {
        str_copy(buffer + i * src_len, src, (size_t)src_len);
    }
    return pyib_str_adopt(buffer, total);
}

/* --------------------------------------------------------- number rendering */

/* A Python `int`, in decimal.
 *
 * Beside `pyib_format_number` rather than inside it because the two answer
 * different questions: an int is integral by construction and its digits are
 * exact, while that one is searching for the shortest decimal that reads back
 * as the same double. The `%.0f` is not a rounding choice -- the value is
 * already whole. */
int32_t pyib_format_int(char *out, double value) {
    /* `snprintf("%.0f")` was ~100ns a call, which is most of what `str(n)` and
     * printing an int cost -- it parses a format string and runs libc's general
     * float conversion to render digits that are already exact. Writing them
     * directly is a divide and a store each.
     *
     * The bound is the range where the int64_t cast is exact and the digits are
     * the whole story. Integer arithmetic traps past 2**53 so a value outside it
     * should not reach here, but `pyib_print_value` will render whatever tag it
     * is handed, and a wrong number is a worse outcome than a slow one -- hence
     * the fallback rather than an assumption. */
    if (!(value > -9.0e15 && value < 9.0e15)) {
        return (int32_t)snprintf(out, PYIB_NUMBER_BUFFER, "%.0f", value);
    }

    int64_t n = (int64_t)value;
    /* Negated into the negative half, which is the side that cannot overflow --
     * though within +-9e15 neither can. Digits come out backwards and are
     * reversed into place. */
    bool negative = n < 0;
    if (!negative) {
        n = -n;
    }

    char digits[20];
    int32_t count = 0;
    do {
        digits[count++] = (char)('0' - (n % 10));
        n /= 10;
    } while (n != 0);

    int32_t written = 0;
    if (negative) {
        out[written++] = '-';
    }
    while (count > 0) {
        out[written++] = digits[--count];
    }
    out[written] = '\0';
    return written;
}

typedef struct {
    char fill;
    char align;
    char sign;
    char kind;
    int32_t width;
    int32_t precision;
    bool grouping;
    bool zero;
} pyib_format_spec;

static void format_spec_error(const char *message) {
    pyib_trap_math(message);
}

static bool parse_format_spec(const char *text, int32_t length, pyib_format_spec *out) {
    int32_t at = 0;
    out->fill = ' ';
    out->align = 0;
    out->sign = 0;
    out->kind = 0;
    out->width = 0;
    out->precision = -1;
    out->grouping = false;
    out->zero = false;
    bool explicit_fill = false;
    if (length >= 2 && (text[1] == '<' || text[1] == '>' || text[1] == '^')) {
        out->fill = text[0];
        explicit_fill = true;
        out->align = text[1];
        at = 2;
    } else if (length >= 1 && (text[0] == '<' || text[0] == '>' || text[0] == '^')) {
        out->align = text[0];
        at = 1;
    }
    if (at < length && (text[at] == '+' || text[at] == '-')) {
        out->sign = text[at++];
    }
    if (at < length && text[at] == '0') {
        out->zero = true;
        if (!explicit_fill) out->fill = '0';
        at++;
    }
    while (at < length && text[at] >= '0' && text[at] <= '9') {
        if (out->width > 1000000 / 10) {
            return false;
        }
        out->width = out->width * 10 + text[at++] - '0';
    }
    if (at < length && text[at] == ',') {
        out->grouping = true;
        at++;
    }
    if (at < length && text[at] == '.') {
        out->precision = 0;
        at++;
        if (at == length || text[at] < '0' || text[at] > '9') {
            return false;
        }
        while (at < length && text[at] >= '0' && text[at] <= '9') {
            if (out->precision > 400) {
                return false;
            }
            out->precision = out->precision * 10 + text[at++] - '0';
        }
    }
    if (at < length) {
        out->kind = text[at++];
    }
    return at == length &&
           (out->kind == 0 || out->kind == 'f' || out->kind == '%' ||
            out->kind == 'd' || out->kind == 'x' || out->kind == 'X' ||
            out->kind == 'o' || out->kind == 'b');
}

static int32_t format_integer_digits(char *out, uint64_t value, int32_t base, bool upper) {
    char reversed[64];
    int32_t count = 0;
    const char *digits = upper ? "0123456789ABCDEF" : "0123456789abcdef";
    do {
        reversed[count++] = digits[value % (uint64_t)base];
        value /= (uint64_t)base;
    } while (value != 0);
    for (int32_t i = 0; i < count; i++) {
        out[i] = reversed[count - i - 1];
    }
    out[count] = '\0';
    return count;
}

static int32_t format_grouped(char *out, const char *digits, int32_t length) {
    int32_t dot = length;
    for (int32_t i = 0; i < length; i++) {
        if (digits[i] == '.' || digits[i] == 'e' || digits[i] == 'E') {
            dot = i;
            break;
        }
    }
    int32_t written = 0;
    for (int32_t i = 0; i < length; i++) {
        if (i < dot && i > 0 && (dot - i) % 3 == 0) {
            out[written++] = ',';
        }
        out[written++] = digits[i];
    }
    out[written] = '\0';
    return written;
}

/* One constant f-string spec. The compiler validates the same grammar before
 * emission; this parser remains defensive because generated code is an ABI
 * boundary. */
double pyib_str_format_value(double value, int32_t tag, const char *spec, int32_t spec_len,
                             int32_t conversion) {
    double base_id;
    bool rendered_string = false;
    if (conversion == 1) {
        base_id = pyib_str_of(value, tag);
        rendered_string = true;
    } else if (conversion == 2) {
        base_id = pyib_repr_of(value, tag);
        rendered_string = true;
    } else if (tag == PYIB_TAG_STRING || tag == PYIB_TAG_PATH) {
        base_id = value;
        rendered_string = true;
    } else {
        base_id = 0.0;
    }

    if (spec_len == 0) {
        if (rendered_string) {
            return str_base(base_id);
        }
        return pyib_str_of(value, tag);
    }

    pyib_format_spec parsed;
    if (!parse_format_spec(spec, spec_len, &parsed)) {
        format_spec_error("unsupported f-string format spec");
    }
    if (parsed.kind == 'd' || parsed.kind == 'x' || parsed.kind == 'X' ||
        parsed.kind == 'o' || parsed.kind == 'b') {
        if (!(tag == PYIB_TAG_INT || tag == PYIB_TAG_BOOL) || rendered_string) {
            format_spec_error("integer f-string format spec requires an int");
        }
    } else if (!rendered_string &&
               !(tag == PYIB_TAG_INT || tag == PYIB_TAG_BOOL || tag == PYIB_TAG_FLOAT)) {
        format_spec_error("numeric f-string format spec requires a number");
    }
    if (rendered_string && (parsed.sign != 0 || parsed.grouping || parsed.kind != 0)) {
        format_spec_error("numeric f-string format spec requires a number");
    }
    /* A nonempty format spec that leaves a string unchanged preserves the
     * receiver, including its subclass identity. Empty specs call str(). */
    if (rendered_string && parsed.precision < 0 && parsed.width <= pyib_str_char_count(base_id)) {
        return base_id;
    }

    char base[512];
    int32_t base_len;
    bool negative = false;
    if (rendered_string) {
        base_len = pyib_str_length(base_id);
        const char *source = pyib_str_buffer(base_id);
        if (base_len >= (int32_t)sizeof(base)) {
            format_spec_error("f-string value is too long");
        }
        str_copy(base, source, (size_t)base_len);
        base[base_len] = '\0';
    } else {
        negative = signbit(value);
        double magnitude = negative ? -value : value;
        if (parsed.kind == 'd' || parsed.kind == 'x' || parsed.kind == 'X' ||
            parsed.kind == 'o' || parsed.kind == 'b') {
            uint64_t integer = (uint64_t)(int64_t)magnitude;
            int32_t radix = parsed.kind == 'x' || parsed.kind == 'X' ? 16 :
                            parsed.kind == 'o' ? 8 : parsed.kind == 'b' ? 2 : 10;
            base_len = format_integer_digits(base, integer, radix, parsed.kind == 'X');
        } else if (parsed.kind == 'f' || parsed.kind == '%') {
            int32_t precision = parsed.precision >= 0 ? parsed.precision : 6;
            base_len = (int32_t)snprintf(base, sizeof(base), "%.*f", (int)precision,
                                         parsed.kind == '%' ? magnitude * 100.0 : magnitude);
            if (parsed.kind == '%') {
                base[base_len++] = '%';
                base[base_len] = '\0';
            }
        } else if (tag == PYIB_TAG_INT || tag == PYIB_TAG_BOOL) {
            base_len = pyib_format_int(base, magnitude);
        } else {
            base_len = pyib_format_number(base, magnitude);
        }
        if (negative) {
            memmove(base + 1, base, (size_t)base_len + 1);
            base[0] = '-';
            base_len++;
        } else if (parsed.sign == '+') {
            memmove(base + 1, base, (size_t)base_len + 1);
            base[0] = '+';
            base_len++;
        }
    }

    char grouped[512];
    if (parsed.grouping) {
        int32_t sign_offset = (base[0] == '-' || base[0] == '+') ? 1 : 0;
        int32_t grouped_len = format_grouped(grouped, base + sign_offset, base_len - sign_offset);
        if (sign_offset != 0) {
            grouped_len = format_grouped(grouped + 1, base + 1, base_len - 1) + 1;
            grouped[0] = base[0];
        }
        str_copy(base, grouped, (size_t)grouped_len + 1);
        base_len = grouped_len;
    }

    int32_t content_width = rendered_string ? pyib_str_char_count(base_id) : base_len;
    int32_t padding = parsed.width > content_width ? parsed.width - content_width : 0;
    char align = parsed.align != 0 ? parsed.align :
                 (rendered_string ? '<' : parsed.zero ? '=' : '>');
    int32_t total = base_len + padding;
    char *out = pyib_str_alloc(total + 1);
    int32_t left = align == '^' ? padding / 2 : align == '>' ? padding : 0;
    int32_t right = padding - left;
    int32_t at = 0;
    if (align == '=') {
        int32_t sign_offset = (base[0] == '-' || base[0] == '+') ? 1 : 0;
        if (sign_offset) out[at++] = base[0];
        for (int32_t i = 0; i < padding; i++) out[at++] = parsed.fill;
        str_copy(out + at, base + sign_offset, (size_t)(base_len - sign_offset));
        out[total] = '\0';
        return pyib_str_adopt(out, total);
    }
    for (int32_t i = 0; i < left; i++) out[at++] = parsed.fill;
    str_copy(out + at, base, (size_t)base_len);
    at += base_len;
    for (int32_t i = 0; i < right; i++) out[at++] = parsed.fill;
    out[at] = '\0';
    return pyib_str_adopt(out, total);
}

/* `str(n)`, and the rendering every f-string interpolation of a number goes
 * through. */
double pyib_str_from_number(double value) {
    /* Rendered onto the stack first and copied into a buffer of the size it
     * turned out to need. Allocating PYIB_NUMBER_BUFFER up front and adopting
     * it kept 32 bytes for a string that is almost always under eight, which
     * the table then held for the life of the program. The copy is at most
     * twenty-odd bytes and lands in a size class two steps smaller. */
    char scratch[PYIB_NUMBER_BUFFER];
    int32_t written = pyib_format_number(scratch, value);
    char *buffer = pyib_str_alloc(written + 1);
    str_copy(buffer, scratch, (size_t)written);
    return pyib_str_adopt(buffer, written);
}

/* `"%f" % v` and `"%.*f" % v`: CPython's fixed-point form, which is exactly
 * libc's `%.*f` -- fixed decimals, six when the template named none, rounded
 * the way the platform's printf rounds. `nan` and the infinities render as
 * CPython's lowercase forms, which C's spell out the same way. */
double pyib_str_percent_fixed(double value, int32_t precision) {
    int written = snprintf(NULL, 0, "%.*f", precision, value);
    if (written < 0) {
        written = 0;
    }
    char *buffer = pyib_str_alloc(written + 1);
    snprintf(buffer, (size_t)written + 1, "%.*f", precision, value);
    return pyib_str_adopt(buffer, (int32_t)written);
}

/* `"%i" % v` / `"%d" % v`: the integer form. CPython renders the operand the
 * way `int()` converts it -- a float truncates toward zero -- and pyib's
 * numbers are doubles, so the render is that truncation's decimal. A NaN or an
 * infinity has no integer form and CPython raises for them; the emitter leaves
 * programs that can reach this to the trap, and this stops with a message
 * rather than casting a value the cast's behaviour is undefined for. */
double pyib_str_percent_int(double value) {
    if (isnan(value) || isinf(value) || value > 9.0e18 || value < -9.0e18) {
        fprintf(stderr, "pyib: '%%d' of a number with no integer form\n");
        exit(1);
    }
    char buffer[32];
    int32_t written = (int32_t)snprintf(buffer, sizeof(buffer), "%lld", (long long)value);
    return pyib_str_new(buffer, written);
}

double pyib_str_percent_radix(double value, int32_t tag, int32_t conv, int32_t alt) {
    if (tag == PYIB_TAG_BIGINT && (conv == 'x' || conv == 'X')) {
        double h = pyib_bigint_hex(value);
        const char *src = pyib_str_buffer(h);
        int32_t len = pyib_str_length(h);
        char *buf = pyib_str_alloc((size_t)len + 1);
        int32_t pos = 0;
        int32_t i = 0;
        if (i < len && src[i] == '-') buf[pos++] = src[i++];
        if (!alt && i + 1 < len && src[i] == '0' && src[i + 1] == 'x') {
            i += 2;
        }
        while (i < len) {
            char c = src[i++];
            if (conv == 'X' && c >= 'a' && c <= 'z') c = (char)(c - 'a' + 'A');
            buf[pos++] = c;
        }
        buf[pos] = '\0';
        return pyib_str_adopt(buf, pos);
    }
    if (isnan(value) || isinf(value) || value > 9.0e18 || value < -9.0e18) {
        fprintf(stderr, "pyib: '%%%c' of a number with no integer form\n", (char)conv);
        exit(1);
    }
    long long n = (long long)value;
    int negative = n < 0;
    unsigned long long mag = negative ? (unsigned long long)(-(n + 1)) + 1ULL : (unsigned long long)n;
    char digits[64];
    int32_t dlen = 0;
    if (conv == 'o') {
        dlen = (int32_t)snprintf(digits, sizeof(digits), "%llo", mag);
    } else if (conv == 'X') {
        dlen = (int32_t)snprintf(digits, sizeof(digits), "%llX", mag);
    } else {
        dlen = (int32_t)snprintf(digits, sizeof(digits), "%llx", mag);
    }
    const char *prefix = alt ? (conv == 'o' ? "0o" : (conv == 'X' ? "0X" : "0x")) : "";
    int32_t plen = (int32_t)strlen(prefix);
    char buffer[80];
    int32_t pos = 0;
    if (negative) buffer[pos++] = '-';
    if (plen > 0) {
        memcpy(buffer + pos, prefix, (size_t)plen);
        pos += plen;
    }
    memcpy(buffer + pos, digits, (size_t)dlen);
    pos += dlen;
    return pyib_str_new(buffer, pos);
}

/* `"pre%spost" % x` and `"pre{}post".format(x)` where `x` is only known at
 * runtime. The emitter has already split the template at its placeholder and
 * converted the argument with `str()`.
 *
 * The halves arrive as pointers rather than string ids because they are pieces
 * of a template, not strings the program ever named -- they are not in the
 * table, and interning them would mean teaching the constant collector to
 * perform the same split, giving two places that have to agree about where it
 * happens.
 */
double pyib_str_format(const char *prefix, int32_t prefix_len, double arg, const char *suffix,
                       int32_t suffix_len) {
    int32_t arg_len = pyib_str_length(arg);
    int32_t total = prefix_len + arg_len + suffix_len;

    char *buffer = pyib_str_alloc(total + 1);
    str_copy(buffer, prefix, (size_t)prefix_len);
    str_copy(buffer + prefix_len, pyib_str_buffer(arg), (size_t)arg_len);
    str_copy(buffer + prefix_len + arg_len, suffix, (size_t)suffix_len);

    /* Adopt with the byte count, and leave the character count to
     * `pyib_str_char_count`, which fills it lazily. The caller used to ship a
     * `extra_chars` character count here, and this function overwrote the byte
     * length with it -- so a non-ASCII template read its trailing characters
     * short whenever the byte length was consulted. */
    return pyib_str_adopt(buffer, total);
}

/* ----------------------------------------------------------- split / join */

/* These two were the last string methods left in the emitter, and only because
 * they cross into the list tables -- `split` builds a list and `join` consumes
 * one. Those tables live here now (containers.c), so the reason is gone. */

/* Decode whitespace with the same Unicode property used by isspace(). */
static bool split_space(const char *source, int32_t length, int32_t at, int32_t *width) {
    unsigned char byte = (unsigned char)source[at];
    if (byte < 0x80) {
        *width = 1;
        return is_space_byte((char)byte) || (byte >= 0x1C && byte <= 0x1F);
    }
    uint32_t cp;
    *width = utf8_decode(source, length, at, &cp);
    return in_ranges(cp, pyib_space_start, pyib_space_end, PYIB_SPACE_RANGES);
}

static int32_t previous_character(const char *source, int32_t end) {
    int32_t at = end - 1;
    while (at > 0 && ((unsigned char)source[at] & 0xC0) == 0x80) at--;
    return at;
}

/* Split from either side, keeping the unsplit remainder verbatim. In whitespace
 * mode a zero limit removes only leading (or trailing) whitespace. */
double pyib_str_split_full(double subject, double separator, bool has_separator,
                            int32_t limit, bool reverse) {
    const char *source = str_ptr(subject);
    int32_t length = str_len(subject), pieces = 0;
    if (limit < 0) limit = INT32_MAX;
    double list = pyib_list_new();
    if (has_separator) {
        const char *sep = str_ptr(separator);
        int32_t sep_len = str_len(separator);
        if (sep_len == 0) pyib_trap_math("empty separator");
        int32_t cursor = reverse ? length : 0;
        while (pieces < limit) {
            int32_t found = reverse
                ? str_rsearch(source, cursor, sep, sep_len, cursor - sep_len)
                : str_search(source, length, sep, sep_len, cursor);
            if (found < 0) break;
            int32_t start = reverse ? found + sep_len : cursor;
            int32_t end = reverse ? cursor : found;
            pyib_list_append(list, pyib_str_new(source + start, end - start), PYIB_TAG_STRING);
            cursor = reverse ? found : found + sep_len;
            pieces++;
        }
        pyib_list_append(list, pyib_str_new(source + (reverse ? 0 : cursor),
                         reverse ? cursor : length - cursor), PYIB_TAG_STRING);
    } else if (!reverse) {
        int32_t cursor = 0, width;
        while (cursor < length) {
            while (cursor < length && split_space(source, length, cursor, &width)) cursor += width;
            if (cursor == length) break;
            int32_t start = cursor;
            if (pieces == limit) {
                pyib_list_append(list, pyib_str_new(source + start, length - start), PYIB_TAG_STRING);
                break;
            }
            while (cursor < length && !split_space(source, length, cursor, &width)) cursor += width;
            pyib_list_append(list, pyib_str_new(source + start, cursor - start), PYIB_TAG_STRING);
            pieces++;
        }
    } else {
        int32_t cursor = length, width;
        while (cursor > 0) {
            int32_t at = previous_character(source, cursor);
            while (split_space(source, length, at, &width)) {
                cursor = at;
                if (cursor == 0) break;
                at = previous_character(source, cursor);
            }
            if (cursor == 0) break;
            int32_t end = cursor;
            if (pieces == limit) {
                pyib_list_append(list, pyib_str_new(source, end), PYIB_TAG_STRING);
                break;
            }
            while (cursor > 0) {
                at = previous_character(source, cursor);
                if (split_space(source, length, at, &width)) break;
                cursor = at;
            }
            pyib_list_append(list, pyib_str_new(source + cursor, end - cursor), PYIB_TAG_STRING);
            pieces++;
        }
    }
    if (reverse) pyib_list_reverse(list);
    return list;
}

double pyib_str_split(double subject, double separator) {
    return pyib_str_split_full(subject, separator, true, -1, false);
}

double pyib_str_split_whitespace(double subject) {
    return pyib_str_split_full(subject, 0, false, -1, false);
}

/* `sep.join(items)`.
 *
 * Elements are read as string ids without checking their tag; a non-string
 * element is `TypeError` in CPython and is read as a string id here. Inherited,
 * and the reason `pyib_id_index_checked` catches it as an out-of-range string id rather
 * than as a type error.
 *
 * Sized in a counting pass so the result is one allocation, then adopted rather
 * than copied -- see the note on `pyib_str_adopt`. */
double pyib_str_join(double separator, double items) {
    const char *sep = str_ptr(separator);
    int32_t sep_len = str_len(separator);
    int32_t list = pyib_list_index(items);
    int32_t count = pyib_list_lengths[list];
    const double *elements = pyib_list_value_ptrs[list];

    int32_t total = 0;
    for (int32_t i = 0; i < count; i++) {
        total += pyib_str_length(elements[i]);
    }
    /* Separators sit between elements, so there are `count - 1` of them. */
    if (count > 0) {
        total += (count - 1) * sep_len;
    }

    char *buffer = pyib_str_alloc(total + 1);
    int32_t out = 0;
    for (int32_t i = 0; i < count; i++) {
        if (i > 0) {
            str_copy(buffer + out, sep, (size_t)sep_len);
            out += sep_len;
        }
        int32_t element_len = pyib_str_length(elements[i]);
        str_copy(buffer + out, pyib_str_buffer(elements[i]), (size_t)element_len);
        out += element_len;
    }
    return pyib_str_adopt(buffer, total);
}

/* `s.partition(sep)` and `s.rpartition(sep)`: the 3-tuple CPython shapes, as a
 * list id the emitter tags `TAG_TUPLE`. An empty separator is the ValueError
 * CPython raises ("empty separator") -- the runtime cannot, so it traps. Both
 * scan with `pyib_str_find`, partition from the left and rpartition from the
 * right (the last hit, found by remembering each match as the cursor walks). */
double pyib_str_partition(double subject, double sep) {
    int32_t length = str_len(subject);
    int32_t sep_len = str_len(sep);
    if (sep_len <= 0) {
        pyib_trap_math("empty separator");
    }
    int32_t found = (int32_t)pyib_str_find(subject, sep);
    int32_t hit = found < 0 ? length : found;
    double list = pyib_list_new();
    pyib_list_append(list, pyib_str_new(str_ptr(subject), hit), PYIB_TAG_STRING);
    if (found < 0) {
        pyib_list_append(list, pyib_str_new(str_ptr(subject), 0), PYIB_TAG_STRING);
        pyib_list_append(list, pyib_str_new(str_ptr(subject), 0), PYIB_TAG_STRING);
    } else {
        pyib_list_append(list, pyib_str_new(str_ptr(subject) + hit, sep_len), PYIB_TAG_STRING);
        pyib_list_append(list, pyib_str_new(str_ptr(subject) + hit + sep_len, length - hit - sep_len),
                         PYIB_TAG_STRING);
    }
    return list;
}

double pyib_str_rpartition(double subject, double sep) {
    const char *source = str_ptr(subject);
    int32_t length = str_len(subject);
    int32_t sep_len = str_len(sep);
    if (sep_len <= 0) {
        pyib_trap_math("empty separator");
    }
    /* One backward scan for the last hit.
     *
     * This walked *forwards* to the last match, and did it by interning a
     * fresh copy of the remaining suffix on every step just to have something
     * to hand `pyib_str_find` -- so a subject with k separators allocated k
     * strings totalling O(n*k) bytes to answer a question that reads no more
     * than n. `str_rsearch` starts at the right and returns on the first hit. */
    int32_t last = str_rsearch(source, length, str_ptr(sep), sep_len, length - sep_len);
    double list = pyib_list_new();
    if (last < 0) {
        /* CPython's no-hit shape: `("", "", s)` -- the whole string is the
         * "after" piece, which reads back the same way partition's `(s, "", "")`
         * does when the pieces are printed rather than indexed. */
        pyib_list_append(list, pyib_str_new(source, 0), PYIB_TAG_STRING);
        pyib_list_append(list, pyib_str_new(source, 0), PYIB_TAG_STRING);
        pyib_list_append(list, pyib_str_new(source, length), PYIB_TAG_STRING);
    } else {
        pyib_list_append(list, pyib_str_new(source, last), PYIB_TAG_STRING);
        pyib_list_append(list, pyib_str_new(source + last, sep_len), PYIB_TAG_STRING);
        pyib_list_append(list, pyib_str_new(source + last + sep_len, length - last - sep_len),
                         PYIB_TAG_STRING);
    }
    return list;
}

/* Iterating a read-open file yields its lines. The snapshot `open()` slurped
 * is a string id under TAG_FILE, so this is that string split on newlines with
 * each newline kept on the line it ends -- CPython's file iterator over an
 * already-read text file. A final line without its newline is still a line;
 * nothing follows a final newline. */
double pyib_str_file_lines(double subject) {
    const char *source = str_ptr(subject);
    int32_t length = str_len(subject);
    double list = pyib_list_new();
    int32_t start = 0;
    for (int32_t i = 0; i < length; i++) {
        if (source[i] == '\n') {
            pyib_list_append(list, pyib_str_new(source + start, i - start + 1),
                             PYIB_TAG_STRING);
            start = i + 1;
        }
    }
    if (start < length) {
        pyib_list_append(list, pyib_str_new(source + start, length - start),
                         PYIB_TAG_STRING);
    }
    return list;
}

/* `s.splitlines([keepends])`. CPython's `stringlib_splitlines`: a newline ends
 * the line it follows, so a trailing one contributes no empty final piece, and
 * `"\n".splitlines()` is `[""]` (the empty line before the terminator), while
 * `"a\n"` is `["a"]`. With `keepends` the terminator is kept on the piece it
 * follows. */
double pyib_str_splitlines(double subject, bool keepends) {
    const char *source = str_ptr(subject);
    int32_t length = str_len(subject);
    double list = pyib_list_new();
    int32_t line_start = 0;
    int32_t index = 0;
    while (index < length) {
        int32_t end = index + 1;
        if (source[index] == '\r') {
            if (index + 1 < length && source[index + 1] == '\n') {
                end = index + 2;
            }
        } else if (source[index] != '\n') {
            index++;
            continue;
        }
        /* The piece runs from the start of the line to the terminator it
         * follows, terminator included only under `keepends`. */
        int32_t piece_end = keepends ? end : index;
        pyib_list_append(list, pyib_str_new(source + line_start, piece_end - line_start),
                         PYIB_TAG_STRING);
        line_start = end;
        index = end;
    }
    /* The trailing rule above: when the scan reached `length` (a terminator as
     * the last byte, or none at all), `line_start` is already at the end, so
     * there is no empty final piece to append. `"\n"` on the other hand left
     * `line_start` after the newline -- still inside the string, so the empty
     * line before it is emitted here. */
    if (line_start < length) {
        pyib_list_append(list, pyib_str_new(source + line_start, length - line_start),
                         PYIB_TAG_STRING);
    }
    return list;
}

/* `s.rsplit(sep)`: the same pieces as `split` in the same order, scanned from
 * the right and reversed into the list with direct writes into the backing
 * arrays (the emitter reads them back as element ids). */
double pyib_str_rsplit(double subject, double separator) {
    return pyib_str_split_full(subject, separator, true, -1, true);
}

/* Ids of "None", "True" and "False" in the constant table.
 *
 * `str()` of a None or a bool has to hand back an *id*, not text, and only the
 * generated module knows where the interner put those three -- so they are
 * installed once, next to the table itself. -1 until then; nothing can call
 * `pyib_str_of` before `main` runs the installers. */
static int32_t wellknown_none_id = -1;
static int32_t wellknown_true_id = -1;
static int32_t wellknown_false_id = -1;

void pyib_str_wellknown_init(int32_t none_id, int32_t true_id, int32_t false_id) {
    wellknown_none_id = none_id;
    wellknown_true_id = true_id;
    wellknown_false_id = false_id;
}

/* `str(x)` where the tag is only known at runtime.
 *
 * The compile-time cases stay in the emitter -- with a known tag this folds to
 * one arm and the call would be the whole cost, which is the lesson the printer
 * port recorded. This is the other path: a value out of a container, or an
 * `__cause__`, where the tag is a load.
 *
 * Rendering agrees with `pyib_print_value` next door by construction for the
 * cases they share: a Path renders as its text like a string, and an exception
 * as the message it was built with. */
double pyib_str_of(double value, int32_t tag) {
    switch (tag) {
    /* Already a string id. A Path's payload is one too, which is what makes
     * `str(Path("/a"))` the text rather than a repr. */
    case PYIB_TAG_STRING:
        return str_base(value);
    case PYIB_TAG_PATH:
        return value;

    case PYIB_TAG_BIGINT:
        return pyib_bigint_to_string(value);
    case PYIB_TAG_INT: {
        /* Stack first, then a buffer the size of the digits -- see
         * `pyib_str_from_number` for why. */
        char scratch[PYIB_NUMBER_BUFFER];
        int32_t written = pyib_format_int(scratch, value);
        char *buffer = pyib_str_alloc(written + 1);
        str_copy(buffer, scratch, (size_t)written);
        return pyib_str_adopt(buffer, written);
    }

    case PYIB_TAG_BOOL:
        return (double)(value != 0.0 ? wellknown_true_id : wellknown_false_id);

    case PYIB_TAG_NONE:
        return (double)wellknown_none_id;

    case PYIB_TAG_NOTIMPLEMENTED:
        return pyib_str_new("NotImplemented", 14);

    /* An instance, through the dispatch function the module registered. This
     * arm is what makes `str(x)` right when the *lattice* could not prove `x`
     * was an instance -- a loop variable over a list, say. The emitter
     * dispatches directly when it knows the tag; this catches the rest, so the
     * two together cover every path rather than only the provable ones. */
    case PYIB_TAG_OBJECT:
        return pyib_object_text_of(value, 0);

    case PYIB_TAG_EXCEPTION:
        /* Dispatches to __str__/__repr__ when a member exception class defines
         * one, otherwise returns the stored packed message string id. */
        return pyib_exc_text_of(value, 0);

    /* An enum member: `Color.RED`, through the printer's registry. */
    case PYIB_TAG_ENUM:
        return pyib_enum_text_of(value, 0);

    case PYIB_TAG_TUPLE: {
        double text = pyib_tuple_str_of(value);
        if (pyib_exception_pending()) return 0;
        if (text >= 0) return text;
        return pyib_repr_of(value, tag);
    }

    /* These types share str() and repr(); children always use repr(). */
    case PYIB_TAG_LIST:
    case PYIB_TAG_DICT:
    case PYIB_TAG_SET:
    case PYIB_TAG_RANGE:
    case PYIB_TAG_CLASS:
        return pyib_repr_of(value, tag);

    case PYIB_TAG_BYTES:
    case PYIB_TAG_BYTEARRAY:
    case PYIB_TAG_MEMORYVIEW:
    case PYIB_TAG_MODULE:
    case PYIB_TAG_ARRAY:
    case PYIB_TAG_COMPLEX:
    case PYIB_TAG_NUMPY_DTYPE:
        return pyib_print_text_of(value, tag);

    case PYIB_TAG_FLOAT:
        return pyib_str_from_number(value);

    /* Anything without a str of its own shows its repr, as CPython's
     * `object.__str__` does: never its payload as a number. */
    default:
        return pyib_repr_of(value, tag);
    }
}

/* `int(s)` / `float(s)`.
 *
 * libc does the parsing, so the accepted syntax is C's -- which agrees with
 * CPython on everything but `_` digit separators. The work here is deciding
 * whether the whole string was consumed: CPython treats a partial parse as a
 * ValueError rather than taking the prefix's value, and both functions allow
 * surrounding whitespace (strtol and strtod skip it on the left themselves, so
 * only the tail is walked here).
 *
 * Returning a flag rather than raising follows the split `pyib_str_find`
 * established: the runtime cannot build a Python exception -- `exceptions.rs`
 * owns that -- so it reports and the emitter raises. */
bool pyib_str_parse_number(double subject, bool want_int, double *out) {
    const char *text = str_ptr(subject);
    char *end = NULL;

    if (want_int) {
        errno = 0;
        long long integer = strtoll(text, &end, 10);
        *out = (double)integer;
        /* Check the original integer before rounding. Guard the cast back at
         * 2^63, where LLONG_MAX rounds up and converting back would be UB. */
        if (errno == ERANGE || *out >= 9223372036854775808.0
            || (long long)*out != integer) {
            fprintf(stderr, "pyib: int() string integer cannot be represented exactly\n");
            exit(1);
        }
    } else {
        *out = strtod(text, &end);
    }

    /* `end == text` means nothing converted: an empty string, or one starting
     * with something that is not a number. */
    if (end == text) {
        return false;
    }
    while (*end == ' ' || *end == '\t' || *end == '\n' || *end == '\r' || *end == '\f'
           || *end == '\v') {
        end++;
    }
    return *end == '\0';
}

/* --------------------------------------------------------------------- math */

/* `math.factorial`. See the note in pyib_rt.h for why it lives here.
 *
 * The product is accumulated in a `double` because that is what a pyib number
 * is; every factorial that fits is exact in one, since each is a product of
 * integers below 2^53 and the check below fires the moment one is not. */
double pyib_math_factorial(double n) {
    if (n < 0 || n != (double)(int64_t)n) {
        pyib_trap_math("factorial() needs a non-negative whole number");
    }
    double product = 1.0;
    for (int64_t i = 2; i <= (int64_t)n; i++) {
        product *= (double)i;
        /* 2^53, the last point at which a double still counts every integer.
         * Past it the product is a rounded answer wearing an int's tag, which
         * is exactly the quiet wrong answer the range check exists to stop. */
        if (product >= 9007199254740992.0) {
            pyib_trap_math("factorial() result is past 2**53, where a float "
                           "stops representing every integer exactly");
        }
    }
    return product;
}

/* Validate runtime tags before interpreting a payload as a string-table id.
 * Return status instead of trapping so Python exception handlers remain usable. */
double pyib_char_checked(double value, int32_t tag, int32_t chr, int32_t *error) {
    *error = 0;
    if (chr) {
        if (tag != PYIB_TAG_INT && tag != PYIB_TAG_BOOL) {
            *error = 1;
            return 0;
        }
        if (value < 0 || value > 0x10FFFF) {
            *error = 2;
            return 0;
        }
        char buffer[4];
        int32_t width = utf8_encode(buffer, (uint32_t)value);
        return pyib_str_new(buffer, width);
    }
    if (tag == PYIB_TAG_BYTES) {
        int32_t index = pyib_list_index(value);
        if (pyib_list_lengths[index] == 1) return pyib_list_value_ptrs[index][0];
    } else if (tag == PYIB_TAG_STRING && pyib_str_char_count(value) == 1) {
        return pyib_str_ord(value);
    }
    *error = 1;
    return 0;
}
