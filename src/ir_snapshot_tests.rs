use super::*;
use serde_json::{json, Value};
use std::{
    ffi::{c_char, c_int, c_void, CStr, CString},
    hint::black_box,
    path::PathBuf,
    time::Instant,
};

fn synthetic() -> Vec<Func> {
    let mut f = Func::new("snapshot/synthetic");
    f.new_block(0);
    f.blocks[0].insts = schema::samples_inst();
    for op in schema::samples_unop() {
        f.blocks[0].insts.push(Inst::Un {
            dst: ValueId(0),
            op,
            val: ValueId(0),
        });
    }
    for op in schema::samples_cmpop() {
        f.blocks[0].insts.push(Inst::Cmp {
            dst: ValueId(0),
            op,
            lhs: ValueId(0),
            rhs: ValueId(0),
        });
    }
    for callee in schema::samples_starcallee() {
        f.blocks[0].insts.push(Inst::CallStar {
            dst: ValueId(0),
            callee,
            sequence: ValueId(0),
        });
    }
    for op in schema::samples_binop() {
        f.blocks[0].insts.push(Inst::Bin {
            dst: ValueId(0),
            op,
            lhs: ValueId(0),
            rhs: ValueId(0),
            offset: usize::MAX,
        });
    }
    for builtin in schema::samples_builtin() {
        f.blocks[0].insts.push(Inst::CallBuiltin {
            dst: ValueId(0),
            builtin,
            args: vec![],
            key: None,
            reverse: None,
            sep: None,
            end: None,
        });
    }
    for tag in schema::samples_tag() {
        f.blocks[0].insts.push(Inst::ModuleMember {
            dst: ValueId(0),
            qualified: "test".into(),
            tag,
        });
    }
    for term in schema::samples_terminator() {
        f.new_block(f.blocks.len());
        f.blocks.last_mut().unwrap().term = term;
    }
    f.restore_snapshot_value_count(1);
    vec![f]
}
#[test]
fn bigint_constants_and_tags_roundtrip_without_numeric_conversion() {
    let positive = "1234567890".repeat(100);
    let mut f = Func::new("bigint-snapshot");
    f.new_block(0);
    f.blocks[0].insts = vec![
        Inst::Const { dst: ValueId(0), value: Const::BigInt(positive.clone()) },
        Inst::Const { dst: ValueId(1), value: Const::Tuple(vec![
            Const::BigInt(format!("-{positive}")), Const::Int(7),
        ]) },
        Inst::ModuleMember { dst: ValueId(2), qualified: "bigint".into(), tag: Tag::BigInt },
    ];
    f.restore_snapshot_value_count(3);
    let funcs = vec![f];
    let packed = pack(&funcs, [42; 32]).unwrap();
    let view = open(&packed.bytes, [42; 32]).unwrap();
    assert_eq!(materialize(&view.image).unwrap(), funcs);
}

#[test]
fn schema_roundtrip_and_envelope_guards() {
    for node in schema::samples_flatconst() {
        let mut bytes = Vec::new();
        node.put(&mut bytes).unwrap();
        let decoded = FlatConst::get(&mut Reader::new(&bytes)).unwrap();
        assert_eq!(format!("{node:?}"), format!("{decoded:?}"));
    }
    let mut deep = Const::None;
    for _ in 0..65 {
        deep = Const::Tuple(vec![deep]);
    }
    let mut tmp = Vec::new();
    assert_eq!(deep.put(&mut tmp), Err(Error::Limit));
    for nodes in [
        vec![FlatConst::None, FlatConst::Tuple(vec![0, 0])],
        vec![FlatConst::Tuple(vec![0])],
        vec![FlatConst::None, FlatConst::None],
    ] {
        let mut bytes = Vec::new();
        nodes.put(&mut bytes).unwrap();
        assert_eq!(Const::skip(&mut Reader::new(&bytes)), Err(Error::Constant));
    }
    let funcs = synthetic();
    let key = [42; 32];
    let packed = pack(&funcs, key).unwrap();
    assert!(matches!(
        load_image_limited(&packed.image, packed.image.len() - 1),
        Err(Error::Limit)
    ));
    assert!(matches!(
        materialize_limited(&packed.image, packed.image.len(), 1),
        Err(Error::Limit)
    ));
    let view = open(&packed.bytes, key).unwrap();
    let restored = materialize(&view.image).unwrap();
    assert_eq!(funcs, restored);
    assert_eq!(pack(&restored, key).unwrap().bytes, packed.bytes);
    assert_eq!(histogram(&view, 1), packed.hist);
    assert_eq!(view.hist, packed.hist);
    assert!(packed.hist.iter().all(|n| *n > 0));
    assert!(matches!(open(&packed.bytes, [41; 32]), Err(Error::Context)));
    for (offset, error) in [
        (8, Error::Version),
        (12, Error::Schema),
        (76, Error::Length),
        (95, Error::Integrity),
    ] {
        let mut bad = packed.bytes.clone();
        bad[offset] ^= 1;
        assert!(matches!(open(&bad,key),Err(e) if e==error));
    }
    let mut bad = packed.bytes.clone();
    bad[HEADER..HEADER + 4].copy_from_slice(&1u32.to_le_bytes());
    let sum = hash(&bad[HEADER..]);
    bad[88..96].copy_from_slice(&sum.to_le_bytes());
    assert!(matches!(open(&bad, key), Err(Error::Length)));
    for n in [0, 1, HEADER - 1, packed.bytes.len() - 1] {
        assert!(open(&packed.bytes[..n], key).is_err());
    }
    let empty = pack(&[], key).unwrap();
    assert!(materialize(&open(&empty.bytes, key).unwrap().image)
        .unwrap()
        .is_empty());
    // Floats are carried bit-for-bit, including NaNs which do not compare equal.
    let mut f = Func::new("float-bits");
    f.new_block(0);
    f.blocks[0].insts = vec![Inst::Const {
        dst: ValueId(0),
        value: Const::Float(f64::from_bits(0x7ff800000000002a)),
    }];
    let bytes = pack(&[f], key).unwrap();
    let funcs = materialize(&bytes.image).unwrap();
    assert_eq!(pack(&funcs, key).unwrap().bytes, bytes.bytes);
}

