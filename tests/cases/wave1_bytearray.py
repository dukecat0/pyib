def main():
    a = bytearray()
    print(len(a), bool(a), a)

    b = bytearray(3)
    print(len(b), bool(b), b)
    b[0] = 65
    b[1] = 66
    b[2] = 67
    print(b, b[1], b == b"ABC", b.decode("utf-8"))

    b.append(68)
    print(b, len(b))
    b.extend(b"EF")
    print(b)
    p = b.pop()
    print(p, b)

    c = b.copy()
    c[0] = 90
    print(b, c)
    print(b < c, b != c)

    c.reverse()
    print(c)
    c.clear()
    print(len(c), c)

    print(isinstance(b, bytearray), isinstance(b, bytes), type(b).__name__)
    print(b"ab" + bytearray(b"cd"), bytearray(b"xy") * 2)

    s = 0
    for x in bytearray([1, 2, 3]):
        s += x
    print(s, 65 in b, 99 in b)

    try:
        b[0] = 300
        print("FAIL range")
    except ValueError:
        print("range rejected")

    sl = b[1:4]
    print(sl, type(sl).__name__)
    del b[0]
    print(b)
    ctor = bytearray
    print(ctor(b"hi"), ctor())


main()
