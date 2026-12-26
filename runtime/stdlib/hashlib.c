/* Native `_hashlib` runtime primitives: MD5, SHA-1, SHA-224, SHA-256,
 * SHA-384, SHA-512, BLAKE2b, BLAKE2s, and PBKDF2-HMAC.
 *
 * Self-contained, zero-dependency, RFC-exact implementations using `memcpy`
 * for unaligned loads/stores so UBSan stays clean. Fallible helpers return a
 * 2-tuple `(result, err)` where `err` is `None` on success or a `str` message. */

#include "pyib_rt.h"

#include <ctype.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

static inline uint32_t rotl32(uint32_t x, int n) { return (x << n) | (x >> (32 - n)); }
static inline uint32_t rotr32(uint32_t x, int n) { return (x >> n) | (x << (32 - n)); }
static inline uint64_t rotr64(uint64_t x, int n) { return (x >> n) | (x << (64 - n)); }

static inline uint32_t load_le32(const uint8_t *p) {
    return (uint32_t)p[0] | ((uint32_t)p[1] << 8) | ((uint32_t)p[2] << 16) | ((uint32_t)p[3] << 24);
}
static inline void store_le32(uint8_t *p, uint32_t v) {
    p[0] = (uint8_t)(v & 0xff); p[1] = (uint8_t)((v >> 8) & 0xff);
    p[2] = (uint8_t)((v >> 16) & 0xff); p[3] = (uint8_t)((v >> 24) & 0xff);
}
static inline uint32_t load_be32(const uint8_t *p) {
    return ((uint32_t)p[0] << 24) | ((uint32_t)p[1] << 16) | ((uint32_t)p[2] << 8) | (uint32_t)p[3];
}
static inline void store_be32(uint8_t *p, uint32_t v) {
    p[0] = (uint8_t)((v >> 24) & 0xff); p[1] = (uint8_t)((v >> 16) & 0xff);
    p[2] = (uint8_t)((v >> 8) & 0xff); p[3] = (uint8_t)(v & 0xff);
}
static inline uint64_t load_le64(const uint8_t *p) {
    return (uint64_t)load_le32(p) | ((uint64_t)load_le32(p + 4) << 32);
}
static inline void store_le64(uint8_t *p, uint64_t v) {
    store_le32(p, (uint32_t)(v & 0xffffffffu));
    store_le32(p + 4, (uint32_t)(v >> 32));
}
static inline uint64_t load_be64(const uint8_t *p) {
    return ((uint64_t)load_be32(p) << 32) | (uint64_t)load_be32(p + 4);
}
static inline void store_be64(uint8_t *p, uint64_t v) {
    store_be32(p, (uint32_t)(v >> 32));
    store_be32(p + 4, (uint32_t)(v & 0xffffffffu));
}

/* ==================== MD5 (RFC 1321) ==================== */
typedef struct {
    uint32_t h[4];
    uint64_t count;
    uint8_t buf[64];
    size_t buflen;
} Md5Ctx;

static const uint32_t MD5_K[64] = {
    0xd76aa478u,0xe8c7b756u,0x242070dbu,0xc1bdceeeu,0xf57c0fafu,0x4787c62au,0xa8304613u,0xfd469501u,
    0x698098d8u,0x8b44f7afu,0xffff5bb1u,0x895cd7beu,0x6b901122u,0xfd987193u,0xa679438eu,0x49b40821u,
    0xf61e2562u,0xc040b340u,0x265e5a51u,0xe9b6c7aau,0xd62f105du,0x02441453u,0xd8a1e681u,0xe7d3fbc8u,
    0x21e1cde6u,0xc33707d6u,0xf4d50d87u,0x455a14edu,0xa9e3e905u,0xfcefa3f8u,0x676f02d9u,0x8d2a4c8au,
    0xfffa3942u,0x8771f681u,0x6d9d6122u,0xfde5380cu,0xa4beea44u,0x4bdecfa9u,0xf6bb4b60u,0xbebfbc70u,
    0x289b7ec6u,0xeaa127fau,0xd4ef3085u,0x04881d05u,0xd9d4d039u,0xe6db99e5u,0x1fa27cf8u,0xc4ac5665u,
    0xf4292244u,0x432aff97u,0xab9423a7u,0xfc93a039u,0x655b59c3u,0x8f0ccc92u,0xffeff47du,0x85845dd1u,
    0x6fa87e4fu,0xfe2ce6e0u,0xa3014314u,0x4e0811a1u,0xf7537e82u,0xbd3af235u,0x2ad7d2bbu,0xeb86d391u
};
static const int MD5_S[64] = {
    7,12,17,22, 7,12,17,22, 7,12,17,22, 7,12,17,22,
    5, 9,14,20, 5, 9,14,20, 5, 9,14,20, 5, 9,14,20,
    4,11,16,23, 4,11,16,23, 4,11,16,23, 4,11,16,23,
    6,10,15,21, 6,10,15,21, 6,10,15,21, 6,10,15,21
};

static void md5_init(Md5Ctx *c) {
    c->h[0] = 0x67452301u; c->h[1] = 0xefcdab89u; c->h[2] = 0x98badcfeu; c->h[3] = 0x10325476u;
    c->count = 0; c->buflen = 0;
}
static void md5_compress(Md5Ctx *c, const uint8_t b[64]) {
    uint32_t m[16];
    for (int i = 0; i < 16; i++) m[i] = load_le32(b + i * 4);
    uint32_t a = c->h[0], bb = c->h[1], cc = c->h[2], d = c->h[3];
    for (int i = 0; i < 64; i++) {
        uint32_t f, g;
        if (i < 16) { f = (bb & cc) | ((~bb) & d); g = (uint32_t)i; }
        else if (i < 32) { f = (d & bb) | ((~d) & cc); g = (uint32_t)((5 * i + 1) & 15); }
        else if (i < 48) { f = bb ^ cc ^ d; g = (uint32_t)((3 * i + 5) & 15); }
        else { f = cc ^ (bb | (~d)); g = (uint32_t)((7 * i) & 15); }
        uint32_t tmp = d;
        d = cc; cc = bb;
        bb = bb + rotl32(a + f + MD5_K[i] + m[g], MD5_S[i]);
        a = tmp;
    }
    c->h[0] += a; c->h[1] += bb; c->h[2] += cc; c->h[3] += d;
}
static void md5_update(Md5Ctx *c, const uint8_t *data, size_t len) {
    c->count += len;
    while (len > 0) {
        size_t take = 64 - c->buflen;
        if (take > len) take = len;
        memcpy(c->buf + c->buflen, data, take);
        c->buflen += take; data += take; len -= take;
        if (c->buflen == 64) { md5_compress(c, c->buf); c->buflen = 0; }
    }
}
static void md5_final(Md5Ctx c, uint8_t out[16]) {
    uint64_t bits = c.count * 8;
    uint8_t pad = 0x80;
    md5_update(&c, &pad, 1);
    uint8_t zero = 0;
    while (c.buflen != 56) md5_update(&c, &zero, 1);
    uint8_t lenbuf[8];
    store_le64(lenbuf, bits);
    md5_update(&c, lenbuf, 8);
    for (int i = 0; i < 4; i++) store_le32(out + i * 4, c.h[i]);
}

