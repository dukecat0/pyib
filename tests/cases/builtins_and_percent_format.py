import builtins
from _thread import get_ident

print(builtins.repr(42))
print(builtins.repr("hello"))
print(builtins.repr([1, 2, 3]))
print(builtins.repr(None))
print(type(get_ident()).__name__ if False else get_ident() > 0)

print("%x %X %#x %#X %o %#o" % (255, 255, 255, 255, 64, 64))
print("%x %#x %#o" % (-42, -42, -8))
print("%#x %#o" % (0, 0))
print("val=%#x" % 4096)
print("big=%#x" % (10 ** 30))
print("bigX=%X" % (10 ** 30))
print("raw=%x" % (10 ** 30))
