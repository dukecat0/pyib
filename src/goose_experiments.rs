//! Optional experiments on real Pyib IR and repeated LLVM execution. One test
//! owns the Goose initialization thread; run it in its own test process.
use crate::backend::{CompilationContext, Compiled};
use crate::frontend::{self, Choice};
use crate::ir::{BlockId, Func, Terminator, ValueId};
use crate::runtime::Linkage;
use inkwell::AddressSpace;
use serde_json::{json, Value};
use std::hint::black_box;
use std::path::{Path, PathBuf};
use std::time::Instant;

fn csr(func: &Func) -> (Vec<u32>, Vec<u32>) {
    let mut offsets = Vec::with_capacity(func.blocks.len() + 1);
    let mut edges = Vec::with_capacity(func.blocks.len() * 2);
    offsets.push(0);
    for block in &func.blocks {
        // Match the production verifier, including generator resume edges.
        edges.extend(block.term.successors().iter().map(|id| id.0));
        if let Some(handler) = &block.handler {
            edges.push(handler.block.0);
        }
        offsets.push(u32::try_from(edges.len()).unwrap());
    }
    (offsets, edges)
}

fn dense_direct(func: &Func) -> Vec<u8> {
    let mut seen = vec![0; func.blocks.len()];
    if seen.is_empty() {
        return seen;
    }
    let mut pending = Vec::with_capacity(func.blocks.len());
    pending.push(BlockId(0));
    seen[0] = 1;
    while let Some(id) = pending.pop() {
        let block = &func.blocks[id.0 as usize];
        let mut push = |next: BlockId| {
            if let Some(flag) = seen.get_mut(next.0 as usize) {
                if *flag == 0 {
                    *flag = 1;
                    pending.push(next);
                }
            }
        };
        for next in block.term.successors() {
            push(next);
        }
        if let Some(handler) = &block.handler {
            push(handler.block);
        }
    }
    seen
}

fn dense_csr(offsets: &[u32], edges: &[u32], seen: &mut [u8]) {
    seen.fill(0);
    if seen.is_empty() {
        return;
    }
    let mut pending = Vec::with_capacity(seen.len());
    pending.push(0u32);
    seen[0] = 1;
    while let Some(id) = pending.pop() {
        let id = id as usize;
        for &next in &edges[offsets[id] as usize..offsets[id + 1] as usize] {
            if let Some(flag) = seen.get_mut(next as usize) {
                if *flag == 0 {
                    *flag = 1;
                    pending.push(next);
                }
            }
        }
    }
}

fn goose_cfg(func: &Func) -> Vec<u8> {
    let (offsets, edges) = csr(func);
    let mut seen = vec![0; func.blocks.len()];
    let count = super::reachable(&offsets, &edges, &mut seen).unwrap();
    assert!(count >= 0);
    seen
}

fn check_cfg(func: &Func) {
    let expected = crate::ir::verify::reachable(func);
    let flags: Vec<_> = (0..func.blocks.len())
        .map(|i| u8::from(expected.contains(&BlockId(i as u32))))
        .collect();
    assert_eq!(dense_direct(func), flags, "{}", func.name);
    assert_eq!(goose_cfg(func), flags, "{}", func.name);
    let (offsets, edges) = csr(func);
    let mut rust = vec![0; func.blocks.len()];
    dense_csr(&offsets, &edges, &mut rust);
    assert_eq!(rust, flags);
}

fn stress_cfg(n: usize) -> Func {
    let mut f = Func::new(format!("stress_{n}"));
    for i in 0..n {
        f.new_block(i);
    }
    for i in 0..n {
        f.blocks[i].term = Terminator::Branch {
            cond: ValueId(0),
            then_block: BlockId(((i + 1) % n) as u32),
            then_args: vec![],
            else_block: BlockId(((i * 17 + 13) % n) as u32),
            else_args: vec![],
        };
        if i % 7 == 0 {
            f.blocks[i].handler = Some(crate::ir::types::Handler {
                block: BlockId(((i + n / 2) % n) as u32),
                args: vec![],
            });
        }
    }
    f
}

