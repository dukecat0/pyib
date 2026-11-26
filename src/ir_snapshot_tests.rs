use super::*;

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
