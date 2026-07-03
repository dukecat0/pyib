def make_zeros(count):
    items = []
    i = 0
    while i < count:
        items.append(0)
        i = i + 1
    return items


def solve(row, size, cols, diag_down, diag_up):
    if row == size:
        return 1

    total = 0
    col = 0
    while col < size:
        down_index = row + col
        up_index = row - col + size - 1

        if cols[col] == 0:
            if diag_down[down_index] == 0:
                if diag_up[up_index] == 0:
                    cols[col] = 1
                    diag_down[down_index] = 1
                    diag_up[up_index] = 1

                    total = total + solve(
                        row + 1,
                        size,
                        cols,
                        diag_down,
                        diag_up,
                    )

                    cols[col] = 0
                    diag_down[down_index] = 0
                    diag_up[up_index] = 0

        col = col + 1

    return total


def main():
    size = 11
    diagonal_count = size + size - 1

    cols = make_zeros(size)
    diag_down = make_zeros(diagonal_count)
    diag_up = make_zeros(diagonal_count)

    print(solve(0, size, cols, diag_down, diag_up))


main()