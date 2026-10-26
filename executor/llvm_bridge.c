/* LLVM C-ABI adapters for the Goose-written executor. No JIT lifecycle lives
 * here: creation, registration order, transfer, lookup, run and cleanup are
 * orchestrated in jit_executor.goose. */
#include <stdint.h>
#include <stdlib.h>
#include <stdio.h>
#include <string.h>
#include <time.h>
#include <llvm/Config/llvm-config.h>
#include <llvm-c/Core.h>
#include <llvm-c/BitWriter.h>
#include <llvm-c/Error.h>
#include <llvm-c/LLJIT.h>
#include <llvm-c/Orc.h>
#include <llvm-c/Target.h>

#if LLVM_VERSION_MAJOR != 22
#error "Build the Goose executor against the same LLVM 22 as Pyib"
#endif
_Static_assert(sizeof(void *) == sizeof(uint64_t), "64-bit executor ABI required");

#define PTR(type, n) ((type)(uintptr_t)(n))
#define HANDLE(p) ((uint64_t)(uintptr_t)(p))
static _Thread_local char last_error[4096];

uint64_t pyib_goose_bridge_llvm_identity(void) { return HANDLE(&LLVMContextCreate); }
int32_t pyib_goose_bridge_abi(void) { return 2; }
void bridge_clear_error(void) { last_error[0] = 0; }
uint64_t bridge_error(void) { return HANDLE(last_error); }

static void fail_text(const char *stage, const char *message) {
    /* Preserve the primary error if disposal fails too. */
    if (!last_error[0]) snprintf(last_error, sizeof last_error, "%s: %s", stage, message);
}
static int32_t checked(const char *stage, LLVMErrorRef error) {
    if (!error) return 1;
    char *message = LLVMGetErrorMessage(error);
    fail_text(stage, message);
    LLVMDisposeErrorMessage(message);
    return 0;
}

int32_t bridge_has_main(uint64_t module) {
    LLVMValueRef entry = LLVMGetNamedFunction(PTR(LLVMModuleRef, module), "main");
    if (entry && LLVMCountBasicBlocks(entry)) return 1;
    fail_text("could not compile JIT entry point", "module does not define main");
    return 0;
}
int32_t bridge_native_init(void) {
    if (!LLVMInitializeNativeTarget() && !LLVMInitializeNativeAsmPrinter() &&
        !LLVMInitializeNativeAsmParser()) return 1;
    fail_text("native target initialization", "LLVM initialization failed");
    return 0;
}
uint64_t bridge_create_jit(void) {
    LLVMOrcLLJITRef jit = NULL;
    return checked("could not create JIT", LLVMOrcCreateLLJIT(&jit, NULL)) ? HANDLE(jit) : 0;
}
int32_t bridge_bind_sort(uint64_t handle, uint64_t target, uint64_t sort) {
    LLVMOrcLLJITRef jit = PTR(LLVMOrcLLJITRef, handle);
    LLVMOrcCSymbolMapPair symbols[2] = {0};
    const char *names[] = {"pyib_sort_simd_target", "pyib_sort_simd_f64"};
    uint64_t addresses[] = {target, sort};
    for (int i = 0; i < 2; ++i) {
        symbols[i].Name = LLVMOrcLLJITMangleAndIntern(jit, names[i]);
        symbols[i].Sym.Address = addresses[i];
        symbols[i].Sym.Flags.GenericFlags = LLVMJITSymbolGenericFlagsExported | LLVMJITSymbolGenericFlagsCallable;
    }
    LLVMOrcMaterializationUnitRef unit = LLVMOrcAbsoluteSymbols(symbols, 2);
    LLVMErrorRef error = LLVMOrcJITDylibDefine(LLVMOrcLLJITGetMainJITDylib(jit), unit);
    if (error) LLVMOrcDisposeMaterializationUnit(unit);
    return checked("could not bind native sort kernels", error);
}
int32_t bridge_add_archive(uint64_t handle, uint64_t path) {
    LLVMOrcLLJITRef jit = PTR(LLVMOrcLLJITRef, handle);
    LLVMOrcDefinitionGeneratorRef generator = NULL;
    if (!checked("could not load JIT runtime", LLVMOrcCreateStaticLibrarySearchGeneratorForPath(
            &generator, LLVMOrcLLJITGetObjLinkingLayer(jit), PTR(const char *, path)))) return 0;
    LLVMOrcJITDylibAddGenerator(LLVMOrcLLJITGetMainJITDylib(jit), generator);
    return 1;
}
static int process_symbol(void *unused, LLVMOrcSymbolStringPoolEntryRef symbol) {
    (void)unused;
    const char *name = LLVMOrcSymbolStringPoolEntryStr(symbol);
    return strncmp(name, "pyib_", 5) != 0 && strncmp(name, "_pyib_", 6) != 0;
}
int32_t bridge_add_process(uint64_t handle) {
    LLVMOrcLLJITRef jit = PTR(LLVMOrcLLJITRef, handle);
    LLVMOrcDefinitionGeneratorRef generator = NULL;
    if (!checked("could not resolve JIT process symbols", LLVMOrcCreateDynamicLibrarySearchGeneratorForProcess(
            &generator, LLVMOrcLLJITGetGlobalPrefix(jit), process_symbol, NULL))) return 0;
    LLVMOrcJITDylibAddGenerator(LLVMOrcLLJITGetMainJITDylib(jit), generator);
    return 1;
}
void bridge_prepare_module(uint64_t module, uint64_t handle) {
    LLVMOrcLLJITRef jit = PTR(LLVMOrcLLJITRef, handle);
    LLVMSetTarget(PTR(LLVMModuleRef, module), LLVMOrcLLJITGetTripleString(jit));
    LLVMSetDataLayout(PTR(LLVMModuleRef, module), LLVMOrcLLJITGetDataLayoutStr(jit));
}
int32_t bridge_add_module(uint64_t handle, uint64_t module) {
    LLVMOrcLLJITRef jit = PTR(LLVMOrcLLJITRef, handle);
    return checked("could not add JIT module", LLVMOrcLLJITAddLLVMIRModule(
        jit, LLVMOrcLLJITGetMainJITDylib(jit), PTR(LLVMOrcThreadSafeModuleRef, module)));
}
uint64_t bridge_lookup_main(uint64_t handle) {
    LLVMOrcExecutorAddress address = 0;
    if (!checked("could not compile JIT entry point", LLVMOrcLLJITLookup(
            PTR(LLVMOrcLLJITRef, handle), &address, "main"))) return 0;
    return address;
}
int32_t bridge_invoke(uint64_t entry, int32_t argc, uint64_t argv) {
    return PTR(int (*)(int, const char **), entry)(argc, PTR(const char **, argv));
}
void bridge_dispose_module(uint64_t module) { LLVMOrcDisposeThreadSafeModule(PTR(LLVMOrcThreadSafeModuleRef, module)); }
int32_t bridge_dispose_jit(uint64_t handle) {
    return checked("JIT shutdown failed", LLVMOrcDisposeLLJIT(PTR(LLVMOrcLLJITRef, handle)));
}
uint64_t bridge_clock(void) {
    struct timespec value;
    clock_gettime(CLOCK_MONOTONIC, &value);
    return (uint64_t)value.tv_sec * 1000000000u + (uint64_t)value.tv_nsec;
}
void bridge_timing(uint64_t times, int32_t phase, uint64_t elapsed) { PTR(uint64_t *, times)[phase] = elapsed; }

