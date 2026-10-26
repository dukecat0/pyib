/* Keep the owned Goose copy observable, matching Rust's black_box(Vec).
 * Separate translation unit, no LTO: no schema parsing or snapshot policy. */
#include "snapshot.h"
void snapshot_observe(sl_u8 bytes) {
    __asm__ volatile("" : : "r"(bytes.data), "r"(bytes.len) : "memory");
}
