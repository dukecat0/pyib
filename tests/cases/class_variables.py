class C:
    RED = 1
    NAME = "hi"
    FLAG = True
    NONE_VAL = None
    VAL = 3.14

class D(C):
    pass

print(C.RED)
print(C.NAME)
print(C.FLAG)
print(C.NONE_VAL)
print(C.VAL)
print(C().RED)
print(C().NAME)

c = C()
c.RED = 9
print(c.RED)
print(C.RED)
print(D.RED)
print(D().RED)
print(D().NAME)
# shadowing check
print(c.NAME)
c.NAME = "bye"
print(c.NAME)
print(C.NAME)
# isinstance checks
print(C.RED == 1)
print(C.FLAG is True)
print(C.NONE_VAL is None)
# inheritance shadowing: D redefines
class E(C):
    RED = 2

print(E.RED)
print(E().RED)
print(C.RED)
# E inherits NAME from C
print(E.NAME)
print(E().NAME)