/* ==================== SHA-1 (FIPS 180-4) ==================== */
typedef struct {
    uint32_t h[5];
    uint64_t count;
    uint8_t buf[64];
    size_t buflen;
} Sha1Ctx;

static void sha1_init(Sha1Ctx *c) {
    c->h[0] = 0x67452301u; c->h[1] = 0xefcdab89u; c->h[2] = 0x98badcfeu;
    c->h[3] = 0x10325476u; c->h[4] = 0xc3d2e1f0u;
    c->count = 0; c->buflen = 0;
}
static void sha1_compress(Sha1Ctx *c, const uint8_t b[64]) {
    uint32_t w[80];
    for (int i = 0; i < 16; i++) w[i] = load_be32(b + i * 4);
    for (int i = 16; i < 80; i++) w[i] = rotl32(w[i - 3] ^ w[i - 8] ^ w[i - 14] ^ w[i - 16], 1);
    uint32_t a = c->h[0], bb = c->h[1], cc = c->h[2], d = c->h[3], e = c->h[4];
    for (int i = 0; i < 80; i++) {
        uint32_t f, k;
        if (i < 20) { f = (bb & cc) | ((~bb) & d); k = 0x5a827999u; }
        else if (i < 40) { f = bb ^ cc ^ d; k = 0x6ed9eba1u; }
        else if (i < 60) { f = (bb & cc) | (bb & d) | (cc & d); k = 0x8f1bbcdcu; }
        else { f = bb ^ cc ^ d; k = 0xca62c1d6u; }
        uint32_t tmp = rotl32(a, 5) + f + e + k + w[i];
        e = d; d = cc; cc = rotl32(bb, 30); bb = a; a = tmp;
    }
    c->h[0] += a; c->h[1] += bb; c->h[2] += cc; c->h[3] += d; c->h[4] += e;
}
static void sha1_update(Sha1Ctx *c, const uint8_t *data, size_t len) {
    c->count += len;
    while (len > 0) {
        size_t take = 64 - c->buflen;
        if (take > len) take = len;
        memcpy(c->buf + c->buflen, data, take);
        c->buflen += take; data += take; len -= take;
        if (c->buflen == 64) { sha1_compress(c, c->buf); c->buflen = 0; }
    }
}
static void sha1_final(Sha1Ctx c, uint8_t out[20]) {
    uint64_t bits = c.count * 8;
    uint8_t pad = 0x80;
    sha1_update(&c, &pad, 1);
    uint8_t zero = 0;
    while (c.buflen != 56) sha1_update(&c, &zero, 1);
    uint8_t lenbuf[8];
    store_be64(lenbuf, bits);
    sha1_update(&c, lenbuf, 8);
    for (int i = 0; i < 5; i++) store_be32(out + i * 4, c.h[i]);
}

/* ==================== SHA-256 / SHA-224 (FIPS 180-4) ==================== */
typedef struct {
    uint32_t h[8];
    uint64_t count;
    uint8_t buf[64];
    size_t buflen;
    int is_224;
} Sha256Ctx;

static const uint32_t SHA256_K[64] = {
    0x428a2f98u,0x71374491u,0xb5c0fbcfu,0xe9b5dba5u,0x3956c25bu,0x59f111f1u,0x923f82a4u,0xab1c5ed5u,
    0xd807aa98u,0x12835b01u,0x243185beu,0x550c7dc3u,0x72be5d74u,0x80deb1feu,0x9bdc06a7u,0xc19bf174u,
    0xe49b69c1u,0xefbe4786u,0x0fc19dc6u,0x240ca1ccu,0x2de92c6fu,0x4a7484aau,0x5cb0a9dcu,0x76f988dau,
    0x983e5152u,0xa831c66du,0xb00327c8u,0xbf597fc7u,0xc6e00bf3u,0xd5a79147u,0x06ca6351u,0x14292967u,
    0x27b70a85u,0x2e1b2138u,0x4d2c6dfcu,0x53380d13u,0x650a7354u,0x766a0abbu,0x81c2c92eu,0x92722c85u,
    0xa2bfe8a1u,0xa81a664bu,0xc24b8b70u,0xc76c51a3u,0xd192e819u,0xd6990624u,0xf40e3585u,0x106aa070u,
    0x19a4c116u,0x1e376c08u,0x2748774cu,0x34b0bcb5u,0x391c0cb3u,0x4ed8aa4au,0x5b9cca4fu,0x682e6ff3u,
    0x748f82eeu,0x78a5636fu,0x84c87814u,0x8cc70208u,0x90befffau,0xa4506cebu,0xbef9a3f7u,0xc67178f2u
};

