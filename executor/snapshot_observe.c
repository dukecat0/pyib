/* Keep the owned Goose copy observable, matching Rust's black_box(Vec).
 * Separate translation unit, no LTO: no schema parsing or snapshot policy. */
#include <stdint.h>
#include "snapshot.h"
#include "snapshot_abi.h"
void snapshot_observe(sl_u8 bytes) {
    __asm__ volatile("" : : "r"(bytes.data), "r"(bytes.len) : "memory");
}

int32_t pyib_snapshot_abi(void) { return 1; }
const char *pyib_snapshot_schema_fingerprint(void) { return PYIB_SNAPSHOT_SCHEMA; }
