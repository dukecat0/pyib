def squares(n):
    i = 0
    while i < n:
        yield i * i
        i = i + 1


def main():
    # A generator driven to exhaustion. Codon compiles one to an LLVM coroutine
    # and its passes usually elide the frame entirely when the generator is
    # created and consumed in the same function, leaving a plain loop; pyib
    # keeps a heap frame. The gap here is the price of that frame.
    total = 0
    for value in squares(3000000):
        total = total + value % 7
    print(total)


main()
