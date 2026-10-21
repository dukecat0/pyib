def insertion_sort(values):
    i = 1
    while i < len(values):
        current = values[i]
        j = i - 1
        while j >= 0 and values[j] > current:
            values[j + 1] = values[j]
            j = j - 1
        values[j + 1] = current
        i = i + 1
    return values


def main():
    # Indexed reads and writes over one list, which is the loop that decides
    # whether an element access costs one load or several. Written out rather
    # than calling .sort() so that both compilers run the same instructions
    # instead of two different library sorts.
    # Small LCG constants: the textbook multiplier times a 31-bit state exceeds
    # 2**53, which pyib's float payload cannot hold exactly, and the benchmark
    # would then be measuring that rather than indexed access.
    seed = 12345
    values = []
    for _ in range(3000):
        seed = (seed * 1103 + 12345) % 32768
        values.append(seed % 10000)

    insertion_sort(values)
    print(values[0], values[1499], values[2999])


main()
