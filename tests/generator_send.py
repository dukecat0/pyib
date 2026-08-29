# `send()`, `close()` and `throw()` on a generator.
#
# A `yield` is an expression, and what it evaluates to is whatever the step that
# resumed the generator delivered. Every other value the resume half reads is
# spilled to the frame before the suspension and loaded back after, because the
# call that computed it has long since returned — this one cannot be, since it
# is written by a call that has not happened yet. So it is re-materialised at
# the top of the resume block instead, reading the pair the step wrote.
#
# `next(g)` and `for x in g` deliver `None` there, which is what CPython sends.
# `yield from` delivers what it was handed, which is what makes the forwarding
# below work: `o.send(3)` reaches the generator that is actually suspended,
# however many delegations deep it is.
#
# `close()` and `throw()` end the generator rather than resuming it with an
# exception in flight, which is exactly CPython's behaviour for a body with no
# handler around its `yield`. A body that *has* one is refused, loudly.


def accumulate():
    total = 0
    while True:
        received = yield total
        if received is None:
            received = 1
        total += received


a = accumulate()
print(a.send(None))
print(a.send(5))
print(a.send(3))
# `next()` on the same generator sends `None`, which this one reads as 1.
print(next(a))
a.close()
# Closing twice, and stepping a closed generator, are both no-ops.
a.close()


def echo(label):
    while True:
        value = yield
        print(label, value)


e = echo("got")
next(e)
e.send(1)
e.send("two")
e.send([3, 4])
e.close()


# Delegation: the value has to reach the generator that is suspended, not the
# one that was asked.
def inner():
    total = 0
    while True:
        total += yield total


def outer():
    yield from inner()


def outermost():
    yield from outer()


o = outermost()
print(o.send(None), o.send(3), o.send(4), o.send(10))
o.close()


# A plain `for` over a generator sends `None` at every step, and that has to
# survive a `send()` to some *other* generator in between.
def counted(n):
    for i in range(n):
        received = yield i
        if received is not None:
            print("unexpected", received)


side = accumulate()
print(side.send(None))
for item in counted(3):
    print("item", item, side.send(2))
print(side.send(0))
side.close()


# `throw()` on a body with no handler: the exception leaves through the caller
# and the generator is finished.
def plain():
    yield 1
    yield 2
    yield 3


p = plain()
print(next(p))
try:
    p.throw(ValueError("boom"))
except ValueError as exc:
    print("caught", exc)
print(list(plain()))

# A generator that finishes on its own, then is closed.
q = plain()
for value in q:
    pass
q.close()
print("done")
