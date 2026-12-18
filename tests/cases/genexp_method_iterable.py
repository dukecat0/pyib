# A generator expression whose iterable is a zero-argument method call.
#
# CPython 3.12 builds the genexp's function, then evaluates the iterable, then
# calls the function with it. For `c for c in "a b".split()` the stack before
# the method's own `CALL 0` is the function and then the receiver -- the shape
# the bytecode lowerer read as the genexp's call, so it bound the *generator*
# as `split`'s receiver ("'split' is not a method of any class here").

print("".join(c for c in "abc".upper()))
print(list(c for c in "a b".split()))
print(sum(len(w) for w in "aa bbb".split()))
print("".join(chr(b) for b in "abc".encode()))
words = ["x", "yy"]
print(list(w for w in " q  r ".strip().split()))