fn raw_run(initial: i32, missing: bool, goose: bool) -> Result<i32, String> {
    let context = CompilationContext::new();
    let llvm = context.llvm();
    let module = llvm.create_module("goose-cache-state-test");
    let ty = llvm.i32_type();
    let global = module.add_global(ty, None, "counter");
    global.set_initializer(&ty.const_int(initial as u64, false));
    let entry = module.add_function(
        "main",
        ty.fn_type(
            &[ty.into(), llvm.ptr_type(AddressSpace::default()).into()],
            false,
        ),
        None,
    );
    let builder = llvm.create_builder();
    builder.position_at_end(llvm.append_basic_block(entry, "entry"));
    let value = if missing {
        let callee = module.add_function("pyib_cache_missing_symbol", ty.fn_type(&[], false), None);
        builder
            .build_call(callee, &[], "missing")
            .unwrap()
            .try_as_basic_value()
            .basic()
            .unwrap()
            .into_int_value()
    } else {
        let old = builder
            .build_load(ty, global.as_pointer_value(), "old")
            .unwrap()
            .into_int_value();
        let new = builder
            .build_int_add(old, ty.const_int(1, false), "new")
            .unwrap();
        builder.build_store(global.as_pointer_value(), new).unwrap();
        new
    };
    builder.build_return(Some(&value)).unwrap();
    module.verify().unwrap();
    let compiled = Compiled::new(&context, module, Linkage::Bitcode, None);
    if goose {
        super::execute(compiled, &["cache.py".into()])
    } else {
        crate::jit::execute(compiled, &["cache.py".into()])
    }
}

fn cache_correctness() {
    std::env::set_var("PYIB_JIT_OBJECT_CACHE", "1");
    assert_eq!(raw_run(0, false, true).unwrap(), 1);
    super::cache_control(2);
    assert_eq!(raw_run(0, false, true).unwrap(), 1); // cold
    assert_eq!(raw_run(0, false, true).unwrap(), 1); // hit, not 2: fresh mutable globals
    assert_eq!(super::cache_control(3), 1);
    assert_eq!(super::cache_control(4), 1);
    assert_eq!(raw_run(7, false, true).unwrap(), 8); // exact IR invalidation
    assert_eq!(super::cache_control(4), 2);
    assert!(raw_run(7, true, true)
        .unwrap_err()
        .contains("could not compile JIT entry point"));
    assert_eq!(raw_run(7, false, true).unwrap(), 8); // failure must retain valid entry
    assert_eq!(super::cache_control(3), 2);
    assert_eq!(super::cache_control(4), 3);
    assert_eq!(raw_run(0, false, true).unwrap(), 1); // one-entry eviction
    assert_eq!(super::cache_control(4), 4);
    super::cache_control(2);
    crate::jit_cache::control(true);
    assert_eq!(raw_run(0, false, false).unwrap(), 1);
    assert_eq!(raw_run(0, false, false).unwrap(), 1);
    assert_eq!(raw_run(7, false, false).unwrap(), 8);
    assert!(raw_run(7, true, false).is_err());
    assert_eq!(raw_run(7, false, false).unwrap(), 8);
    assert_eq!(crate::jit_cache::control(false), (2, 3));
    crate::jit_cache::control(true);
    std::env::remove_var("PYIB_JIT_OBJECT_CACHE");
}

fn distribution(samples: &[f64]) -> Value {
    let mut sorted = samples.to_vec();
    sorted.sort_by(f64::total_cmp);
    let quantile = |p: f64| {
        let pos = (sorted.len() - 1) as f64 * p;
        let lo = pos.floor() as usize;
        let hi = pos.ceil() as usize;
        sorted[lo] + (sorted[hi] - sorted[lo]) * (pos - lo as f64)
    };
    json!({"median_ms":quantile(0.5), "q1_ms":quantile(0.25), "q3_ms":quantile(0.75), "samples_ms":samples})
}

// Seeded Fisher-Yates ordering avoids a fixed predecessor warming a kernel's
// shared inputs. No new random-number dependency is needed for this harness.
fn order(n: usize, seed: &mut u64) -> Vec<usize> {
    let mut modes: Vec<_> = (0..n).collect();
    for i in (1..n).rev() {
        *seed ^= *seed << 13;
        *seed ^= *seed >> 7;
        *seed ^= *seed << 17;
        modes.swap(i, (*seed as usize) % (i + 1));
    }
    modes
}

