def main():
    # A dict used the way real code uses one: a counter that is probed far more
    # often than it grows. Keys stay in a small band so the table is dense and
    # every probe hits, which is the case a hash table wins and a linear scan
    # loses -- the one measurement that separates the two implementations.
    counts = {}
    total = 0
    seed = 1
    for _ in range(300000):
        # Taken modulo the band only at the end: folding the state itself into
        # 251 values makes the generator cycle after a handful of steps, and
        # the dict then holds five keys instead of the intended couple hundred.
        #
        # The multiplier is small on purpose. A textbook LCG's 1103515245 times
        # a 31-bit state lands past 2**53, which pyib's single float payload
        # cannot represent, so the program would be measuring that limit rather
        # than the dict.
        seed = (seed * 1103 + 12345) % 32768
        key = seed % 251
        if key in counts:
            counts[key] = counts[key] + 1
        else:
            counts[key] = 1
        total = total + counts[key]

    checksum = 0
    for k in counts:
        checksum = checksum + k * counts[k]
    print(len(counts), total, checksum)


main()
