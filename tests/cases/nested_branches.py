# Control flow nested every way the two frontends disagree about.
#
# Written for the source frontend, where each of these is a distinct rule:
# a short-circuit opens blocks, so an operand computed beside one has to be
# spilled to a slot; a `for` threads its iterator through block parameters, so
# a nested `for` carries two and a `break` out of the inner one carries fewer
# than its `continue` does. Each shape below is a case where getting the
# arity wrong produces IR that verifies and then reads the wrong value.
#
# It runs on the bytecode path too, which is the point: the answer must not
# depend on which frontend compiled it.


def classify(a, b, c, d):
    # Two short-circuits as siblings: the first result has to survive the
    # second one's blocks.
    return (a or b) + (c or d)


def scan(n, m):
    hits = 0
    for i in range(n):
        for j in range(m):
            if (i > 1 and j > 1) or i == j:
                hits += 1
            if hits > 6 and j == m - 1:
                break
        if hits > 8:
            break
    return hits


def skipping(n):
    total = 0
    for i in range(n):
        if i % 3 == 0:
            continue
        total += i
    return total


limit = 3
while limit > 0 and classify(0, 1, 2, 0) > 0:
    limit -= 1

print(classify(0, 1, 2, 0), classify(5, 0, 0, 7), limit)
print(scan(4, 4), scan(2, 3))
print(skipping(10), skipping(0))
print([1, 2, 3][1 if limit == 0 else 2], (1, 2)[0])
print(max(1, 2 if limit else 3) + min(4, 5))