static void sha256_init(Sha256Ctx *c, int is_224) {
    c->is_224 = is_224;
    if (is_224) {
        c->h[0]=0xc1059ed8u; c->h[1]=0x367cd507u; c->h[2]=0x3070dd17u; c->h[3]=0xf70e5939u;
        c->h[4]=0xffc00b31u; c->h[5]=0x68581511u; c->h[6]=0x64f98fa7u; c->h[7]=0xbefa4fa4u;
    } else {
        c->h[0]=0x6a09e667u; c->h[1]=0xbb67ae85u; c->h[2]=0x3c6ef372u; c->h[3]=0xa54ff53au;
        c->h[4]=0x510e527fu; c->h[5]=0x9b05688cu; c->h[6]=0x1f83d9abu; c->h[7]=0x5be0cd19u;
    }
    c->count = 0; c->buflen = 0;
}
static void sha256_compress(Sha256Ctx *c, const uint8_t b[64]) {
    uint32_t w[64];
    for (int i = 0; i < 16; i++) w[i] = load_be32(b + i * 4);
    for (int i = 16; i < 64; i++) {
        uint32_t s0 = rotr32(w[i - 15], 7) ^ rotr32(w[i - 15], 18) ^ (w[i - 15] >> 3);
        uint32_t s1 = rotr32(w[i - 2], 17) ^ rotr32(w[i - 2], 19) ^ (w[i - 2] >> 10);
        w[i] = w[i - 16] + s0 + w[i - 7] + s1;
    }
    uint32_t a=c->h[0], bb=c->h[1], cc=c->h[2], d=c->h[3];
    uint32_t e=c->h[4], f=c->h[5], g=c->h[6], hh=c->h[7];
    for (int i = 0; i < 64; i++) {
        uint32_t S1 = rotr32(e, 6) ^ rotr32(e, 11) ^ rotr32(e, 25);
        uint32_t ch = (e & f) ^ ((~e) & g);
        uint32_t t1 = hh + S1 + ch + SHA256_K[i] + w[i];
        uint32_t S0 = rotr32(a, 2) ^ rotr32(a, 13) ^ rotr32(a, 22);
        uint32_t maj = (a & bb) ^ (a & cc) ^ (bb & cc);
        uint32_t t2 = S0 + maj;
        hh = g; g = f; f = e; e = d + t1;
        d = cc; cc = bb; bb = a; a = t1 + t2;
    }
    c->h[0]+=a; c->h[1]+=bb; c->h[2]+=cc; c->h[3]+=d;
    c->h[4]+=e; c->h[5]+=f; c->h[6]+=g; c->h[7]+=hh;
}
static void sha256_update(Sha256Ctx *c, const uint8_t *data, size_t len) {
    c->count += len;
    while (len > 0) {
        size_t take = 64 - c->buflen;
        if (take > len) take = len;
        memcpy(c->buf + c->buflen, data, take);
        c->buflen += take; data += take; len -= take;
        if (c->buflen == 64) { sha256_compress(c, c->buf); c->buflen = 0; }
    }
}
static void sha256_final(Sha256Ctx c, uint8_t *out) {
    uint64_t bits = c.count * 8;
    uint8_t pad = 0x80;
    sha256_update(&c, &pad, 1);
    uint8_t zero = 0;
    while (c.buflen != 56) sha256_update(&c, &zero, 1);
    uint8_t lenbuf[8];
    store_be64(lenbuf, bits);
    sha256_update(&c, lenbuf, 8);
    int words = c.is_224 ? 7 : 8;
    for (int i = 0; i < words; i++) store_be32(out + i * 4, c.h[i]);
}

/* ==================== SHA-512 / SHA-384 (FIPS 180-4) ==================== */
typedef struct {
    uint64_t h[8];
    uint64_t count_lo, count_hi;
    uint8_t buf[128];
    size_t buflen;
    int is_384;
} Sha512Ctx;

static const uint64_t SHA512_K[80] = {
    0x428a2f98d728ae22ULL,0x7137449123ef65cdULL,0xb5c0fbcfec4d3b2fULL,0xe9b5dba58189dbbcULL,
    0x3956c25bf348b538ULL,0x59f111f1b605d019ULL,0x923f82a4af194f9bULL,0xab1c5ed5da6d8118ULL,
    0xd807aa98a3030242ULL,0x12835b0145706fbeULL,0x243185be4ee4b28cULL,0x550c7dc3d5ffb4e2ULL,
    0x72be5d74f27b896fULL,0x80deb1fe3b1696b1ULL,0x9bdc06a725c71235ULL,0xc19bf174cf692694ULL,
    0xe49b69c19ef14ad2ULL,0xefbe4786384f25e3ULL,0x0fc19dc68b8cd5b5ULL,0x240ca1cc77ac9c65ULL,
    0x2de92c6f592b0275ULL,0x4a7484aa6ea6e483ULL,0x5cb0a9dcbd41fbd4ULL,0x76f988da831153b5ULL,
    0x983e5152ee66dfabULL,0xa831c66d2db43210ULL,0xb00327c898fb213fULL,0xbf597fc7beef0ee4ULL,
    0xc6e00bf33da88fc2ULL,0xd5a79147930aa725ULL,0x06ca6351e003826fULL,0x142929670a0e6e70ULL,
    0x27b70a8546d22ffcULL,0x2e1b21385c26c926ULL,0x4d2c6dfc5ac42aedULL,0x53380d139d95b3dfULL,
    0x650a73548baf63deULL,0x766a0abb3c77b2a8ULL,0x81c2c92e47edaee6ULL,0x92722c851482353bULL,
    0xa2bfe8a14cf10364ULL,0xa81a664bbc423001ULL,0xc24b8b70d0f89791ULL,0xc76c51a30654be30ULL,
    0xd192e819d6ef5218ULL,0xd69906245565a910ULL,0xf40e35855771202aULL,0x106aa07032bbd1b8ULL,
    0x19a4c116b8d2d0c8ULL,0x1e376c085141ab53ULL,0x2748774cdf8eeb99ULL,0x34b0bcb5e19b48a8ULL,
    0x391c0cb3c5c95a63ULL,0x4ed8aa4ae3418acbULL,0x5b9cca4f7763e373ULL,0x682e6ff3d6b2b8a3ULL,
    0x748f82ee5defb2fcULL,0x78a5636f43172f60ULL,0x84c87814a1f0ab72ULL,0x8cc702081a6439ecULL,
    0x90befffa23631e28ULL,0xa4506cebde82bde9ULL,0xbef9a3f7b2c67915ULL,0xc67178f2e372532bULL,
    0xca273eceea26619cULL,0xd186b8c721c0c207ULL,0xeada7dd6cde0eb1eULL,0xf57d4f7fee6ed178ULL,
    0x06f067aa72176fbaULL,0x0a637dc5a2c898a6ULL,0x113f9804bef90daeULL,0x1b710b35131c471bULL,
    0x28db77f523047d84ULL,0x32caab7b40c72493ULL,0x3c9ebe0a15c9bebcULL,0x431d67c49c100d4cULL,
    0x4cc5d4becb3e42b6ULL,0x597f299cfc657e2aULL,0x5fcb6fab3ad6faecULL,0x6c44198c4a475817ULL
};

