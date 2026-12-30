# Complete arbitrary-precision BigInt operations

a = 1 << 100
b = a + 1
c = -a

# Ordering, NaN, sorting, min/max
print("ord:", a < b, a <= b, b > a, a >= a, c < 0, c < a, a > 1e20, a < 1e40)
nan = float("nan")
print("nan:", a < nan, a <= nan, a > nan, a >= nan, nan < a, nan > a)
print("sort:", sorted([b, 0, c, a, -1, 1]))
print("minmax:", min(b, c, a), max(b, c, a))

# Bitwise, shifts, and unary invert
print("lshift:", 1 << 100, (-1) << 80)
print("rshift:", a >> 50, (-a) >> 50, (-a - 1) >> 50, (-a) >> 200, a >> 200)
print("bit_pos:", (a | 7), (a | 7) & 5, (a | 7) ^ 3)
print("bit_neg:", (-a) & (-b), (-a) | 3, (-a) ^ (-b), (-a) & 7)
print("invert:", ~a, ~(-a), ~(9007199254740991), ~(-1))

# Power and 3-arg modular exponentiation
print("pow2:", 2 ** 100, (-3) ** 41, pow(10, 30), pow(2, -2))
print("pow3:", pow(2, 100, 1000000007), pow(3, -1, 11), pow(7, 50, -13))

# True division and mixed BigInt/float arithmetic
print("truediv:", (10 ** 400) / (10 ** 399), (1 << 100) / (1 << 99), (-a) / a)
print("mixed:", (10 ** 20) + 1.5, (10 ** 20) - 0.5, (10 ** 20) * 2.0, (10 ** 20) // 3.0, (10 ** 20) % 3.0)

# abs, hex, int(str, base), float(bigint), int(float), dict & set keys
print("abs:", abs(-a), abs(a), abs(-42), abs(-3.5))
print("hex:", hex(a), hex(-a), hex(255), hex(-42))
print("parse:", int("123456789012345678901234567890"), int("-0xdead_beef_cafe_babe_1234", 0), int("ff", 16))
print("conv:", float(10 ** 20), int(1e25))
d = {a: "big_a", b: "big_b"}
d[c] = "big_c"
print("dict:", d[a], d[c], b in d, (a + 2) in d)
bigs = {a, b, a}
print("set:", len(bigs), a in bigs, c in bigs)
