import mmap
import os
import sys


def main():
    print("consts:", mmap.PAGESIZE > 0, mmap.ALLOCATIONGRANULARITY > 0, mmap.ACCESS_READ == 1, mmap.ACCESS_WRITE == 2, mmap.ACCESS_COPY == 3)
    print("error_is_oserror:", mmap.error is OSError)

    # Anonymous mmap
    with mmap.mmap(-1, 32) as m:
        print("anon_len:", len(m), m.tell(), m.closed)
        w = m.write(b"hello world\nsecond line!")
        print("wrote:", w, m.tell())
        m.seek(0)
        print("read5:", m.read(5))
        print("read_byte:", m.read_byte(), m.tell())
        m.seek(0)
        print("rl1:", m.readline())
        print("rl2:", m.readline())
        print("find_eof:", m.find(b"world"), m.find(b"xyz"), m.rfind(b"o"))
        print("find:", m.find(b"world", 0), m.find(b"xyz", 0), m.rfind(b"o", 0))
        print("idx:", m[0], m[-1])
        print("slice:", m[0:5], m[0:10:2])
        m[0] = 72
        m[6:11] = b"WORLD"
        print("mut:", m[0:11])
        m.move(16, 0, 5)
        print("move:", m[16:21])
        m.seek(0)
        m.write_byte(33)
        m.seek(0)
        print("after_wb:", m.read(11))
    print("after_ctx_closed:", m.closed)

    try:
        m.read(1)
    except ValueError:
        print("closed_err: ValueError")

    # File-backed mmap (shared + copy-on-write)
    td = "/tmp/pyib_wave2_mmap_" + str(os.getpid())
    os.mkdir(td)
    fpath = os.path.join(td, "data.bin")
    fd = os.open(fpath, os.O_RDWR | os.O_CREAT | os.O_TRUNC, 0o600)
    os.write(fd, b"abcdef0123456789")
    with mmap.mmap(fd, 0) as fm:
        print("file_size:", len(fm), fm.size())
        fm[0:6] = b"ABCDEF"
        fm.flush()
    os.lseek(fd, 0, os.SEEK_SET)
    print("file_after:", os.read(fd, 32))

    # ACCESS_COPY does not modify the file
    with mmap.mmap(fd, 0, access=mmap.ACCESS_COPY) as cm:
        cm[0:6] = b"zzzzzz"
        print("copy_view:", cm[0:6])
    os.lseek(fd, 0, os.SEEK_SET)
    print("file_unchanged:", os.read(fd, 32))

    # Resize on Linux
    if sys.platform == "linux":
        with mmap.mmap(fd, 0) as rm:
            rm.resize(24)
            rm[16:24] = b"END_DATA"
            rm.flush()
            print("resized:", len(rm), rm.size(), rm[16:24])
    os.close(fd)

    # Cleanup
    os.unlink(fpath)
    os.rmdir(td)


main()