static void sha512_init(Sha512Ctx *c, int is_384) {
    c->is_384 = is_384;
    if (is_384) {
        c->h[0]=0xcbbb9d5dc1059ed8ULL; c->h[1]=0x629a292a367cd507ULL;
        c->h[2]=0x9159015a3070dd17ULL; c->h[3]=0x152fecd8f70e5939ULL;
        c->h[4]=0x67332667ffc00b31ULL; c->h[5]=0x8eb44a8768581511ULL;
        c->h[6]=0xdb0c2e0d64f98fa7ULL; c->h[7]=0x47b5481dbefa4fa4ULL;
    } else {
        c->h[0]=0x6a09e667f3bcc908ULL; c->h[1]=0xbb67ae8584caa73bULL;
        c->h[2]=0x3c6ef372fe94f82bULL; c->h[3]=0xa54ff53a5f1d36f1ULL;
        c->h[4]=0x510e527fade682d1ULL; c->h[5]=0x9b05688c2b3e6c1fULL;
        c->h[6]=0x1f83d9abfb41bd6bULL; c->h[7]=0x5be0cd19137e2179ULL;
    }
    c->count_lo = 0; c->count_hi = 0; c->buflen = 0;
}
static void sha512_compress(Sha512Ctx *c, const uint8_t b[128]) {
    uint64_t w[80];
    for (int i = 0; i < 16; i++) w[i] = load_be64(b + i * 8);
    for (int i = 16; i < 80; i++) {
        uint64_t s0 = rotr64(w[i - 15], 1) ^ rotr64(w[i - 15], 8) ^ (w[i - 15] >> 7);
        uint64_t s1 = rotr64(w[i - 2], 19) ^ rotr64(w[i - 2], 61) ^ (w[i - 2] >> 6);
        w[i] = w[i - 16] + s0 + w[i - 7] + s1;
    }
    uint64_t a=c->h[0], bb=c->h[1], cc=c->h[2], d=c->h[3];
    uint64_t e=c->h[4], f=c->h[5], g=c->h[6], hh=c->h[7];
    for (int i = 0; i < 80; i++) {
        uint64_t S1 = rotr64(e, 14) ^ rotr64(e, 18) ^ rotr64(e, 41);
        uint64_t ch = (e & f) ^ ((~e) & g);
        uint64_t t1 = hh + S1 + ch + SHA512_K[i] + w[i];
        uint64_t S0 = rotr64(a, 28) ^ rotr64(a, 34) ^ rotr64(a, 39);
        uint64_t maj = (a & bb) ^ (a & cc) ^ (bb & cc);
        uint64_t t2 = S0 + maj;
        hh = g; g = f; f = e; e = d + t1;
        d = cc; cc = bb; bb = a; a = t1 + t2;
    }
    c->h[0]+=a; c->h[1]+=bb; c->h[2]+=cc; c->h[3]+=d;
    c->h[4]+=e; c->h[5]+=f; c->h[6]+=g; c->h[7]+=hh;
}
static void sha512_update(Sha512Ctx *c, const uint8_t *data, size_t len) {
    uint64_t prev = c->count_lo;
    c->count_lo += (uint64_t)len;
    if (c->count_lo < prev) c->count_hi++;
    while (len > 0) {
        size_t take = 128 - c->buflen;
        if (take > len) take = len;
        memcpy(c->buf + c->buflen, data, take);
        c->buflen += take; data += take; len -= take;
        if (c->buflen == 128) { sha512_compress(c, c->buf); c->buflen = 0; }
    }
}
static void sha512_final(Sha512Ctx c, uint8_t *out) {
    uint64_t hi = (c.count_hi << 3) | (c.count_lo >> 61);
    uint64_t lo = c.count_lo << 3;
    uint8_t pad = 0x80;
    sha512_update(&c, &pad, 1);
    uint8_t zero = 0;
    while (c.buflen != 112) sha512_update(&c, &zero, 1);
    uint8_t lenbuf[16];
    store_be64(lenbuf, hi);
    store_be64(lenbuf + 8, lo);
    sha512_update(&c, lenbuf, 16);
    int words = c.is_384 ? 6 : 8;
    for (int i = 0; i < words; i++) store_be64(out + i * 8, c.h[i]);
}

/* ==================== BLAKE2s / BLAKE2b (RFC 7693) ==================== */
static const uint8_t BLAKE2_SIGMA[12][16] = {
    { 0, 1, 2, 3, 4, 5, 6, 7, 8, 9,10,11,12,13,14,15},
    {14,10, 4, 8, 9,15,13, 6, 1,12, 0, 2,11, 7, 5, 3},
    {11, 8,12, 0, 5, 2,15,13,10,14, 3, 6, 7, 1, 9, 4},
    { 7, 9, 3, 1,13,12,11,14, 2, 6, 5,10, 4, 0,15, 8},
    { 9, 0, 5, 7, 2, 4,10,15,14, 1,11,12, 6, 8, 3,13},
    { 2,12, 6,10, 0,11, 8, 3, 4,13, 7, 5,15,14, 1, 9},
    {12, 5, 1,15,14,13, 4,10, 0, 7, 6, 3, 9, 2, 8,11},
    {13,11, 7,14,12, 1, 3, 9, 5, 0,15, 4, 8, 6, 2,10},
    { 6,15,14, 9,11, 3, 0, 8,12, 2,13, 7, 1, 4,10, 5},
    {10, 2, 8, 4, 7, 6, 1, 5,15,11, 9,14, 3,12,13, 0},
    { 0, 1, 2, 3, 4, 5, 6, 7, 8, 9,10,11,12,13,14,15},
    {14,10, 4, 8, 9,15,13, 6, 1,12, 0, 2,11, 7, 5, 3}
};

