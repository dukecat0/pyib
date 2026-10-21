# **kwargs on a user def -- the tkinter blocker
def f(a, **kw):
    print(a)
    print(kw)

f(1, b=2, c=3)
f(1)

class C:
    def __init__(self, x, **kw):
        print(x)
        print(kw)

C(1, y=2)
print(f(a=1, b=2))
