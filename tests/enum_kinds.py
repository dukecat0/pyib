from enum import Enum, IntEnum, StrEnum, auto

class C(Enum):
    RED = 1

class P(IntEnum):
    LOW = 1
    HIGH = 10

class S(StrEnum):
    A = auto()
    B = "bee"

print(str(C.RED), repr(C.RED))
print(str(P.LOW), repr(P.LOW))
print(str(S.A), repr(S.B))
print(P.LOW == 1, C.RED == 1)
print(P.LOW + 1, P.HIGH - P.LOW)
print(S.A == "a", S.B + "!")
print(P.HIGH > P.LOW, P.LOW < 5)
for p in P:
    print(p, p.value)
