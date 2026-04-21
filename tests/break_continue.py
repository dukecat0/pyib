def main():
    total = 0
    for i in range(10):
        if i == 2:
            continue
        if i == 7:
            break
        total += i

    j = 0
    while j < 7:
        j += 1
        if j == 3:
            continue
        if j == 6:
            break
        total += j

    print(total)


main()
