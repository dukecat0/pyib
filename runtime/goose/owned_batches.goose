// Stateless byte kernels. C/its existing collector own each batch's buffer.
// No Python object handles or persistent Goose owners cross this boundary.
export fn pyib_goose_batch_append(out:u8[:], text:const u8[:]) -> i64 {
    var n = text.len;
    var at:i64 = 0;
    loop {
        if at >= out.len { return -1; }
        var byte = (n & 127) as u8;
        n = n >> 7;
        if n != 0 { byte = byte | 128; }
        out[at] = byte;
        at++;
        if n == 0 { break; }
    }
    if text.len > out.len - at { return -1; }
    for i in text.len { out[at + i] = text[i]; }
    return at + text.len;
}
export fn pyib_goose_batch_join(data:const u8[:], separator:const u8[:], out:u8[:], count:i64) -> i64 {
    var pos:i64 = 0;
    var written:i64 = 0;
    for element in count {
        if element != 0 {
            if separator.len > out.len - written { return -1; }
            for i in separator.len { out[written + i] = separator[i]; }
            written += separator.len;
        }
        var size:i64 = 0;
        var shift:i64 = 0;
        loop {
            if pos >= data.len || shift > 28 { return -1; }
            let byte = data[pos]; pos++;
            size = size | ((byte & 127) as i64 << shift);
            if (byte & 128) == 0 { break; }
            shift += 7;
        }
        if size > data.len - pos || size > out.len - written { return -1; }
        for i in size { out[written + i] = data[pos + i]; }
        pos += size; written += size;
    }
    if pos != data.len { return -1; }
    return written;
}
fn main() {}
