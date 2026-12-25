import _io
import io
import os
import time


def main():
    # BytesIO
    bio = io.BytesIO(b"ab")
    print(isinstance(bio, io.BufferedIOBase), isinstance(bio, io.IOBase), bio.readable(), bio.writable(), bio.seekable())
    print(bio.seek(0, io.SEEK_END))
    print(bio.write(b"cd\n"), bio.write(bytearray(b"ef")))
    print(bio.write(memoryview(b"gh")))
    print(bio.getvalue())
    print(bio.seek(0))
    print(bio.readline())
    print(bio.read(2))
    out = bytearray(2)
    print(bio.readinto(out), bytes(out))
    bio.truncate(4)
    print(bio.getvalue(), bio.tell())
    bio.close()
    closed_ok = False
    try:
        bio.getvalue()
    except ValueError:
        closed_ok = True
    print(bio.closed, closed_ok)

    # StringIO
    sio = io.StringIO("line1\nline2\n")
    print(isinstance(sio, io.TextIOBase), sio.readable(), sio.writable(), sio.seekable())
    print(sio.readline())
    lines = []
    for line in sio:
        lines.append(line)
    print(lines)
    print(sio.seek(0))
    print(sio.write("LINE"))
    print(sio.getvalue())
    sio.truncate(5)
    print(sio.getvalue(), sio.tell())
    sio.close()
    print(sio.closed)

    # FileIO + Buffered + TextIOWrapper + io.open
    d = f"/tmp/pyib_w2_io_{os.getpid()}_{int(time.time() * 1000)}"
    os.mkdir(d)
    bpath = d + "/bin.dat"
    tpath = d + "/txt.dat"

    with io.open(bpath, "wb", buffering=0) as f:
        print(isinstance(f, io.FileIO), isinstance(f, io.RawIOBase), f.writable(), f.readable())
        print(f.write(b"0123456789"))
        print(f.tell(), f.isatty())
        f.truncate(8)
        print(f.seek(0, io.SEEK_END))

    with io.open(bpath, "rb") as rf:
        print(isinstance(rf, io.BufferedReader), rf.readable(), rf.writable())
        print(rf.peek(3)[:3])
        print(rf.read(3))
        print(rf.read1(2))
        print(rf.read())

    with io.open(bpath, "r+b") as rnd:
        print(isinstance(rnd, io.BufferedRandom))
        rnd.seek(2)
        rnd.write(b"XY")
        rnd.flush()
        rnd.seek(0)
        print(rnd.read())

    with io.open(tpath, "w", encoding="utf-8") as wf:
        print(isinstance(wf, io.TextIOWrapper), wf.encoding)
        wf.write("hello\r\nworld\r!")

    with io.open(tpath, "r", encoding="utf-8") as tr:
        print(tr.readline())
        print(tr.read())

    with _io.open(tpath, "r", encoding="utf-8") as tr2:
        print(tr2.read())

    os.unlink(bpath)
    os.unlink(tpath)
    os.rmdir(d)


main()
