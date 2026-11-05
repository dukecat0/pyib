//! Safe byte-packed Rust control for Goose's upstream mixed-record benchmark.
//! Same xorshift input, four scans and checksum; explicit layout and parsing.
mod bench;
use bench::*;

const N: i64 = 1000000; // BENCH_N
const PASSES: usize = 4;
fn append_i32(out: &mut Vec<u8>, value: i32) {
    out.extend_from_slice(&value.to_le_bytes());
}
fn read<const K: usize>(bytes: &[u8], pos: &mut usize) -> [u8; K] {
    let result = bytes[*pos..*pos + K].try_into().unwrap();
    *pos += K;
    result
}
fn main() {
    // The deterministic input averages less than 10 bytes/record. Capacity is
    // a performance choice; Vec can still grow if a different input needs it.
    let mut log = Vec::with_capacity(N as usize * 10);
    let mut r = 12345u64;
    for _ in 0..N {
        r = xs_next(r);
        let id = xs_mod(r >> 3, 100000) as i32;
        match xs_mod(r, 8) {
            0..=3 => {
                log.push(1);
                append_i32(&mut log, id);
                log.extend_from_slice(&((xs_mod(r >> 20, 201) - 100) as i16).to_le_bytes());
                log.extend_from_slice(&((xs_mod(r >> 40, 201) - 100) as i16).to_le_bytes());
            }
            4..=5 => {
                log.push(2);
                append_i32(&mut log, id);
                let mut seed = xs_next(r);
                let n = 4 + xs_mod(seed, 12);
                log.push(n as u8);
                for _ in 0..n {
                    seed = xs_next(seed);
                    log.push(b'a' + xs_mod(seed, 26) as u8);
                }
            }
            6 => {
                log.push(3);
                append_i32(&mut log, id);
                log.push(xs_mod(r >> 20, 256) as u8);
            }
            _ => log.push(0),
        }
    }
    let mut total = 0i64;
    for _ in 0..PASSES {
        let mut pos = 0usize;
        let mut count = 0;
        while pos < log.len() {
            let tag = read::<1>(&log, &mut pos)[0];
            total += match tag {
                0 => 1,
                1 => {
                    let id = i32::from_le_bytes(read(&log, &mut pos));
                    let dx = i16::from_le_bytes(read(&log, &mut pos));
                    let dy = i16::from_le_bytes(read(&log, &mut pos));
                    id as i64 + dx as i64 + dy as i64
                }
                2 => {
                    let id = i32::from_le_bytes(read(&log, &mut pos));
                    let n = read::<1>(&log, &mut pos)[0] as usize;
                    let text = &log[pos..pos + n];
                    pos += n;
                    id as i64 + n as i64 + text[0] as i64
                }
                3 => {
                    let id = i32::from_le_bytes(read(&log, &mut pos));
                    id as i64 + read::<1>(&log, &mut pos)[0] as i64
                }
                _ => panic!("invalid tag"),
            };
            count += 1;
        }
        assert_eq!(count, N);
    }
    emit(N);
    emit(total);
}
