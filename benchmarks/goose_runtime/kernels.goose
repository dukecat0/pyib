// Runtime experiments. The collector and Python object identity stay in Pyib.
import ffi;
import std;
extern fn bridge_bits(value:f64) -> u64;
extern fn bridge_ref_new(i:i64) -> f64;
extern fn bridge_ref_score(value:f64) -> u64;
extern fn bridge_pin(value:f64, tag:i32) -> i32;
extern fn bridge_unpin(pin:i32);
extern fn bridge_str_ptr(value:f64) -> u64;
extern fn bridge_str_len(value:f64) -> i64;
extern fn bridge_publish(bytes:const u8[:]) -> f64;
extern fn bridge_alloc(length:i64) -> u64;
extern fn bridge_copy_string(buffer:u64, offset:i64, value:f64) -> i64;
extern fn bridge_copy_bytes(buffer:u64, offset:i64, bytes:const u8[:]);
extern fn bridge_adopt(buffer:u64, length:i64) -> f64;
extern fn bridge_write(file:f64, bytes:const u8[:]);
extern fn bridge_poll();
extern fn bridge_visit_root(value:f64,tag:i32);
extern fn bridge_list_new(n:i64) -> f64;
extern fn bridge_list_text(list:f64,bytes:const u8[:]);

enum Value {
    None, False, True,
    Int { x:f64 }, Float { x:f64 },
    String { x:f64 }, List { x:f64 },
}
var values:Value..[>..] = [];
var offsets:(Value..&<u32 in values>)[>..] = [];
var selected:Value..[>..] = [];
var indexed = false;
var pin_roots = false;
var pins:i32[>..] = [];

fn add(value:Value) {
    let reference = values.push(value);
    if indexed { offsets.push(reference); }
}
export fn runtime_begin(use_index:i32) { indexed = use_index != 0; pin_roots = false; }
export fn runtime_root_mode(use_pins:i32) { pin_roots = use_pins != 0; }
export fn runtime_add(payload:f64, tag:i32) -> i32 {
    if tag == 10 { add(Value.None); }
    else if tag == 1 { if payload == 0 { add(Value.False); } else { add(Value.True); } }
    else if tag == 18 { add(Value.Int {x:payload}); }
    else if tag == 0 { add(Value.Float {x:payload}); }
    else if tag == 4 { if pin_roots { pins.push(bridge_pin(payload,tag)); } add(Value.String {x:payload}); }
    else if tag == 5 { if pin_roots { pins.push(bridge_pin(payload,tag)); } add(Value.List {x:payload}); }
    else { return -1; }
    return 0;
}
export fn runtime_build(n:i64, kind:i32, use_index:i32, use_pins:i32) {
    runtime_begin(use_index);
    runtime_root_mode(use_pins);
    for i in n {
        if kind == 2 { runtime_add(bridge_ref_new(i),4); }
        else if kind == 1 { add(Value.Int {x:i}); }
        else {
            let k = i % 10;
            if k < 5 { add(Value.None); }
            else if k == 5 { add(Value.False); }
            else if k == 6 { add(Value.True); }
            else if k == 7 { add(Value.Int {x:i}); }
            else if k == 8 { add(Value.Float {x:i + 0.25}); }
            else { add(Value.Int {x:0.0 - i}); }
        }
    }
}
fn parts(v:const Value..&) -> i32, f64 {
    match v {
        None => { return 10,0.0; }, False => { return 1,0.0; }, True => { return 1,1.0; },
        Int x => { return 18,x.x; }, Float x => { return 0,x.x; },
        String x => { return 4,x.x; }, List x => { return 5,x.x; },
    }

}
fn digest(h:u64,v:const Value..&) -> u64 {
    let tag,payload = parts(v);
    let word = if tag == 4 {bridge_ref_score(payload)} else {bridge_bits(payload)};
    return ((h ^ tag as u64) * 1099511628211 ^ word) * 1099511628211;
}
export fn runtime_scan(passes:i32) -> u64 {
    var h:u64 = 14695981039346656037;
    for pass in passes {
        if indexed {
            for i in offsets.len { h = digest(h,offsets[(i * 7919) % offsets.len]); }
        } else { for v in values { h = digest(h,v); } }
    }
    return h;
}
// Fixed-value copy avoids the pinned compiler's unaligned literal-push store.
fn select_value(value:Value) { selected.push(value); }
export fn runtime_filter(passes:i32) -> u64 {
    var h:u64 = 14695981039346656037;
    for pass in passes {
        selected.clear();
        for v in values {
            match v { Int x => { select_value(Value.Int {x:x.x * 3.0 + 1.0}); }, _ => {} }
        }
        for v in selected { h = digest(h,v); }
    }
    selected.clear();
    return h;
}
export fn runtime_payload(i:i64) -> f64 { let tag,payload = parts(offsets[i]); return payload; }
export fn runtime_tag(i:i64) -> i32 { let tag,payload = parts(offsets[i]); return tag; }
export fn runtime_storage() -> i64 { return values.bytes_of().len + offsets.len * 4 + pins.len * 4; }
export fn runtime_visit_roots() {
    for v in values { match v {
        String s => { bridge_visit_root(s.x,4); }, List l => { bridge_visit_root(l.x,5); }, _ => {}
    } }
}
export fn runtime_clear() {
    for pin in pins { bridge_unpin(pin); }
    pins.clear();
    offsets.clear();
    values.clear();
    selected.clear();
}