#[repr(C, packed)]
#[derive(Clone, Copy)]
struct Slice {
    data: *mut c_void,
    len: i64,
}
struct Api {
    _handle: usize,
    run: unsafe extern "C" fn(Slice, Slice, Slice, i32, i32) -> i32,
}
impl Api {
    fn load() -> Self {
        #[link(name = "dl")]
        extern "C" {
            fn dlopen(p: *const c_char, f: c_int) -> *mut c_void;
            fn dlsym(h: *mut c_void, n: *const c_char) -> *mut c_void;
            fn dlerror() -> *const c_char;
        }
        let path = std::env::var("PYIB_GOOSE_SNAPSHOT").expect("source snapshot/activate.sh");
        let name = CString::new(path).unwrap();
        unsafe {
            let h = dlopen(name.as_ptr(), 2);
            if h.is_null() {
                panic!(
                    "snapshot library: {}",
                    CStr::from_ptr(dlerror()).to_string_lossy()
                );
            }
            let symbol = |n: &CStr| {
                let p = dlsym(h, n.as_ptr());
                assert!(!p.is_null(), "missing {}", n.to_string_lossy());
                p
            };
            let id: unsafe extern "C" fn() -> u64 =
                std::mem::transmute(symbol(c"pyib_snapshot_schema"));
            let init: unsafe extern "C" fn(i32, *const *const c_char) =
                std::mem::transmute(symbol(c"goose_init"));
            init(0, std::ptr::null());
            assert_eq!(id(), schema_id());
            Self {
                _handle: h as usize,
                run: std::mem::transmute(symbol(c"pyib_snapshot_process")),
            }
        }
    }
    fn process(&self, image: &[u8], mode: i32, repeats: i32) -> (i32, Vec<u8>, [u64; INST_KINDS]) {
        let mut output = if mode == 2 {
            vec![0; image.len()]
        } else {
            vec![]
        };
        let mut hist = [0u64; INST_KINDS];
        let s = |p: *mut c_void, n: usize| Slice {
            data: p,
            len: n as i64,
        };
        let status = unsafe {
            (self.run)(
                s(image.as_ptr() as *mut c_void, image.len()),
                s(output.as_mut_ptr().cast(), output.len()),
                s(hist.as_mut_ptr().cast(), hist.len()),
                mode,
                repeats,
            )
        };
        (status, output, hist)
    }
}

fn capture_loaded(loaded: &crate::frontend::Loaded) -> Result<Capture, String> {
    start_capture();
    let context = crate::backend::CompilationContext::new();
    let result = crate::compiler::compile(
        &context,
        &loaded.units,
        loaded.source.as_ref(),
        crate::runtime::Linkage::Archive,
    );
    let captured = take_capture();
    if captured.captured {
        assert!(matches!(result,Err(ref e) if e==CAPTURED));
        Ok(captured)
    } else {
        Err(result
            .err()
            .unwrap_or_else(|| "capture hook not reached".into()))
    }
}

