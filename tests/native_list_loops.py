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


def sort_again(values):
    return insertion_sort(insertion_sort(values))


def integer_cases():
    for size in [0, 1, 2, 17, 40]:
        values = []
        for i in range(size):
            values.append((size - i) % 7)
        alias = values
        result = sort_again(values)
        print(size, result, result is alias)
        result.append(99)
        print(alias[-1], len(alias))
    large = []
    large.append(9007199254740991)
    large.append(-9007199254740991)
    large.append(0)
    print(sort_again(large))


# Different element kinds and a type-changing store must retain the generic
# comparison and the original element tags.
def generic_sort(values):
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


def change_kind(values):
    values[0] = 1.5
    return generic_sort(values)


def changing_length(values):
    i = 0
    while i < len(values):
        if i == 0:
            values.append(3)
        i = i + 1
    return i


def negative_indices(values):
    values[-1] = values[-2]
    return values


integer_cases()
print(generic_sort([2.5, -1.5, 0.0, 2.5]))
print(generic_sort(["b", "a", "c", "a"]))
print(generic_sort([2, True, 0.5, False]))
print(change_kind([3, 1, 2]))
print(changing_length([1, 2]))
print(negative_indices([10, 20, 30]))