static const uint32_t BLAKE2S_IV[8] = {
    0x6a09e667u,0xbb67ae85u,0x3c6ef372u,0xa54ff53au,
    0x510e527fu,0x9b05688cu,0x1f83d9abu,0x5be0cd19u
};
static const uint64_t BLAKE2B_IV[8] = {
    0x6a09e667f3bcc908ULL,0xbb67ae8584caa73bULL,0x3c6ef372fe94f82bULL,0xa54ff53a5f1d36f1ULL,
    0x510e527fade682d1ULL,0x9b05688c2b3e6c1fULL,0x1f83d9abfb41bd6bULL,0x5be0cd19137e2179ULL
};

typedef struct {
    uint32_t h[8];
    uint32_t t[2];
    uint8_t buf[64];
    size_t buflen;
    size_t outlen;
} Blake2sCtx;

static void b2s_compress(Blake2sCtx *c, int last) {
    uint32_t v[16], m[16];
    for (int i = 0; i < 8; i++) { v[i] = c->h[i]; v[i + 8] = BLAKE2S_IV[i]; }
    v[12] ^= c->t[0];
    v[13] ^= c->t[1];
    if (last) v[14] = ~v[14];
    for (int i = 0; i < 16; i++) m[i] = load_le32(c->buf + i * 4);
#define G32(a, b, cc, d, x, y) do { \
    v[a] += v[b] + x; v[d] = rotr32(v[d] ^ v[a], 16); \
    v[cc] += v[d];    v[b] = rotr32(v[b] ^ v[cc], 12); \
    v[a] += v[b] + y; v[d] = rotr32(v[d] ^ v[a], 8); \
    v[cc] += v[d];    v[b] = rotr32(v[b] ^ v[cc], 7); \
} while (0)
    for (int r = 0; r < 10; r++) {
        const uint8_t *s = BLAKE2_SIGMA[r];
        G32(0, 4,  8, 12, m[s[ 0]], m[s[ 1]]);
        G32(1, 5,  9, 13, m[s[ 2]], m[s[ 3]]);
        G32(2, 6, 10, 14, m[s[ 4]], m[s[ 5]]);
        G32(3, 7, 11, 15, m[s[ 6]], m[s[ 7]]);
        G32(0, 5, 10, 15, m[s[ 8]], m[s[ 9]]);
        G32(1, 6, 11, 12, m[s[10]], m[s[11]]);
        G32(2, 7,  8, 13, m[s[12]], m[s[13]]);
        G32(3, 4,  9, 14, m[s[14]], m[s[15]]);
    }
#undef G32
    for (int i = 0; i < 8; i++) c->h[i] ^= v[i] ^ v[i + 8];
}
static void b2s_init(Blake2sCtx *c, size_t outlen, const uint8_t *key, size_t keylen,
                     const uint8_t *salt, size_t saltlen, const uint8_t *person, size_t plen) {
    memset(c, 0, sizeof(*c));
    c->outlen = outlen;
    for (int i = 0; i < 8; i++) c->h[i] = BLAKE2S_IV[i];
    uint8_t p[32];
    memset(p, 0, sizeof(p));
    p[0] = (uint8_t)outlen; p[1] = (uint8_t)keylen; p[2] = 1; p[3] = 1;
    if (salt && saltlen) memcpy(p + 16, salt, saltlen > 8 ? 8 : saltlen);
    if (person && plen) memcpy(p + 24, person, plen > 8 ? 8 : plen);
    for (int i = 0; i < 8; i++) c->h[i] ^= load_le32(p + i * 4);
    if (keylen > 0) {
        uint8_t block[64];
        memset(block, 0, sizeof(block));
        memcpy(block, key, keylen);
        memcpy(c->buf, block, 64);
        c->buflen = 64;
    }
}
static void b2s_update(Blake2sCtx *c, const uint8_t *data, size_t len) {
    while (len > 0) {
        if (c->buflen == 64) {
            c->t[0] += 64;
            if (c->t[0] < 64) c->t[1]++;
            b2s_compress(c, 0);
            c->buflen = 0;
        }
        size_t take = 64 - c->buflen;
        if (take > len) take = len;
        memcpy(c->buf + c->buflen, data, take);
        c->buflen += take; data += take; len -= take;
    }
}
static void b2s_final(Blake2sCtx c, uint8_t *out) {
    c.t[0] += (uint32_t)c.buflen;
    if (c.t[0] < (uint32_t)c.buflen) c.t[1]++;
    while (c.buflen < 64) c.buf[c.buflen++] = 0;
    b2s_compress(&c, 1);
    uint8_t full[32];
    for (int i = 0; i < 8; i++) store_le32(full + i * 4, c.h[i]);
    memcpy(out, full, c.outlen);
}

typedef struct {
    uint64_t h[8];
    uint64_t t[2];
    uint8_t buf[128];
    size_t buflen;
    size_t outlen;
} Blake2bCtx;

static void b2b_compress(Blake2bCtx *c, int last) {
    uint64_t v[16], m[16];
    for (int i = 0; i < 8; i++) { v[i] = c->h[i]; v[i + 8] = BLAKE2B_IV[i]; }
    v[12] ^= c->t[0];
    v[13] ^= c->t[1];
    if (last) v[14] = ~v[14];
    for (int i = 0; i < 16; i++) m[i] = load_le64(c->buf + i * 8);
#define G64(a, b, cc, d, x, y) do { \
    v[a] += v[b] + x; v[d] = rotr64(v[d] ^ v[a], 32); \
    v[cc] += v[d];    v[b] = rotr64(v[b] ^ v[cc], 24); \
    v[a] += v[b] + y; v[d] = rotr64(v[d] ^ v[a], 16); \
    v[cc] += v[d];    v[b] = rotr64(v[b] ^ v[cc], 63); \
} while (0)
    for (int r = 0; r < 12; r++) {
        const uint8_t *s = BLAKE2_SIGMA[r];
        G64(0, 4,  8, 12, m[s[ 0]], m[s[ 1]]);
        G64(1, 5,  9, 13, m[s[ 2]], m[s[ 3]]);
        G64(2, 6, 10, 14, m[s[ 4]], m[s[ 5]]);
        G64(3, 7, 11, 15, m[s[ 6]], m[s[ 7]]);
        G64(0, 5, 10, 15, m[s[ 8]], m[s[ 9]]);
        G64(1, 6, 11, 12, m[s[10]], m[s[11]]);
        G64(2, 7,  8, 13, m[s[12]], m[s[13]]);
        G64(3, 4,  9, 14, m[s[14]], m[s[15]]);
    }