fn execute_restored_bodies(api: &Api) {
    let root =
        PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("tests/.bench_artifacts/goose-snapshot");
    std::fs::create_dir_all(&root).unwrap();
    let sources=[
  "def add(a,b):\n    return a+b\nassert add(40,2)==42\n",
  "values=[i*2 for i in range(10)]\nassert sum(values)==90\n",
  "class Box:\n    def __init__(self,x):\n        self.x=x\nassert Box(42).x==42\n",
  "def f(x):\n    try:\n        return 10//x\n    except ZeroDivisionError:\n        return 42\nassert f(0)==42\nassert f(2)==5\n",
  "def g(n):\n    for i in range(n):\n        yield i\nassert sum(g(10))==45\n",
 ];
    for (i, source) in sources.iter().enumerate() {
        let path = root.join(format!("execute_{i}.py"));
        std::fs::write(&path, source).unwrap();
        let mut loaded = crate::frontend::load(&path, crate::frontend::Choice::SourceOnly).unwrap();
        let funcs = capture_loaded(&loaded).unwrap().funcs;
        let packed = pack(&funcs, [42; 32]).unwrap();
        let (status, copy, _) = api.process(&packed.image, 2, 1);
        assert_eq!(status, 0);
        let restored = materialize(&copy).unwrap();
        assert_eq!(funcs, restored);
        let original_funcs = loaded.source.as_ref().unwrap().funcs.clone();
        for linkage in [
            crate::runtime::Linkage::Archive,
            crate::runtime::Linkage::Bitcode,
        ] {
            loaded.source.as_mut().unwrap().funcs = original_funcs.clone();
            let context = crate::backend::CompilationContext::new();
            let compiled =
                crate::compiler::compile(&context, &loaded.units, loaded.source.as_ref(), linkage)
                    .unwrap();
            assert_eq!(
                crate::jit::execute(compiled, &["snapshot-test.py".into()]).unwrap(),
                0
            );
            loaded
                .source
                .as_mut()
                .unwrap()
                .funcs
                .extend(restored.iter().cloned().map(|f| (f.name.clone(), f)));
            let context = crate::backend::CompilationContext::new();
            let compiled =
                crate::compiler::compile(&context, &loaded.units, loaded.source.as_ref(), linkage)
                    .unwrap();
            assert_eq!(
                crate::jit::execute(compiled, &["snapshot-test.py".into()]).unwrap(),
                0
            );
        }
    }
}

