# A garbage-collection scan benchmark: a module-level loop (where the
# safepoint lives) whose churn is freshly built *lists*, so every collection
# marks the root set -- globals, the loop's own block parameters, and the
# previous iterations' live containers -- by walking their tag columns.
#
# The live set is deliberately all-numeric, which is the case the scan costs
# on: an all-scalar tag column is read element by element to learn that
# nothing in it needs marking. `keep` stays a constant size so the scan is
# the same work at every safepoint, and the counts printed are what the sweep
# must get right: any collection that frees a live list or keeps a dead one
# changes the checksum.
#
# 2M iterations collects ~50 times at the default threshold. Same corpus
# constraints as the other benchmarks: no comprehensions, no f-strings,
# state derived from the index.


def main():
    keep = []
    checksum = 0
    index = 0
    while index < 2000000:
        # Fresh garbage every iteration: last round's list is unreachable as
        # soon as `xs` is rebound, and no region can roll back a global store.
        xs = [index, index + 1, index * 2, index ^ 7]
        if index % 100 == 0:
            keep.append(xs)
            if len(keep) > 512:
                keep = keep[1:]
            checksum = (checksum + xs[0] + xs[3]) % 1000003
        index = index + 1
    total = 0
    for row in keep:
        total = total + row[2]
    print(len(keep), checksum, total)


main()
