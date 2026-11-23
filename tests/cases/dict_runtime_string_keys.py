# A dict whose string keys are built at run time rather than written as literals.
#
# These all read a recycled string row before the escape analysis retained a
# subscript store's *index*. `Inst::SetSubscript { container, index, value }`
# was destructured as `{ container, value, .. }` in both
# `escaping_values_with_aliases` and `escapes_body`, so `d[k] = v` recorded that
# the dict retains `v` and said nothing about `k`. For a list that is right --
# the index is a number and owns no row -- but for a dict the index *is* the
# key, and the dict holds it for as long as the row lives.
#
# So a key the frame had allocated looked like a frame temporary, the region
# freed it at exit, and the dict kept its own id. That made the failure read as
# anything but a lifetime bug: `len(d)` was correct, because the rows were all
# still there, while any lookup or key iteration trapped inside the runtime with
#
#     pyib: internal error: string id 22 is out of range (24 live)
#
# which names the index and the watermark and so looks like a range problem. It
# is not: 22 is below 24. The failing half of that check is the generation
# compare beside it -- the row had been handed to someone else.
#
# `BuildMap` always retained both halves, so `{k: v}` was correct and `d[k] = v`
# was not. Found while writing examples/transformer, whose weight loader wanted
# exactly this shape and had to index by integer instead.
#
# The first four cases are the same defect at four sizes: it needed neither a
# loop, nor concatenation, nor a function boundary, which is why the first
# diagnosis -- "keys concatenated in a callee's loop" -- was too narrow. The
# last two guard the containers whose index is genuinely not a key.


def build_in_callee(count):
    table = {}
    for i in range(count):
        table["k" + str(i)] = float(i)
    return table


def build_without_concatenation(count):
    # No `+`: `str()`'s own result is just as much a fresh row.
    table = {}
    for i in range(count):
        table[str(i)] = float(i)
    return table


def build_without_a_loop():
    table = {}
    table["k" + str(0)] = 0.0
    table["k" + str(1)] = 1.0
    return table


def build_and_read_here(count):
    # Never crosses a function boundary, and still failed: the region that
    # owned the key did not have to be a frame's.
    table = {}
    for i in range(count):
        table["k" + str(i)] = float(i)
    total = 0.0
    for i in range(count):
        total += table["k" + str(i)]
    return total


def list_index_is_not_a_key():
    # The other side of the same arm. A list's index is a number, so retaining
    # it has to stay harmless rather than change what the program does.
    items = [0, 0, 0]
    for i in range(3):
        items[i] = i * 10
    return items


def tuple_keys_are_rows_too():
    # The same defect for a different row type: a tuple key is a heap row the
    # dict retains, and it was no more retained than a string one. Not a
    # BigInt index, which is the other shape the unconditional retain touches
    # -- a list cannot be indexed by one in range, so there is nothing to test.
    table = {}
    for i in range(3):
        table[(i, "n" + str(i))] = float(i) * 2.0
    return table


first = build_in_callee(3)
print("callee len " + str(len(first)))
print("callee keys " + str(sorted([key for key in first])))
print("callee lookup " + str(first["k2"]))

second = build_without_concatenation(3)
print("str keys " + str(sorted([key for key in second])))
print("str lookup " + str(second["1"]))

third = build_without_a_loop()
print("no-loop keys " + str(sorted([key for key in third])))
print("no-loop lookup " + str(third["k1"]))

print("same function total " + str(build_and_read_here(3)))

# A dict that outlives several collections, with the keys read afterwards: the
# region freed the key at its exit, so reading long after the build is what
# turns a freed row into a recycled one.
survivor = build_in_callee(8)
filler = []
for index in range(200):
    filler.append("pad" + str(index))
print("survivor keys " + str(sorted([key for key in survivor])))
print("survivor values " + str(sorted([survivor[key] for key in survivor])))
print("filler len " + str(len(filler)))

# Rebinding a key's row: the same key string written twice must leave one entry.
rebound = {}
for index in range(4):
    rebound["same"] = float(index)
print("rebound " + str(len(rebound)) + " " + str(rebound["same"]))

print("list stores " + str(list_index_is_not_a_key()))

tuples = tuple_keys_are_rows_too()
print("tuple keys " + str(sorted([key[1] for key in tuples])))
print("tuple lookup " + str(tuples[(2, "n2")]))