fn corpus() -> (Vec<Func>, Value) {
    let root = PathBuf::from(env!("CARGO_MANIFEST_DIR"));
    let mut paths: Vec<_> = std::fs::read_dir(root.join("tests/cases"))
        .unwrap()
        .map(|e| e.unwrap().path())
        .filter(|p| p.extension().is_some_and(|x| x == "py"))
        .collect();
    paths.sort();
    let mut funcs = Vec::new();
    let mut refused = Vec::new();
    let mut loaded_count = 0;
    let mut source_hash = 0xcbf29ce484222325u64;
    for path in paths {
        let content = std::fs::read(&path).unwrap();
        source_hash ^= hash(&content);
        let loaded = match crate::frontend::load(&path, crate::frontend::Choice::SourceOnly) {
            Ok(l) => l,
            Err(e) => {
                refused.push(json!({"file":path.file_name().unwrap().to_string_lossy(),"reason":e.to_string()}));
                continue;
            }
        };
        loaded_count += 1;
        match capture_loaded(&loaded) {
            Ok(captured) => {
                funcs.extend(captured.funcs);
                for (unit, reason) in captured.refused {
                    refused.push(json!({"file":path.file_name().unwrap().to_string_lossy(),"unit":unit,"reason":reason}));
                }
            }
            Err(reason) => refused
                .push(json!({"file":path.file_name().unwrap().to_string_lossy(),"reason":reason})),
        }
    }
    funcs.sort_by(|a, b| a.name.cmp(&b.name));
    (
        funcs,
        json!({"loaded_files":loaded_count,"refusals":refused,"source_checksum_fnv64":format!("{source_hash:016x}")}),
    )
}
fn distribution(values: &[f64]) -> Value {
    let mut v = values.to_vec();
    v.sort_by(f64::total_cmp);
    let q = |p: f64| {
        let x = (v.len() - 1) as f64 * p;
        let a = x.floor() as usize;
        let b = x.ceil() as usize;
        v[a] + (v[b] - v[a]) * (x - a as f64)
    };
    json!({"median_ms":q(0.5),"q1_ms":q(0.25),"q3_ms":q(0.75),"samples_ms":values})
}
fn shuffle(n: usize, seed: &mut u64) -> Vec<usize> {
    let mut v: Vec<_> = (0..n).collect();
    for i in (1..n).rev() {
        *seed ^= *seed << 13;
        *seed ^= *seed >> 7;
        *seed ^= *seed << 17;
        v.swap(i, *seed as usize % (i + 1));
    }
    v
}
fn native_hist(funcs: &[Func], repeats: usize) -> [u64; INST_KINDS] {
    let mut out = [0; INST_KINDS];
    for _ in 0..repeats {
        for f in funcs {
            for bb in &f.blocks {
                for inst in &bb.insts {
                    out[kind(inst)] += 1;
                }
            }
        }
    }
    out
}
fn bench(api: &Api, funcs: &[Func], runs: usize, label: &str) -> Value {
    let key = [42; 32];
    let packed = pack(funcs, key).unwrap();
    let original = native_hist(funcs, 1);
    assert_eq!(packed.hist, original);
    let restored = materialize(&packed.image).unwrap();
    assert_eq!(restored, funcs);
    assert_eq!(pack(&restored, key).unwrap().bytes, packed.bytes);
    let (status, copy, _) = api.process(&packed.image, 2, 1);
    assert_eq!(status, 0);
    assert_eq!(copy, packed.image);
    let (status, _, hist) = api.process(&packed.image, 1, 1);
    assert_eq!(status, 0);
    assert_eq!(hist, original);
    let (status, _, hist) = api.process(&packed.image, 3, 10);
    assert_eq!(status, 0);
    assert_eq!(hist, original.map(|n| n * 10));
    let view = open(&packed.bytes, key).unwrap();
    assert_eq!(view.index, packed.index);
    let path = PathBuf::from(env!("CARGO_MANIFEST_DIR"))
        .join("tests/.bench_artifacts/goose-snapshot")
        .join(format!("{label}.pysnap"));
    std::fs::write(&path, &packed.bytes).unwrap();
    let modes = [
        "rust_clone_ir",
        "rust_pack_index_envelope",
        "rust_open_index_envelope",
        "rust_materialize_ir",
        "rust_image_validate_copy",
        "goose_image_validate_copy",
        "rust_load_10_scans",
        "goose_load_10_scans",
        "rust_native_10_scans",
        "rust_warm_file_open",
        "goose_load_index_10_scans",
        "goose_roundtrip_materialize_ir",
    ];
    let mut times = vec![Vec::new(); modes.len()];
    let mut seed = 0xfaceu64;
    for round in 0..runs + 2 {
        for mode in shuffle(modes.len(), &mut seed) {
            let start = Instant::now();
            match mode {
                0 => {
                    black_box(black_box(funcs).to_vec());
                }
                1 => {
                    black_box(pack(black_box(funcs), key).unwrap());
                }
                2 => {
                    black_box(open(black_box(&packed.bytes), key).unwrap());
                }
                3 => {
                    black_box(materialize(black_box(&packed.image)).unwrap());
                }
                4 => {
                    black_box(validate_copy(black_box(&packed.image)).unwrap());
                }
                5 => {
                    assert_eq!(api.process(black_box(&packed.image), 0, 1).0, 0);
                }
                6 => {
                    let view = load_image(black_box(&packed.image)).unwrap();
                    black_box(histogram(&view, 10));
                }
                7 => {
                    let (s, _, h) = api.process(black_box(&packed.image), 1, 10);
                    assert_eq!(s, 0);
                    black_box(h);
                }
                8 => {
                    black_box(native_hist(black_box(funcs), 10));
                }
                9 => {
                    let bytes = std::fs::read(&path).unwrap();
                    black_box(open(&bytes, key).unwrap());
                }
                10 => {
                    let (s, _, h) = api.process(black_box(&packed.image), 3, 10);
                    assert_eq!(s, 0);
                    black_box(h);
                }
                11 => {
                    let (status, copy, _) = api.process(black_box(&packed.image), 2, 1);
                    assert_eq!(status, 0);
                    black_box(materialize(&copy).unwrap());
                }
                _ => unreachable!(),
            }
            if round >= 2 {
                times[mode].push(start.elapsed().as_secs_f64() * 1000.0);
            }
        }
    }
    let results: serde_json::Map<_, _> = modes
        .into_iter()
        .zip(times)
        .map(|(m, v)| (m.to_string(), distribution(&v)))
        .collect();
    let insts: usize = funcs
        .iter()
        .flat_map(|f| &f.blocks)
        .map(|b| b.insts.len())
        .sum();
    let blocks: usize = funcs.iter().map(|f| f.blocks.len()).sum();
    json!({"workload":label,"functions":funcs.len(),"blocks":blocks,"instructions":insts,"inline_ir_lower_bound_bytes":insts*size_of::<Inst>()+blocks*size_of::<Block>()+funcs.len()*size_of::<Func>(),"inline_inst_bytes":insts*size_of::<Inst>(),"inline_block_bytes":blocks*size_of::<Block>(),"image_bytes":packed.image.len(),"indexed_envelope_bytes":packed.bytes.len(),"instruction_index_bytes":packed.index.len()*4,"covered_instruction_kinds":packed.hist.iter().filter(|n|**n>0).count(),"instruction_histogram":packed.hist.to_vec(),"results":results})
}

