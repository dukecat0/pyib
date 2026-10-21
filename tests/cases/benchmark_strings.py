def main():
    # Strings built, compared and taken apart, which is where the id-into-a-
    # side-table representation is paid for: every operand is an index that
    # has to be resolved before a byte can be read.
    words = ["alpha", "beta", "gamma", "delta", "epsilon"]
    matches = 0
    length = 0
    for i in range(150000):
        word = words[i % 5]
        joined = word + "-" + str(i % 97)
        if joined.startswith("alpha"):
            matches = matches + 1
        upper = joined.upper()
        length = length + len(upper)
    print(matches, length)


main()
