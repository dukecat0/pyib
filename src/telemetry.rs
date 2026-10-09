//! Opt-in compiler timings; cumulative nested phases are not additive wall time.
use std::{
    collections::BTreeMap,
    sync::{Mutex, OnceLock},
    time::Instant,
};
static ENABLED: OnceLock<bool> = OnceLock::new();
static PHASES: OnceLock<Mutex<BTreeMap<&'static str, (f64, usize)>>> = OnceLock::new();
static ANALYSES: OnceLock<Mutex<BTreeMap<&'static str, (usize, usize, usize)>>> = OnceLock::new();
pub struct Analysis {
    name: &'static str,
    passes: usize,
    settled: bool,
    _span: Span,
}
impl Analysis {
    pub fn new(name: &'static str) -> Self {
        Self {
            name,
            passes: 0,
            settled: false,
            _span: Span::new(name),
        }
    }
    pub fn step(&mut self) {
        self.passes += 1;
    }
    pub fn settled(&mut self) {
        self.settled = true;
    }
    pub fn converged(&self) -> bool {
        self.settled
    }
}
impl Drop for Analysis {
    fn drop(&mut self) {
        if enabled() {
            let mut all = ANALYSES.get_or_init(Default::default).lock().unwrap();
            let count = all.entry(self.name).or_default();
            count.0 += 1;
            count.1 += self.passes;
            count.2 += usize::from(!self.settled);
        }
    }
}
pub fn enabled() -> bool {
    *ENABLED.get_or_init(|| std::env::var_os("PYIB_TIMINGS").is_some())
}
pub struct Span {
    phase: &'static str,
    start: Option<Instant>,
}
impl Span {
    pub fn new(phase: &'static str) -> Self {
        Self {
            phase,
            start: enabled().then(Instant::now),
        }
    }
}
impl Drop for Span {
    fn drop(&mut self) {
        if let Some(start) = self.start {
            let mut phases = PHASES.get_or_init(Default::default).lock().unwrap();
            let entry = phases.entry(self.phase).or_default();
            entry.0 += start.elapsed().as_secs_f64() * 1000.0;
            entry.1 += 1;
        }
    }
}
pub fn metadata(value: serde_json::Value) {
    if enabled() {
        eprintln!("pyib-timing {value}");
    }
}
pub fn report() {
    if !enabled() {
        return;
    }
    if let Some(all) = ANALYSES.get() {
        for (analysis, (calls, iterations, caps)) in std::mem::take(&mut *all.lock().unwrap()) {
            metadata(
                serde_json::json!({"analysis":analysis, "calls":calls, "iterations":iterations, "caps":caps}),
            );
        }
    }
    if let Some(phases) = PHASES.get() {
        for (phase, (milliseconds, calls)) in std::mem::take(&mut *phases.lock().unwrap()) {
            eprintln!(
                "pyib-timing {}",
                serde_json::json!({"phase":phase, "milliseconds":milliseconds, "calls":calls})
            );
        }
    }
}
