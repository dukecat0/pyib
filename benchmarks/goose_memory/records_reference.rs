//! Streaming checksum for the shared xorshift-generated record input.
//! It allocates no record collection and is independent of the stored layouts.
mod bench;
use bench::*;
fn main() {
    let n: i64 = std::env::args().nth(1).unwrap().parse().unwrap();
    let mut r = 12345u64;
    let mut total = 0i64;
    for _ in 0..n {
        r = xs_next(r);
        let id = xs_mod(r >> 3, 100000);
        total += match xs_mod(r, 8) {
            0..=3 => id + xs_mod(r >> 20, 201) - 100 + xs_mod(r >> 40, 201) - 100,
            4..=5 => {
                let seed = xs_next(r);
                id + 4 + xs_mod(seed, 12) + b'a' as i64 + xs_mod(xs_next(seed), 26)
            }
            6 => id + xs_mod(r >> 20, 256),
            _ => 1,
        };
    }
    emit(n);
    emit(total * 4);
}
