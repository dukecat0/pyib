# Bytes literals are bytes, not str, in both frontends.
import os
b = b"ab\xff\x00"
print(b, len(b), b[0], b[2], b[1:3], b + b"!", b * 2, 0 in b)
print(b"" == b"", b"a" == "a", b"\n")
def tail():
    return b"done"
print(tail(), tail().decode())
print(os.getenvb(b"HOME") is not None, os.getenvb(b"PYIB_SURELY_UNSET_X"))
print(b"hi".decode() + "!", list(b"AB"), bytes([65, 66]) == b"AB")