fn cfg_benchmark(name: &str, funcs: &[&Func], runs: usize) -> Value {
    for f in funcs {
        check_cfg(f);
    }
    let blocks: usize = funcs.iter().map(|f| f.blocks.len()).sum();
    let repeats = (1_000_000 / blocks.max(1)).clamp(1, 2000);
    let packed: Vec<_> = funcs.iter().map(|f| csr(f)).collect();
    let mut rows = serde_json::Map::new();
    let modes = [
        "rust_existing",
        "rust_dense_direct",
        "goose_pack_and_analyze",
        "rust_csr_kernel",
        "goose_csr_kernel",
        "rust_pack_and_analyze",
    ];
    let mut samples: Vec<Vec<f64>> = modes.iter().map(|_| Vec::new()).collect();
    let mut seed = 0x5eed_u64;
    for round in 0..runs + 2 {
        for mode in order(modes.len(), &mut seed) {
            let start = Instant::now();
            for _ in 0..repeats {
                for (f, (offsets, edges)) in funcs.iter().zip(&packed) {
                    match mode {
                        0 => {
                            black_box(crate::ir::verify::reachable(black_box(f)));
                        }
                        1 => {
                            black_box(dense_direct(black_box(f)));
                        }
                        2 => {
                            black_box(goose_cfg(black_box(f)));
                        }
                        3 => {
                            let mut seen = vec![0; f.blocks.len()];
                            dense_csr(black_box(offsets), black_box(edges), &mut seen);
                            black_box(seen);
                        }
                        4 => {
                            let mut seen = vec![0; f.blocks.len()];
                            assert!(
                                super::reachable(black_box(offsets), black_box(edges), &mut seen)
                                    .unwrap()
                                    >= 0
                            );
                            black_box(seen);
                        }
                        5 => {
                            let (offsets, edges) = csr(black_box(f));
                            let mut seen = vec![0; f.blocks.len()];
                            dense_csr(&offsets, &edges, &mut seen);
                            black_box(seen);
                        }
                        _ => unreachable!(),
                    }
                }
            }
            if round >= 2 {
                samples[mode].push(start.elapsed().as_secs_f64() * 1000.0 / repeats as f64);
            }
        }
    }
    for (mode, values) in modes.into_iter().zip(samples) {
        rows.insert(mode.into(), distribution(&values));
    }
    json!({"kind":"cfg", "workload":name, "functions":funcs.len(), "blocks":blocks, "batch_repeats":repeats,"results":rows})
}

fn executor_benchmark(
    name: &str,
    loaded: &frontend::Loaded,
    runs: usize,
    linkage: Linkage,
) -> Value {
    let modes = ["rust", "goose", "rust_cache", "goose_cache"];
    let mut exec_samples: Vec<Vec<f64>> = modes.iter().map(|_| Vec::new()).collect();
    let mut total_samples = exec_samples.clone();
    super::cache_control(2);
    crate::jit_cache::control(true);
    let mut cold_executor = [0.0; 4];
    // Each sample recompiles identical input; frontend loading is outside this
    // timer. The total includes LLVM IR generation + optimization + execution.
    let mut seed = 0xcafe_u64;
    for round in 0..runs + 2 {
        for mode in order(modes.len(), &mut seed) {
            if mode >= 2 {
                std::env::set_var("PYIB_JIT_OBJECT_CACHE", "1");
            } else {
                std::env::remove_var("PYIB_JIT_OBJECT_CACHE");
            }
            let start = Instant::now();
            let context = CompilationContext::new();
            let compiled =
                crate::compiler::compile(&context, &loaded.units, loaded.source.as_ref(), linkage)
                    .unwrap();
            let exec = Instant::now();
            let args = &["benchmark.py".into()];
            let status = if mode == 0 || mode == 2 {
                crate::jit::execute(compiled, args)
            } else {
                super::execute(compiled, args)
            }
            .unwrap();
            assert_eq!(status, 0, "{name} / {}", modes[mode]);
            let elapsed = exec.elapsed().as_secs_f64() * 1000.0;
            drop(context);
            if round == 0 {
                cold_executor[mode] = elapsed;
            }
            if round >= 2 {
                exec_samples[mode].push(elapsed);
                total_samples[mode].push(start.elapsed().as_secs_f64() * 1000.0);
            }
        }
    }
    std::env::remove_var("PYIB_JIT_OBJECT_CACHE");
    let mut rows = serde_json::Map::new();
    for (i, mode) in modes.into_iter().enumerate() {
        rows.insert(mode.into(), json!({"executor":distribution(&exec_samples[i]), "compile_and_execute":distribution(&total_samples[i]), "first_executor_ms":cold_executor[i]}));
    }
    let hits = super::cache_control(3);
    let misses = super::cache_control(4);
    assert_eq!(
        hits,
        (runs + 1) as u64,
        "cache must hit each repeat after the first"
    );
    assert_eq!(misses, 1);
    assert_eq!(crate::jit_cache::control(false), (hits, misses));
    json!({"kind":"executor", "workload":name,"runtime":format!("{linkage:?}"),"cache_hits":hits,"cache_misses":misses,"results":rows})
}

fn load(path: &Path) -> frontend::Loaded {
    frontend::load(path, Choice::SourceOnly).unwrap()
}

