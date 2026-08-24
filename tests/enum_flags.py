from enum import Flag, IntFlag, auto

class P(Flag):
    R = auto()
    W = auto()
    X = auto()

rw = P.R | P.W
print(repr(rw))
print(str(rw))
print(repr(P.R & P.W))
print(str(P.R & P.W))
print(repr(~P.R))
print(str(~P.R))
print(P.R in rw, P.X in rw)
print(rw == 3, P.R == 1)
for f in rw:
    print(f)
print(list(rw))
print(len(rw))

class Q(IntFlag):
    A = auto()
    B = auto()

qab = Q.A | Q.B
print(repr(qab))
print(str(qab))
print(qab == 3)
