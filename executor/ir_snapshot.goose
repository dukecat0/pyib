import snapshot_schema;
extern fn snapshot_observe(bytes: const u8[:]);

fn valid_constant(tree: ConstTree&) -> bool {
    let n = tree.nodes.len;
    if n == 0 { return false; }
    var used: u8[>..] = [];
    for i in n { used.push(0); }
    var depths: u32[>..] = [];
    var index = 0;
    for node in tree.nodes {
        var depth: u32 = 1;
        match node {
            V_Tuple &t => {
                for child in t.f_p0 {
                    let i = child as i64;
                    if i >= index || used[i] != 0 { return false; }
                    used[i] = 1;
                    if depths[i] + 1 > depth { depth = depths[i] + 1; }
                }
            },
            _ => {},
        }
        if depth > 64 { return false; }
        depths.push(depth);
        index++;
    }
    for i in n - 1 { if used[i] == 0 { return false; } }
    return true;
}

// Structural validation + owned loading, then optional offset index / histogram.
// The containing Rust envelope validates schema/version/context and checksums.
export fn pyib_snapshot_process(image: const u8[:], output: u8[:],
                               hist: u64[:], mode:i32,
                               repeats:i32) -> i32 {
    var data, ok = from_bytes<IRFunc[>..]>(image);
    if !ok { return -1; }
    for func in data {
        for bb in func.f_blocks {
            for inst in bb.f_insts {
                match inst { V_Const &c => { if !valid_constant(c.f_value) { return -1; } }, _ => {} }
            }
        }
    }
    snapshot_observe(data.bytes_of());
    if mode == 0 { return 0; }
    if mode == 2 {
        let copy = data.to_bytes();
        if copy.len != output.len { return -1; }
        for i in copy.len { output[i] = copy[i]; }
        return 0;
    }
    for h in hist.len { hist[h] = 0; }
    if mode == 3 {
        // Borrow typed instructions from the owned snapshot once. Repeated
        // passes index this fixed-size pointer array, avoiding nested size walks.
        var refs: IRInst..&[>..] = [];
        for func in data { for bb in func.f_blocks { for inst in bb.f_insts { refs.push(inst); } } }
        for pass in repeats {
            for i in refs.len {
                let inst = refs[refs.len - 1 - i];
                let tag = snapshot_kind(inst);
                if tag >= hist.len { return -1; }
                hist[tag]++;
            }
        }
        return 0;
    }
    for pass in repeats {
        var pos = 0;
        for func in data {
            for bb in func.f_blocks {
                for inst in bb.f_insts {
                    let tag = snapshot_kind(inst);
                    if tag >= hist.len { return -1; }
                    hist[tag]++;
                    pos++;
                }
            }
        }

    }
    return 0;
}
fn main() {}
