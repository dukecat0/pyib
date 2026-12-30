import binascii
from binascii import Error as BinasciiError
import codecs
import struct
from struct import error as StructError


def main():
    # --- struct ---
    print("calcsize:", struct.calcsize("<BHi"), struct.calcsize(">I"), struct.calcsize("!HH"))
    raw = struct.pack("<Bhi4s?", 7, -300, 100000, b"ab", True)
    print("pack:", raw, len(raw))
    print("unpack:", struct.unpack("<Bhi4s?", raw))

    fraw = struct.pack("<efd", 1.5, 2.25, 3.5)
    print("floats:", struct.unpack("<efd", fraw))

    praw = struct.pack("6p", b"hi")
    print("pascal:", struct.unpack("6p", praw))

    buf = bytearray(12)
    struct.pack_into(">II", buf, 2, 0x12345678, 0x9ABCDEF0)
    print("pack_into:", buf)
    print("unpack_from:", struct.unpack_from(">II", buf, 2))

    s = struct.Struct("!Hb")
    print("Struct:", s.size, s.pack(513, -5), s.unpack(s.pack(513, -5)))
    print("iter_unpack:", list(struct.iter_unpack("<H", b"\x01\x00\x02\x00\x03\x00")))

    try:
        struct.calcsize("<Z")
    except StructError:
        print("struct_err: ok")

    # --- binascii ---
    print("hex:", binascii.hexlify(b"\xde\xad\xbe\xef"))
    print("hex_sep:", binascii.hexlify(b"\xde\xad\xbe\xef", ":", 2))
    print("unhex:", binascii.unhexlify(b"deadbeef"), binascii.unhexlify("0102ff"))
    b64 = binascii.b2a_base64(b"hello world!")
    print("b64:", b64, binascii.b2a_base64(b"hi", newline=False))
    print("a2b_b64:", binascii.a2b_base64(b64), binascii.a2b_base64("aGk="))
    print("crc32:", binascii.crc32(b"123456789"), binascii.crc32(b"world", binascii.crc32(b"hello ")))
    uu = binascii.b2a_uu(b"Cat")
    print("uu:", uu, binascii.a2b_uu(uu))

    try:
        binascii.unhexlify(b"abc")
    except BinasciiError:
        print("binascii_err: ok")

    # --- codecs ---
    print("bom:", codecs.BOM_UTF8, len(codecs.BOM_UTF16_LE))
    enc = codecs.encode("hello", "utf-8")
    print("codecs_utf8:", enc, codecs.decode(enc, "utf-8"))
    print("codecs_ascii:", codecs.encode("abc", "ascii"), codecs.decode(b"abc", "ascii"))
    lat = codecs.encode("A\xe9", "latin-1")
    print("codecs_latin1:", lat, codecs.decode(lat, "latin-1"))
    info = codecs.lookup("UTF-8")
    enc_fn = info.encode
    dec_fn = info.decode
    print("lookup:", info.name, enc_fn("hi"), dec_fn(b"hi"))
    print("getencdec:", codecs.getencoder("latin-1")("ok"), codecs.getdecoder("ascii")(b"ok"))


main()
