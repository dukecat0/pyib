def main():
    raw = b"abcdef"
    mv = memoryview(raw)
    print(len(mv), bool(mv), mv.readonly, mv.nbytes, mv.itemsize, mv.ndim, mv.format)
    print(mv.shape, mv.strides)
    print(mv[0], mv[-1], mv.tobytes(), mv.tolist())
    print(str(mv).startswith("<memory at 0x"), isinstance(mv, memoryview), type(mv).__name__)
    print(mv == b"abcdef", mv == bytearray(b"abcdef"), mv == b"abc")
    print(97 in mv, 122 in mv)

    sub = mv[1:4]
    print(len(sub), sub.tobytes(), sub == b"bcd", sub.readonly)

    ba = bytearray(b"hello")
    w = memoryview(ba)
    print(w.readonly, w[0], w.obj == ba)
    w[0] = 72
    ws = w[1:4]
    ws[0] = 69
    print(ba, w.tobytes(), ws.tobytes())

    total = 0
    for x in w:
        total += x
    print(total)

    try:
        mv[0] = 88
        print("FAIL readonly")
    except TypeError:
        print("readonly rejected")

    try:
        memoryview("nope")
        print("FAIL bad type")
    except TypeError:
        print("bad type rejected")

    w.release()
    try:
        _ = len(w)
        print("FAIL released")
    except ValueError:
        print("released rejected")

    ctor = memoryview
    print(ctor(b"xy").tobytes())


main()
