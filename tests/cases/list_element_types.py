# What the tag lattice knows about a list's *elements*, and where it must stop
# knowing.
#
# The element type is not a nicety. Without it, `xs[i]` reads as `Top`, so a `+`
# or `.split()` on it is `Top` too, so `escape::allocates` recognises neither --
# it keys on the result being a heap tag -- so the region system never tracks
# them and nothing is ever freed. A loop over an append-built list peaked at
# 663MB where the same loop over a literal peaked at 2MB.
#
# The other half is the one this file mostly guards. Knowing an element type is
# only safe while nothing can have changed it, and a callee handed the list can:
#
#     def mutate(xs): xs.append(5)
#     xs = ["a"]; mutate(xs); print(xs[1] + 1)
#
# `xs[1]` is a number at run time, but the analysis had it as `str` from the
# literal, so the `+` compiled as *string concatenation*. CPython prints 6; pyib
# printed "a". Every case below where a list crosses a call boundary exists to
# keep that fixed.

results = []


def mutate(xs):
    xs.append(5)


def mutate_and_return(xs):
    xs.append("tail")
    return xs


def read_first(xs):
    return xs[0]


def build(count):
    # The shape almost every Python list has: built by `.append()` in a loop.
    # Its element type has to come from the appends, since the literal is empty.
    out = []
    for index in range(count):
        out.append("n" + str(index))
    return out


# A list built by appending, then indexed and concatenated. The element type
# comes from the appends.
words = build(4)
joined = ""
for word in words:
    joined = joined + word
print(joined)
print(words[0] + "!", len(words[3]))

# The same, but the list is handed to a function that appends a *different*
# type. Nothing at the call site says so, so the element type has to be given
# up -- and the arithmetic afterwards has to be arithmetic.
mixed = ["a"]
mutate(mixed)
print(mixed[1] + 1)
print(len(mixed))

# Appending two types directly is the same question without a call: the element
# type widens rather than believing whichever came last.
both = []
both.append("s")
both.append(7)
print(both[1] + 1, both[0] + "!")

# A list mutated *and* returned by a callee: the returned value is the same
# list, and its element type is no better known than the argument's.
grown = mutate_and_return(["x"])
print(grown[1] + "!", len(grown))

# A literal list, never handed anywhere. This is the case that keeps its element
# type, and the one the memory result depends on.
literal = ["p", "q", "r"]
total = 0
for index in range(3):
    total = total + len(literal[index] + "-")
print(total)

# Passing a list to a function that only *reads* it still gives up the element
# type -- the analysis cannot see that `read_first` does not append. That is the
# conservative direction and it costs precision, not correctness.
print(read_first(literal) + "!")

# A list of lists: the outer element type is a list, and indexing twice still
# has to produce the right kind of value.
nested = []
nested.append(["a", "b"])
nested.append(["c"])
print(nested[0][1] + "!", len(nested[1]))

# Numbers, so the arithmetic path is exercised rather than the string one.
numbers = []
for index in range(5):
    numbers.append(index * 2)
sums = 0
for index in range(5):
    sums = sums + numbers[index] + 1
print(sums)