#undef G64
    for (int i = 0; i < 8; i++) c->h[i] ^= v[i] ^ v[i + 8];
}
static void b2b_init(Blake2bCtx *c, size_t outlen, const uint8_t *key, size_t keylen,
                     const uint8_t *salt, size_t saltlen, const uint8_t *person, size_t plen) {
    memset(c, 0, sizeof(*c));
    c->outlen = outlen;
    for (int i = 0; i < 8; i++) c->h[i] = BLAKE2B_IV[i];
    uint8_t p[64];
    memset(p, 0, sizeof(p));
    p[0] = (uint8_t)outlen; p[1] = (uint8_t)keylen; p[2] = 1; p[3] = 1;
    if (salt && saltlen) memcpy(p + 32, salt, saltlen > 16 ? 16 : saltlen);
    if (person && plen) memcpy(p + 48, person, plen > 16 ? 16 : plen);
    for (int i = 0; i < 8; i++) c->h[i] ^= load_le64(p + i * 8);
    if (keylen > 0) {
        uint8_t block[128];
        memset(block, 0, sizeof(block));
        memcpy(block, key, keylen);
        memcpy(c->buf, block, 128);
        c->buflen = 128;
    }
}
static void b2b_update(Blake2bCtx *c, const uint8_t *data, size_t len) {
    while (len > 0) {
        if (c->buflen == 128) {
            c->t[0] += 128;
            if (c->t[0] < 128) c->t[1]++;
            b2b_compress(c, 0);
            c->buflen = 0;
        }
        size_t take = 128 - c->buflen;
        if (take > len) take = len;
        memcpy(c->buf + c->buflen, data, take);
        c->buflen += take; data += take; len -= take;
    }
}
static void b2b_final(Blake2bCtx c, uint8_t *out) {
    c.t[0] += (uint64_t)c.buflen;
    if (c.t[0] < (uint64_t)c.buflen) c.t[1]++;
    while (c.buflen < 128) c.buf[c.buflen++] = 0;
    b2b_compress(&c, 1);
    uint8_t full[64];
    for (int i = 0; i < 8; i++) store_le64(full + i * 8, c.h[i]);
    memcpy(out, full, c.outlen);
}

/* ==================== Unified Hash Handle Table ==================== */
typedef enum {
    ALG_MD5 = 1,
    ALG_SHA1 = 2,
    ALG_SHA224 = 3,
    ALG_SHA256 = 4,
    ALG_SHA384 = 5,
    ALG_SHA512 = 6,
    ALG_BLAKE2B = 7,
    ALG_BLAKE2S = 8
} HashAlg;

typedef struct {
    int in_use;
    HashAlg alg;
    size_t digest_size;
    size_t block_size;
    union {
        Md5Ctx md5;
        Sha1Ctx sha1;
        Sha256Ctx sha256;
        Sha512Ctx sha512;
        Blake2bCtx b2b;
        Blake2sCtx b2s;
    } st;
} HashState;

static HashState *g_hashes = NULL;
static int g_hashes_cap = 0;

static int alloc_hash(void) {
    for (int i = 0; i < g_hashes_cap; i++) {
        if (!g_hashes[i].in_use) {
            memset(&g_hashes[i], 0, sizeof(HashState));
            g_hashes[i].in_use = 1;
            return i + 1;
        }
    }
    int new_cap = g_hashes_cap == 0 ? 32 : g_hashes_cap * 2;
    HashState *grown = (HashState *)realloc(g_hashes, (size_t)new_cap * sizeof(HashState));
    if (!grown) {
        fprintf(stderr, "pyib: out of memory in _hashlib\n");
        exit(1);
    }
    for (int i = g_hashes_cap; i < new_cap; i++) memset(&grown[i], 0, sizeof(HashState));
    g_hashes = grown;
    int idx = g_hashes_cap;
    g_hashes_cap = new_cap;
    g_hashes[idx].in_use = 1;
    return idx + 1;
}

static HashState *get_hash(double handle_f) {
    int id = (int)handle_f;
    if (id < 1 || id > g_hashes_cap) return NULL;
    if (!g_hashes[id - 1].in_use) return NULL;
    return &g_hashes[id - 1];
}

static const char *alg_name(HashAlg alg) {
    switch (alg) {
        case ALG_MD5: return "md5";
        case ALG_SHA1: return "sha1";
        case ALG_SHA224: return "sha224";
        case ALG_SHA256: return "sha256";
        case ALG_SHA384: return "sha384";
        case ALG_SHA512: return "sha512";
        case ALG_BLAKE2B: return "blake2b";
        case ALG_BLAKE2S: return "blake2s";
    }
    return "";
}

static int parse_alg(const char *s, int32_t len, HashAlg *out) {
    char lower[32];
    if (len <= 0 || len >= (int32_t)sizeof(lower)) return 0;
    for (int32_t i = 0; i < len; i++) lower[i] = (char)tolower((unsigned char)s[i]);
    lower[len] = '\0';
    if (strcmp(lower, "md5") == 0) { *out = ALG_MD5; return 1; }
    if (strcmp(lower, "sha1") == 0) { *out = ALG_SHA1; return 1; }
    if (strcmp(lower, "sha224") == 0) { *out = ALG_SHA224; return 1; }
    if (strcmp(lower, "sha256") == 0) { *out = ALG_SHA256; return 1; }
    if (strcmp(lower, "sha384") == 0) { *out = ALG_SHA384; return 1; }
    if (strcmp(lower, "sha512") == 0) { *out = ALG_SHA512; return 1; }
    if (strcmp(lower, "blake2b") == 0) { *out = ALG_BLAKE2B; return 1; }
    if (strcmp(lower, "blake2s") == 0) { *out = ALG_BLAKE2S; return 1; }
    return 0;
}

