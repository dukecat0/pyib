# A generator expression.
#
# CPython compiles one as a nested unit that `RETURN_GENERATOR`s and takes its
# outermost iterable as the `.0` parameter, then calls it immediately --
# `MAKE_FUNCTION`, the iterable, `GET_ITER`, `CALL 0`. That call belongs to the
# genexp, but nothing marks it as such: no NULL is pushed for it (inside a
# function), so the callee still pending belongs to the *enclosing* consumer --
# which is why this used to refuse with "`sum` takes one argument, got 0". The
# construction is recognised at its `MAKE_FUNCTION` instead, and the call builds
# the generator with the iterator as `.0`.
#
# The body's own loop drives `.0` directly -- there is no `GET_ITER` in it,
# because the caller iterated already. One is synthesized in the block before
# the loop header, because a generator's header re-runs across every suspension
# and setup among it would restart the position at zero forever: the generator
# yielded its first element for as long as anything kept stepping it.
#
# `sum(...)`, `list(...)` and their peers read list tables directly, so a
# generator argument is drained into a fresh list first. That was reachable
# before any of this existed -- `list(g())` on a plain generator function
# compiled to exactly that crash -- and the drain closes both.


# Consumed by a builtin, inside a function: the pending callee of the enclosing
# call has to survive the genexp's own call untouched.
def total():
    return sum(x * x for x in range(5))


print(total())


# Bound to a name and iterated: the same construction, consumer written out.
g = (y * y for y in range(4))
for v in g:
    print(v)


# With a condition, which is an ordinary branch inside the body.
evens = sum(x for x in range(10) if x % 2 == 0)
print(evens)


# Over a list rather than a range: `.0` is whatever iterable the caller had.
words = ["a", "bb", "ccc"]
print(max(len(w) for w in words))
print(list(len(w) for w in words))


# Any / all / sorted / min through the same drain.
print(any(x > 3 for x in range(5)), all(x < 3 for x in range(5)))
print(sorted(x for x in [3, 1, 2]))
print(min(x * 2 for x in [4, 2, 8]))


# A genexp over another genexp: two constructions nested, each closed by its
# own call.
rows = [[1, 2], [3, 4]]
print(sum(sum(b * b for b in cols) for cols in rows))


# Inside a function, driven by a loop rather than a builtin.
def collected():
    made = []
    for v in (n * n for n in range(4)):
        made.append(v)
    return made


print(collected())


# A genexp whose body spans a suspension -- the loop state has to survive the
# step, which is what the pre-header placement is for.
def across_steps():
    g = (x * 10 for x in range(3))
    out = []
    for v in g:
        out.append(v)
    return out


print(across_steps())
