# List element access from inside the native-integer subset.
#
# Every function here takes and returns ints and reads or writes a list at an
# int index, which is what makes it a candidate for an i64 variant
# (`src/compiler/int_specialize.rs`). The point of the file is that the variant
# must answer exactly what the tagged path answers, so each shape below is one
# the variant could get wrong on its own:
#
#   * a negative index, which Python counts from the end
#   * an element that is not an int, compared against one
#   * a bool in the list, which is equal to 1 but does not print as it
#   * a float element, which is equal to an int of the same value
#   * a write, whose stored tag decides what comes back out
#
# The list is a parameter in each case. A parameter used with both integer and
# mixed-list callers has no element type and keeps the runtime comparison; a
# parameter with only integer-list callers enters the native i64 path.


def count_zeros(xs, n):
    total = 0
    i = 0
    while i < n:
        if xs[i] == 0:
            total = total + 1
        i = i + 1
    return total


def last_is(xs, value):
    if xs[-1] == value:
        return 1
    return 0


def first_unequal(xs, n, value):
    i = 0
    while i < n:
        if xs[i] != value:
            return i
        i = i + 1
    return -1


def fill(xs, n, value):
    i = 0
    while i < n:
        xs[i] = value
        i = i + 1
    return n


def swap_ends(xs, n):
    first = xs[0]
    xs[0] = xs[n - 1]
    xs[n - 1] = first
    return n


# These two have only integer-list callers, so ParamElems proves each
# subscript is an int. The i64 variant should carry that element natively:
# arithmetic and ordering are the two uses a dynamically tagged element cannot
# enter without falling back to the ordinary emitter.
def weighted_sum(xs, n):
    total = 0
    i = 0
    while i < n:
        total = total + xs[i] * (i + 1)
        i = i + 1
    return total


def count_below(xs, n, limit):
    total = 0
    i = 0
    while i < n:
        if xs[i] < limit:
            total = total + 1
        i = i + 1
    return total


numbers = [0, 1, 0, 2, 0]
print(count_zeros(numbers, 5))
print(last_is(numbers, 0), last_is(numbers, 1))
print(first_unequal(numbers, 5, 0))

# A list whose elements are not all ints. The comparison has to keep Python's
# answers: True == 1, 2.0 == 2, and a string equals neither.
mixed = [True, 2.0, "3", 4]
print(first_unequal(mixed, 4, 1))
print(first_unequal(mixed, 4, 2))
print(mixed[0], mixed[1], mixed[2], mixed[3])

# Writing through the subset, then reading back on the tagged path: the tag
# stored beside the payload is what `print` renders.
target = [9, 9, 9]
print(fill(target, 3, 7), target)

ends = [1, 2, 3, 4]
print(swap_ends(ends, 4), ends)

# A negative index and a list built by append rather than by literal.
built = []
k = 0
while k < 4:
    built.append(k * 2)
    k = k + 1
print(last_is(built, 6), built[-1], built[-4])
print(count_zeros(built, 4))

typed = [3, -1, 4, 2]
print(weighted_sum(typed, 4))
print(
    count_below([3, -1, 4, 2], 4, 3),
    count_below([3, -1, 4, 2], 4, -1),
)
