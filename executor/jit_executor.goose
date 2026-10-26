// The JIT executor is implemented in Goose. The C bridge only adapts opaque
// pointers, callbacks and function-pointer invocation to Goose's scalar FFI.
extern fn bridge_clear_error();
extern fn bridge_error() -> u64;
extern fn bridge_has_main(module: u64) -> i32;
extern fn bridge_native_init() -> i32;
extern fn bridge_create_jit() -> u64;
extern fn bridge_bind_sort(jit: u64, target: u64, sort: u64) -> i32;
extern fn bridge_add_archive(jit: u64, path: u64) -> i32;
extern fn bridge_add_process(jit: u64) -> i32;
extern fn bridge_prepare_module(module: u64, jit: u64);
extern fn bridge_add_module(jit: u64, module: u64) -> i32;
extern fn bridge_lookup_main(jit: u64) -> u64;
extern fn bridge_invoke(entry: u64, argc: i32, argv: u64) -> i32;
extern fn bridge_dispose_module(module: u64);
extern fn bridge_dispose_jit(jit: u64) -> i32;
extern fn bridge_clock() -> u64;
extern fn bridge_timing(times: u64, phase: i32, elapsed: u64);
extern fn bridge_module_key(module: u64) -> u64;
extern fn bridge_buffer_size(buffer: u64) -> u64;
extern fn bridge_buffer_equal(a: u64, b: u64) -> i32;
extern fn bridge_buffer_dispose(buffer: u64);
extern fn bridge_add_object_copy(jit: u64, object: u64) -> i32;
extern fn bridge_capture_new(jit: u64) -> u64;
extern fn bridge_capture_take(capture: u64) -> u64;
extern fn bridge_capture_dispose(capture: u64);

// Opt-in, process-local, single-entry cache: at most 32 MiB of key + object.
// A hit reuses unrelocated machine code, never live Python/runtime globals.
var cache_enabled = false;
var cached_key: u64 = 0;
var cached_object: u64 = 0;
var cache_hits: u64 = 0;
var cache_misses: u64 = 0;

export fn pyib_goose_cache_control(command: i32) -> u64 {
    if command == 0 { cache_enabled = false; }
    if command == 1 { cache_enabled = true; }
    if command == 2 {
        if cached_key != 0 { bridge_buffer_dispose(cached_key); }
        if cached_object != 0 { bridge_buffer_dispose(cached_object); }
        cached_key = 0;
        cached_object = 0;
        cache_hits = 0;
        cache_misses = 0;
    }
    if command == 3 { return cache_hits; }
    if command == 4 { return cache_misses; }
    return 0;
}

fn admit(key: u64, object: u64) {
    if object != 0 && bridge_buffer_size(key) + bridge_buffer_size(object) <= 33554432 {
        if cached_key != 0 { bridge_buffer_dispose(cached_key); }
        if cached_object != 0 { bridge_buffer_dispose(cached_object); }
        cached_key = key;
        cached_object = object;
    } else {
        bridge_buffer_dispose(key);
        if object != 0 { bridge_buffer_dispose(object); }
    }
}

fn stamp(times: u64) -> u64 { return if times != 0 {bridge_clock()} else {0}; }
fn record(times: u64, phase: i32, start: u64) {
    if times != 0 { bridge_timing(times, phase, bridge_clock() - start); }
}

fn fail(jit: u64, owned_module: u64, key: u64, capture: u64) -> i32 {
    if owned_module != 0 { bridge_dispose_module(owned_module); }
    if jit != 0 { bridge_dispose_jit(jit); }
    if key != 0 { bridge_buffer_dispose(key); }
    if capture != 0 { bridge_capture_dispose(capture); }
    return 0;  // bridge_error carries failure independently of program status.
}

export fn pyib_goose_error() -> u64 { return bridge_error(); }

// Ownership of tsm is transferred on entry, including on every failure path.
export fn pyib_goose_execute(module: u64, tsm: u64, archive: u64,
                             argc: i32, argv: u64, sort_target: u64,
                             sort_f64: u64, times: u64) -> i32 {
    bridge_clear_error();
    let setup = stamp(times);
    if bridge_has_main(module) == 0 || bridge_native_init() == 0 {
        return fail(0, tsm, 0, 0);
    }
    let jit = bridge_create_jit();
    if jit == 0 { return fail(0, tsm, 0, 0); }
    if bridge_bind_sort(jit, sort_target, sort_f64) == 0 { return fail(jit, tsm, 0, 0); }
    if archive != 0 && bridge_add_archive(jit, archive) == 0 { return fail(jit, tsm, 0, 0); }
    if bridge_add_process(jit) == 0 { return fail(jit, tsm, 0, 0); }
    bridge_prepare_module(module, jit);

    var key: u64 = 0;
    var capture: u64 = 0;
    var hit = false;
    if cache_enabled {
        key = bridge_module_key(module);
        hit = cached_key != 0 && bridge_buffer_equal(key, cached_key) != 0;
        if hit { cache_hits++; } else { cache_misses++; }
    }
    if hit {
        // The input artifact is no longer needed; the cache owns a separate copy.
        bridge_dispose_module(tsm);
        if bridge_add_object_copy(jit, cached_object) == 0 { return fail(jit, 0, key, 0); }
    } else {
        if cache_enabled {
            capture = bridge_capture_new(jit);
            if capture == 0 { return fail(jit, tsm, key, 0); }
        }
        // LLVM consumes the ThreadSafeModule on both success and failure.
        if bridge_add_module(jit, tsm) == 0 { return fail(jit, 0, key, capture); }
    }
    record(times, 0, setup);

    let materialize = stamp(times);
    let entry = bridge_lookup_main(jit);
    if entry == 0 { return fail(jit, 0, key, capture); }
    record(times, 1, materialize);

    let execution = stamp(times);
    let status = bridge_invoke(entry, argc, argv);
    record(times, 2, execution);

    let cleanup = stamp(times);
    var object: u64 = 0;
    if capture != 0 { object = bridge_capture_take(capture); }
    let disposed = bridge_dispose_jit(jit);
    if capture != 0 { bridge_capture_dispose(capture); }
    if key != 0 {
        if !hit && disposed != 0 { admit(key, object); }
        else {
            bridge_buffer_dispose(key);
            if object != 0 { bridge_buffer_dispose(object); }
        }
    }
    record(times, 3, cleanup);
    return status;
}

// Goose's C-host initialization runs once. No application or JIT lives here.
fn main() {}

// Dense CFG analysis prototype. Slices use Goose's generated C export ABI.
// CSR includes ordinary, resume and exceptional edges. Invalid targets remain
// the verifier's responsibility and are ignored here without indexing them.
export fn pyib_goose_reachable(offsets: const u32[:], edges: const u32[:],
                                seen: u8[:]) -> i32 {
    if offsets.len != seen.len + 1 { return -1; }
    for i in seen.len { seen[i] = 0; }
    if seen.len == 0 { return 0; }
    var pending: u32[>..<] = [];
    pending.push(0);
    seen[0] = 1;
    var count: i32 = 1;
    while pending.len != 0 {
        let id = pending.pop() as i64;
        let begin = offsets[id] as i64;
        let end = offsets[id + 1] as i64;
        if begin > end || end > edges.len { return -1; }
        for j in begin..end {
            let next = edges[j] as i64;
            if next < seen.len && seen[next] == 0 {
                seen[next] = 1;
                count++;
                pending.push(next as! u32);
            }
        }
    }
    return count;
}
