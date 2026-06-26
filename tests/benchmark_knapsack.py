def best_value(index, capacity, weights, values):
    if capacity <= 0:
        return 0

    if index == len(weights):
        return 0

    best = best_value(index + 1, capacity, weights, values)

    weight = weights[index]
    if weight <= capacity:
        candidate = values[index] + best_value(
            index + 1,
            capacity - weight,
            weights,
            values,
        )
        if candidate > best:
            best = candidate

    return best


def main():
    weights = [2, 5, 6, 7, 3, 4, 9, 5, 2, 1, 6, 8, 7, 3, 4, 5, 2, 9, 6, 4]
    values = [6, 10, 12, 13, 7, 9, 18, 11, 5, 3, 12, 16, 15, 8, 9, 10, 4, 20, 14, 8]
    capacity = 40
    print(best_value(0, capacity, weights, values))


main()