static void state_init(HashState *hs, HashAlg alg, size_t digest_size,
                       const uint8_t *key, size_t keylen,
                       const uint8_t *salt, size_t saltlen,
                       const uint8_t *person, size_t plen) {
    hs->alg = alg;
    switch (alg) {
        case ALG_MD5:     hs->digest_size = 16; hs->block_size = 64; md5_init(&hs->st.md5); break;
        case ALG_SHA1:    hs->digest_size = 20; hs->block_size = 64; sha1_init(&hs->st.sha1); break;
        case ALG_SHA224:  hs->digest_size = 28; hs->block_size = 64; sha256_init(&hs->st.sha256, 1); break;
        case ALG_SHA256:  hs->digest_size = 32; hs->block_size = 64; sha256_init(&hs->st.sha256, 0); break;
        case ALG_SHA384:  hs->digest_size = 48; hs->block_size = 128; sha512_init(&hs->st.sha512, 1); break;
        case ALG_SHA512:  hs->digest_size = 64; hs->block_size = 128; sha512_init(&hs->st.sha512, 0); break;
        case ALG_BLAKE2B: hs->digest_size = digest_size; hs->block_size = 128;
                          b2b_init(&hs->st.b2b, digest_size, key, keylen, salt, saltlen, person, plen); break;
        case ALG_BLAKE2S: hs->digest_size = digest_size; hs->block_size = 64;
                          b2s_init(&hs->st.b2s, digest_size, key, keylen, salt, saltlen, person, plen); break;
    }
}

static void state_update(HashState *hs, const uint8_t *data, size_t len) {
    switch (hs->alg) {
        case ALG_MD5:     md5_update(&hs->st.md5, data, len); break;
        case ALG_SHA1:    sha1_update(&hs->st.sha1, data, len); break;
        case ALG_SHA224:
        case ALG_SHA256:  sha256_update(&hs->st.sha256, data, len); break;
        case ALG_SHA384:
        case ALG_SHA512:  sha512_update(&hs->st.sha512, data, len); break;
        case ALG_BLAKE2B: b2b_update(&hs->st.b2b, data, len); break;
        case ALG_BLAKE2S: b2s_update(&hs->st.b2s, data, len); break;
    }
}

static void state_final(const HashState *hs, uint8_t *out) {
    switch (hs->alg) {
        case ALG_MD5:     md5_final(hs->st.md5, out); break;
        case ALG_SHA1:    sha1_final(hs->st.sha1, out); break;
        case ALG_SHA224:
        case ALG_SHA256:  sha256_final(hs->st.sha256, out); break;
        case ALG_SHA384:
        case ALG_SHA512:  sha512_final(hs->st.sha512, out); break;
        case ALG_BLAKE2B: b2b_final(hs->st.b2b, out); break;
        case ALG_BLAKE2S: b2s_final(hs->st.b2s, out); break;
    }
}

static double make_ok(double val, int32_t tag) {
    double tup = pyib_list_new_reserved(2);
    pyib_list_append(tup, val, tag);
    pyib_list_append(tup, 0.0, PYIB_TAG_NONE);
    return tup;
}

static double make_err(const char *msg) {
    double tup = pyib_list_new_reserved(2);
    pyib_list_append(tup, 0.0, PYIB_TAG_NONE);
    pyib_list_append(tup, pyib_str_new(msg, (int32_t)strlen(msg)), PYIB_TAG_STRING);
    return tup;
}

static double bytes_from_raw(const uint8_t *buf, size_t n) {
    double out = pyib_list_new_reserved((int32_t)n);
    for (size_t i = 0; i < n; i++) pyib_list_append(out, (double)buf[i], PYIB_TAG_INT);
    return out;
}

static int extract_opt_bytes(double val, int32_t tag, uint8_t **out_buf, size_t *out_len,
                             const char **err_msg) {
    if (tag == PYIB_TAG_NONE) {
        *out_buf = NULL; *out_len = 0; return 1;
    }
    if (tag != PYIB_TAG_BYTES && tag != PYIB_TAG_BYTEARRAY) {
        *err_msg = "bytes-like object required";
        return 0;
    }
    int32_t idx = pyib_list_index(val);
    int32_t len = pyib_list_lengths[idx];
    uint8_t *buf = (uint8_t *)malloc(len > 0 ? (size_t)len : 1);
    if (!buf) {
        fprintf(stderr, "pyib: out of memory in _hashlib\n");
        exit(1);
    }
    for (int32_t i = 0; i < len; i++) buf[i] = (uint8_t)((int64_t)pyib_list_value_ptrs[idx][i] & 0xff);
    *out_buf = buf; *out_len = (size_t)len;
    return 1;
}

double pyib_hash_new(double name_id, double data, int32_t data_tag,
                     double digest_size_f, double key, int32_t key_tag,
                     double salt, int32_t salt_tag,
                     double person, int32_t person_tag) {
    HashAlg alg;
    if (!parse_alg(pyib_str_buffer(name_id), pyib_str_length(name_id), &alg)) {
        return make_err("unsupported hash type");
    }
    size_t dsize = (size_t)(int64_t)digest_size_f;
    if (alg == ALG_BLAKE2B) {
        if (dsize == 0) dsize = 64;
        if (dsize < 1 || dsize > 64) return make_err("digest_size must be between 1 and 64 bytes");
    } else if (alg == ALG_BLAKE2S) {
        if (dsize == 0) dsize = 32;
        if (dsize < 1 || dsize > 32) return make_err("digest_size must be between 1 and 32 bytes");
    }
    uint8_t *db = NULL, *kb = NULL, *sb = NULL, *pb = NULL;
    size_t dl = 0, kl = 0, sl = 0, pl = 0;
    const char *err = NULL;
    if (!extract_opt_bytes(data, data_tag, &db, &dl, &err) ||
        !extract_opt_bytes(key, key_tag, &kb, &kl, &err) ||
        !extract_opt_bytes(salt, salt_tag, &sb, &sl, &err) ||
        !extract_opt_bytes(person, person_tag, &pb, &pl, &err)) {
        free(db); free(kb); free(sb); free(pb);
        return make_err(err);
    }
    if (alg == ALG_BLAKE2B && (kl > 64 || sl > 16 || pl > 16)) {
        free(db); free(kb); free(sb); free(pb);
        return make_err("blake2b parameter length out of range");
    }
    if (alg == ALG_BLAKE2S && (kl > 32 || sl > 8 || pl > 8)) {
        free(db); free(kb); free(sb); free(pb);
        return make_err("blake2s parameter length out of range");
    }
    int id = alloc_hash();
    HashState *hs = &g_hashes[id - 1];
    state_init(hs, alg, dsize, kb, kl, sb, sl, pb, pl);
    if (db && dl > 0) state_update(hs, db, dl);
    free(db); free(kb); free(sb); free(pb);
    return make_ok((double)id, PYIB_TAG_INT);
}