/* Cache primitives. Goose decides lookup, admission, replacement and lifetime.
 * Objects are copied before relocation and linked into a fresh LLJIT on reuse. */
uint64_t bridge_module_key(uint64_t module) {
    return HANDLE(LLVMWriteBitcodeToMemoryBuffer(PTR(LLVMModuleRef, module)));
}
uint64_t bridge_buffer_size(uint64_t buffer) {
    return LLVMGetBufferSize(PTR(LLVMMemoryBufferRef, buffer));
}
int32_t bridge_buffer_equal(uint64_t a, uint64_t b) {
    LLVMMemoryBufferRef x = PTR(LLVMMemoryBufferRef, a), y = PTR(LLVMMemoryBufferRef, b);
    size_t n = LLVMGetBufferSize(x);
    return n == LLVMGetBufferSize(y) && !memcmp(LLVMGetBufferStart(x), LLVMGetBufferStart(y), n);
}
void bridge_buffer_dispose(uint64_t buffer) { LLVMDisposeMemoryBuffer(PTR(LLVMMemoryBufferRef, buffer)); }
static LLVMMemoryBufferRef copy_buffer(LLVMMemoryBufferRef buffer) {
    return LLVMCreateMemoryBufferWithMemoryRangeCopy(LLVMGetBufferStart(buffer), LLVMGetBufferSize(buffer), "goose-cache");
}
int32_t bridge_add_object_copy(uint64_t handle, uint64_t object) {
    LLVMOrcLLJITRef jit = PTR(LLVMOrcLLJITRef, handle);
    return checked("could not add cached JIT object", LLVMOrcLLJITAddObjectFile(
        jit, LLVMOrcLLJITGetMainJITDylib(jit), copy_buffer(PTR(LLVMMemoryBufferRef, object))));
}
typedef struct { LLVMMemoryBufferRef object; unsigned count; } Capture;
static LLVMErrorRef capture_object(void *context, LLVMMemoryBufferRef *object) {
    Capture *capture = context;
    if (++capture->count == 1) capture->object = copy_buffer(*object);
    return LLVMErrorSuccess;
}
uint64_t bridge_capture_new(uint64_t handle) {
    Capture *capture = calloc(1, sizeof *capture);
    if (!capture) { fail_text("JIT object capture", "out of memory"); return 0; }
    LLVMOrcObjectTransformLayerSetTransform(LLVMOrcLLJITGetObjTransformLayer(
        PTR(LLVMOrcLLJITRef, handle)), capture_object, capture);
    return HANDLE(capture);
}
uint64_t bridge_capture_take(uint64_t handle) {
    Capture *capture = PTR(Capture *, handle);
    if (capture->count != 1) return 0;
    LLVMMemoryBufferRef result = capture->object;
    capture->object = NULL;
    return HANDLE(result);
}
void bridge_capture_dispose(uint64_t handle) {
    Capture *capture = PTR(Capture *, handle);
    if (capture->object) LLVMDisposeMemoryBuffer(capture->object);
    free(capture);
}