#[test]
#[ignore = "requires optional Goose snapshot library; benchmarks/bench_goose_snapshot.py"]
fn roundtrip_conformance_and_benchmark() {
    let api = Api::load();
    execute_restored_bodies(&api);
    let key = [0; 32];
    let sample = pack(&synthetic(), key).unwrap();
    assert_eq!(api.process(&sample.image, 2, 1).1, sample.image);
    let mut seed = 0xf00du64;
    for i in 0..512 {
        let mut bytes = sample.image.clone();
        seed ^= seed << 13;
        seed ^= seed >> 7;
        seed ^= seed << 17;
        let at = seed as usize % bytes.len();
        bytes[at] ^= (1 + (i % 255)) as u8;
        let rust = load_image(&bytes).is_ok();
        let goose = api.process(&bytes, 0, 1).0 == 0;
        assert_eq!(rust, goose, "mutation {i}, offset {at}");
    }
    for n in [0, 1, sample.image.len() - 1] {
        assert_eq!(api.process(&sample.image[..n], 0, 1).0, -1);
    }
    let empty = pack(&[], key).unwrap();
    assert_eq!(api.process(&empty.image, 0, 1).0, 0);
    let (funcs, coverage) = corpus();
    assert!(!funcs.is_empty());
    let packed = pack(&funcs, key).unwrap();
    let restored = materialize(&packed.image).unwrap();
    assert_eq!(restored, funcs);
    for (a, b) in funcs.iter().zip(&restored) {
        assert_eq!(
            crate::ir::verify::verify_func(a),
            crate::ir::verify::verify_func(b)
        );
    }
    assert_eq!(api.process(&packed.image, 2, 1).1, packed.image);
    let artifacts =
        PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("tests/.bench_artifacts/goose-snapshot");
    std::fs::create_dir_all(&artifacts).unwrap();
    std::fs::write(artifacts.join("corpus.pysnap"), &packed.bytes).unwrap();
    let runs = std::env::var("PYIB_SNAPSHOT_RUNS")
        .ok()
        .map(|s| s.parse::<usize>().unwrap())
        .unwrap_or(0);
    if runs == 0 {
        return;
    }
    assert!(runs >= 3);
    println!(
        "pyib-snapshot-result {}",
        json!({"coverage":coverage,"result":bench(&api,&funcs,runs,"real_corpus")})
    );
    let factor = (2_000_000 / packed.image.len().max(1)).clamp(2, 16);
    let scaled: Vec<_> = (0..factor).flat_map(|_| funcs.iter().cloned()).collect();
    println!(
        "pyib-snapshot-result {}",
        json!({"synthetic_repeat":factor,"result":bench(&api,&scaled,runs,"repeated_corpus")})
    );
}

#[test]
#[ignore = "isolated RSS-budget worker; use benchmarks/bench_goose_memory.py"]
fn memory_worker() {
    let path = std::env::var("PYIB_MEMORY_IMAGE").expect("memory image path");
    let mode = std::env::var("PYIB_MEMORY_MODE").expect("memory representation");
    let image = std::fs::read(path).unwrap();
    let hist = match mode.as_str() {
        "rust_native" => {
            let funcs = materialize_limited(&image, 128 * 1024 * 1024, 512 * 1024 * 1024).unwrap();
            drop(image);
            let h = native_hist(black_box(&funcs), 10);
            black_box(&funcs);
            h
        }
        "rust_packed" => {
            let view = load_image_limited(&image, 128 * 1024 * 1024).unwrap();
            drop(image);
            let h = histogram(black_box(&view), 10);
            black_box(&view);
            h
        }
        "goose" => {
            let api = Api::load();
            let (status, _, h) = api.process(&image, 3, 10);
            assert_eq!(status, 0);
            h
        }
        _ => panic!("unknown memory mode"),
    };
    println!("PYIB_MEMORY_CHECKSUM {}", json!(hist.to_vec()));
}