// Own the output in Goose, then copy it into the current runtime's string heap.
export fn runtime_join_owned(ids:const f64[:], separator:const u8[:]) -> f64 {
    var out:u8[>..] = [];
    for i in ids.len {
        if i != 0 { out.append(separator); }
        ffi::bytes(bridge_str_ptr(ids[i]),bridge_str_len(ids[i]),out);
    }
    return bridge_publish(out);
}
// Same ownership boundary as today's C join. Goose owns ordering/length policy;
// scalar C adapters allocate/copy/adopt bytes with the existing runtime allocator.
export fn runtime_join_direct(ids:const f64[:], separator:const u8[:]) -> f64 {
    var total:i64 = 0;
    for id in ids { total += bridge_str_len(id); }
    if ids.len > 0 { total += (ids.len - 1) * separator.len; }
    let buffer = bridge_alloc(total);
    var pos:i64 = 0;
    for i in ids.len {
        if i != 0 { bridge_copy_bytes(buffer,pos,separator); pos += separator.len; }
        pos += bridge_copy_string(buffer,pos,ids[i]);
    }
    return bridge_adopt(buffer,total);
}
// String/None fields, comma/double-quote, QUOTE_MINIMAL, CRLF. Fixtures include
// UTF-8, embedded NUL, quotes, CR/LF, empty fields, and the one-empty-field rule.
export fn runtime_csv(ids:const f64[:], tags:const i32[:], file:f64, rows:i32) {
    for row in rows {
        var out:u8[>..] = [];
        for i in ids.len {
            if i != 0 { out.push(','); }
            var field:u8[>..] = [];
            if tags[i] == 4 { ffi::bytes(bridge_str_ptr(ids[i]),bridge_str_len(ids[i]),field); }
            var quote = ids.len == 1 && field.len == 0;
            for c in field { if c == ',' || c == '"' || c == '\r' || c == '\n' { quote = true; } }
            if quote { out.push('"'); }
            for c in field { if quote && c == '"' { out.push('"'); } out.push(c); }
            if quote { out.push('"'); }
        }
        out.append("\r\n");
        bridge_write(file,out);
        bridge_poll();
    }
}
// Reuse scratch owners across all rows, matching the C reuse control.
export fn runtime_csv_reuse(ids:const f64[:], tags:const i32[:], file:f64, rows:i32) {
    var out:u8[>..] = [];
    var field:u8[>..] = [];
    for row in rows {
        out.clear();
        for i in ids.len {
            if i != 0 { out.push(','); }
            field.clear();
            if tags[i] == 4 { ffi::bytes(bridge_str_ptr(ids[i]),bridge_str_len(ids[i]),field); }
            var quote = ids.len == 1 && field.len == 0;
            for c in field { if c == ',' || c == '"' || c == '\r' || c == '\n' { quote = true; } }
            if quote { out.push('"'); }
            for c in field { if quote && c == '"' { out.push('"'); } out.push(c); }
            if quote { out.push('"'); }
        }
        out.append("\r\n");
        bridge_write(file,out);
        bridge_poll();
    }
}
// Non-escaping string batch: contents owned inline; no externally visible
// Python identities exist until the explicit materialization boundary.
struct Text { text:u8[varint] }
var texts:Text[>..] = [];
export fn runtime_text_build(n:i64) {
    for i in n {
        var word:u8[..32] = [];
        word.append("item");
        format_uint(word,i as u64,10,12,'0');
        texts.push(Text {text:word});
    }
}
export fn runtime_text_scan(passes:i32) -> u64 {
    var h:u64 = 14695981039346656037;
    for pass in passes { for t in texts {
        var word:u64 = 14695981039346656037;
        for c in t.text { word = (word ^ c as u64) * 1099511628211; }
        h = ((h ^ 4) * 1099511628211 ^ word) * 1099511628211;
    } }
    return h;
}
export fn runtime_text_materialize() -> f64 {
    let list = bridge_list_new(texts.len);
    for t in texts { bridge_list_text(list,t.text); }
    return list;
}
export fn runtime_text_storage() -> i64 { return texts.bytes_of().len; }
export fn runtime_text_clear() { texts.clear(); }
fn main() {}