double pyib_hash_update(double handle_f, double data, int32_t data_tag) {
    HashState *hs = get_hash(handle_f);
    if (!hs) return make_err("invalid hash handle");
    uint8_t *db = NULL;
    size_t dl = 0;
    const char *err = NULL;
    if (!extract_opt_bytes(data, data_tag, &db, &dl, &err)) return make_err(err);
    if (data_tag == PYIB_TAG_NONE) { free(db); return make_err("bytes-like object required"); }
    if (db && dl > 0) state_update(hs, db, dl);
    free(db);
    return make_ok(0.0, PYIB_TAG_NONE);
}

double pyib_hash_digest(double handle_f) {
    HashState *hs = get_hash(handle_f);
    if (!hs) return make_err("invalid hash handle");
    uint8_t out[64];
    state_final(hs, out);
    return make_ok(bytes_from_raw(out, hs->digest_size), PYIB_TAG_BYTES);
}

double pyib_hash_copy(double handle_f) {
    HashState *src = get_hash(handle_f);
    if (!src) return make_err("invalid hash handle");
    int id = alloc_hash();
    HashState copy = *src;
    copy.in_use = 1;
    g_hashes[id - 1] = copy;
    return make_ok((double)id, PYIB_TAG_INT);
}

double pyib_hash_info(double handle_f) {
    HashState *hs = get_hash(handle_f);
    if (!hs) return make_err("invalid hash handle");
    const char *nm = alg_name(hs->alg);
    double info = pyib_list_new_reserved(3);
    pyib_list_append(info, pyib_str_new(nm, (int32_t)strlen(nm)), PYIB_TAG_STRING);
    pyib_list_append(info, (double)hs->digest_size, PYIB_TAG_INT);
    pyib_list_append(info, (double)hs->block_size, PYIB_TAG_INT);
    return make_ok(info, PYIB_TAG_LIST);
}

static void hmac_raw(HashAlg alg, const uint8_t *key, size_t keylen,
                     const uint8_t *msg, size_t msglen, uint8_t *out, size_t *outlen) {
    HashState hs;
    size_t dsz = (alg == ALG_BLAKE2B) ? 64 : (alg == ALG_BLAKE2S ? 32 : 0);
    state_init(&hs, alg, dsz, NULL, 0, NULL, 0, NULL, 0);
    size_t bsz = hs.block_size;
    size_t hsz = hs.digest_size;
    uint8_t kpad[128];
    memset(kpad, 0, bsz);
    if (keylen > bsz) {
        state_update(&hs, key, keylen);
        state_final(&hs, kpad);
    } else if (keylen > 0) {
        memcpy(kpad, key, keylen);
    }
    uint8_t ipad[128], opad[128];
    for (size_t i = 0; i < bsz; i++) {
        ipad[i] = kpad[i] ^ 0x36u;
        opad[i] = kpad[i] ^ 0x5cu;
    }
    uint8_t inner[64];
    state_init(&hs, alg, dsz, NULL, 0, NULL, 0, NULL, 0);
    state_update(&hs, ipad, bsz);
    state_update(&hs, msg, msglen);
    state_final(&hs, inner);

    state_init(&hs, alg, dsz, NULL, 0, NULL, 0, NULL, 0);
    state_update(&hs, opad, bsz);
    state_update(&hs, inner, hsz);
    state_final(&hs, out);
    *outlen = hsz;
}

double pyib_hash_pbkdf2_hmac(double name_id, double password, int32_t pw_tag,
                             double salt, int32_t salt_tag,
                             double iterations_f, double dklen_f) {
    HashAlg alg;
    if (!parse_alg(pyib_str_buffer(name_id), pyib_str_length(name_id), &alg)) {
        return make_err("unsupported hash type");
    }
    int64_t iters = (int64_t)iterations_f;
    if (iters < 1) return make_err("iteration value must be greater than 0");
    uint8_t *pw = NULL, *sb = NULL;
    size_t pwl = 0, sl = 0;
    const char *err = NULL;
    if (!extract_opt_bytes(password, pw_tag, &pw, &pwl, &err) ||
        !extract_opt_bytes(salt, salt_tag, &sb, &sl, &err)) {
        free(pw); free(sb); return make_err(err);
    }
    if (pw_tag == PYIB_TAG_NONE || salt_tag == PYIB_TAG_NONE) {
        free(pw); free(sb); return make_err("bytes-like object required");
    }
    HashState tmp;
    state_init(&tmp, alg, alg == ALG_BLAKE2B ? 64 : (alg == ALG_BLAKE2S ? 32 : 0),
               NULL, 0, NULL, 0, NULL, 0);
    size_t hlen = tmp.digest_size;
    size_t dklen = (dklen_f <= 0.0) ? hlen : (size_t)(int64_t)dklen_f;
    uint8_t *dk = (uint8_t *)malloc(dklen > 0 ? dklen : 1);
    uint8_t *salt_blk = (uint8_t *)malloc(sl + 4);
    if (!dk || !salt_blk) {
        free(pw); free(sb); free(dk); free(salt_blk);
        return make_err("Out of memory");
    }
    if (sl > 0) memcpy(salt_blk, sb, sl);
    size_t blocks = (dklen + hlen - 1) / hlen;
    for (size_t b = 1; b <= blocks; b++) {
        store_be32(salt_blk + sl, (uint32_t)b);
        uint8_t u[64], t[64];
        size_t outl = 0;
        hmac_raw(alg, pw, pwl, salt_blk, sl + 4, u, &outl);
        memcpy(t, u, outl);
        for (int64_t i = 1; i < iters; i++) {
            uint8_t next[64];
            hmac_raw(alg, pw, pwl, u, outl, next, &outl);
            memcpy(u, next, outl);
            for (size_t j = 0; j < outl; j++) t[j] ^= u[j];
        }
        size_t off = (b - 1) * hlen;
        size_t copy = dklen - off;
        if (copy > hlen) copy = hlen;
        memcpy(dk + off, t, copy);
    }
    free(pw); free(sb); free(salt_blk);
    double res = bytes_from_raw(dk, dklen);
    free(dk);
    return make_ok(res, PYIB_TAG_BYTES);
}
