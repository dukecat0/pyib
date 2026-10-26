//! Single-entry, process-local object cache, used as the Rust control for the
//! Goose experiment. Cache unrelocated bytes; each run gets a fresh LLJIT.
use inkwell::llvm_sys::{
    bit_writer::LLVMWriteBitcodeToMemoryBuffer, core::*, error::LLVMErrorRef, orc2::lljit::*,
    orc2::*, prelude::*,
};
use std::{ffi::c_void, sync::Mutex};

#[derive(Default)]
struct State {
    key: Vec<u8>,
    object: Vec<u8>,
    hits: u64,
    misses: u64,
}
static CACHE: Mutex<State> = Mutex::new(State {
    key: Vec::new(),
    object: Vec::new(),
    hits: 0,
    misses: 0,
});

pub(crate) unsafe fn key(module: LLVMModuleRef) -> Vec<u8> {
    let buffer = LLVMWriteBitcodeToMemoryBuffer(module);
    let result = bytes(buffer).to_vec();
    LLVMDisposeMemoryBuffer(buffer);
    result
}
unsafe fn bytes<'a>(buffer: LLVMMemoryBufferRef) -> &'a [u8] {
    std::slice::from_raw_parts(LLVMGetBufferStart(buffer).cast(), LLVMGetBufferSize(buffer))
}
pub(crate) unsafe fn lookup(key: &[u8]) -> Option<LLVMMemoryBufferRef> {
    let mut state = CACHE.lock().unwrap();
    if !state.object.is_empty() && state.key == key {
        state.hits += 1;
        Some(LLVMCreateMemoryBufferWithMemoryRangeCopy(
            state.object.as_ptr().cast(),
            state.object.len(),
            c"rust-cache".as_ptr(),
        ))
    } else {
        state.misses += 1;
        None
    }
}

pub(crate) struct Capture {
    key: Vec<u8>,
    object: Option<Vec<u8>>,
    count: usize,
    pub(crate) valid: bool,
}
impl Capture {
    pub(crate) unsafe fn attach(jit: LLVMOrcLLJITRef, key: Vec<u8>) -> Box<Self> {
        let mut capture = Box::new(Self {
            key,
            object: None,
            count: 0,
            valid: false,
        });
        LLVMOrcObjectTransformLayerSetTransform(
            LLVMOrcLLJITGetObjTransformLayer(jit),
            capture_object,
            (&mut *capture as *mut Self).cast(),
        );
        capture
    }
    pub(crate) fn admit(&mut self) {
        if !self.valid || self.count != 1 {
            return;
        }
        let Some(object) = self.object.take() else {
            return;
        };
        if self.key.len() + object.len() <= 33_554_432 {
            let mut state = CACHE.lock().unwrap();
            state.key = std::mem::take(&mut self.key);
            state.object = object;
        }
    }
}
extern "C" fn capture_object(
    context: *mut c_void,
    object: *mut LLVMMemoryBufferRef,
) -> LLVMErrorRef {
    // Default LLJIT compiles synchronously. Capture lives in the owning Jit,
    // including during disposal, and callbacks leave ORC's buffer untouched.
    unsafe {
        let capture = &mut *context.cast::<Capture>();
        capture.count += 1;
        if capture.count == 1 {
            capture.object = Some(bytes(*object).to_vec());
        }
    }
    std::ptr::null_mut()
}

#[cfg(test)]
pub(crate) fn control(reset: bool) -> (u64, u64) {
    let mut state = CACHE.lock().unwrap();
    if reset {
        *state = State::default();
    }
    (state.hits, state.misses)
}