#[test]
#[ignore = "optional Goose experiments; use benchmarks/bench_goose_experiments.py"]
fn correctness_and_benchmarks() {
    // The test process is disposable: no environment mutations reach other tests.
    let root = PathBuf::from(env!("CARGO_MANIFEST_DIR"));
    let empty = Func::new("empty");
    check_cfg(&empty); // Initializes Goose on this test thread.
    cache_correctness();
    // Real source IR includes exceptions and generator resume edges.
    let fixtures = [
        "function.py",
        "nested_functions.py",
        "generators.py",
        "exceptions_control.py",
        "container_equality.py",
    ];
    let mut corpus = Vec::new();
    for fixture in fixtures {
        let loaded = load(&root.join("tests/cases").join(fixture));
        let mut prelowered = loaded.source.unwrap().funcs;
        let functions = crate::ir::lower::function_names(&loaded.units);
        let classes = crate::ir::lower::class_names(&loaded.units);
        let mut funcs = Vec::new();
        for unit in &loaded.units {
            if let Some(f) = prelowered.remove(&unit.name) {
                funcs.push(f);
            } else if let Ok(f) = crate::ir::lower::lower_unit(
                unit,
                &functions,
                &classes,
                &crate::ir::Symbols::default(),
            ) {
                funcs.push(f);
            }
        }
        funcs.sort_by(|a, b| a.name.cmp(&b.name));
        for f in &funcs {
            check_cfg(f);
        }
        corpus.extend(funcs);
    }
    assert!(corpus.iter().map(|f| f.blocks.len()).sum::<usize>() > 50);
    assert!(corpus
        .iter()
        .flat_map(|f| &f.blocks)
        .any(|b| b.handler.is_some()));
    assert!(corpus.iter().flat_map(|f| &f.blocks).any(|b| matches!(
        b.term,
        Terminator::Yield { .. } | Terminator::Suspend { .. }
    )));
    // Deterministic randomized graphs: cycles, disconnected regions, duplicate
    // edges, handlers, resume edges, terminals, invalid IDs (verifier rejects).
    for n in 1..80 {
        let mut f = stress_cfg(n);
        for (i, block) in f.blocks.iter_mut().enumerate() {
            if i % 11 == 0 {
                block.term = Terminator::Return(ValueId(0));
            }
            if i % 13 == 0 {
                block.term = Terminator::Suspend {
                    value: ValueId(0),
                    resume: BlockId(((i + 1) % n) as u32),
                };
            }
            if i % 17 == 0 {
                block.handler = Some(crate::ir::types::Handler {
                    block: BlockId(n as u32 + 7),
                    args: vec![],
                });
            }
        }
        check_cfg(&f);
    }
    let mut out = [0u8];
    assert_eq!(super::reachable(&[], &[], &mut out).unwrap(), -1);
    assert_eq!(super::reachable(&[0, 2], &[0], &mut out).unwrap(), -1);
    let runs: usize = std::env::var("PYIB_GOOSE_EXPERIMENT_RUNS")
        .ok()
        .map(|s| s.parse().unwrap())
        .unwrap_or(0);
    if runs == 0 {
        return;
    }
    assert!(runs >= 3);
    let refs: Vec<_> = corpus.iter().collect();
    println!(
        "pyib-goose-experiment {}",
        cfg_benchmark("source_fixture_corpus", &refs, runs)
    );
    for n in [1000, 100_000] {
        let f = stress_cfg(n);
        println!(
            "pyib-goose-experiment {}",
            cfg_benchmark(&f.name, &[&f], runs)
        );
    }
    let scratch = root.join("tests/.bench_artifacts/goose-experiments");
    std::fs::create_dir_all(&scratch).unwrap();
    let expected = (0..500_000u64).fold(0u64, |a, i| (a * 17 + i) % 1_000_003);
    let workloads = [
        ("tiny", "assert 40 + 2 == 42\n".to_string()),
        ("arithmetic_500k", format!("def run(n):\n    total = 0\n    i = 0\n    while i < n:\n        total = (total * 17 + i) % 1000003\n        i += 1\n    return total\nassert run(500000) == {expected}\n")),
        ("list_50k", "def run(n):\n    values = []\n    for i in range(n):\n        values.append(i)\n    assert len(values) == n\n    assert sum(values) == 1249975000\nrun(50000)\n".to_string()),
        ("dict_20k", "def run(n):\n    values = {}\n    for i in range(n):\n        values[i] = i * 3\n    assert len(values) == n\n    assert values[n - 1] == 59997\nrun(20000)\n".to_string()),
        ("fib20", "def fib(n):\n    if n < 2:\n        return n\n    return fib(n - 1) + fib(n - 2)\nassert fib(20) == 6765\n".to_string()),
    ];
    for (name, source) in workloads {
        let path = scratch.join(format!("{name}.py"));
        std::fs::write(&path, &source).unwrap();
        let python = std::env::var("PYIB_PYTHON").unwrap_or_else(|_| "python3.12".into());
        assert!(std::process::Command::new(python)
            .arg(&path)
            .status()
            .unwrap()
            .success());
        let loaded = load(&path);
        for linkage in [Linkage::Archive, Linkage::Bitcode] {
            println!(
                "pyib-goose-experiment {}",
                executor_benchmark(name, &loaded, runs, linkage)
            );
        }
    }
    super::cache_control(2);
}
