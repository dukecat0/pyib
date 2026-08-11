def main():
    # Straight-line floating point over locals: no containers, no strings, and
    # nothing to allocate. This is the case both compilers should lower to the
    # same handful of instructions, so a gap here is a codegen gap and not a
    # representation one.
    x = 0.5
    y = 1.5
    total = 0.0
    for _ in range(20000000):
        x = x * 0.999 + 0.001
        y = y - x * 0.5
        total = total + x * y
    print(total)


main()
