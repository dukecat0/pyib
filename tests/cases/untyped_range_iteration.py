# A range reaching a loop without a compile-time type -- here an element of a
# list whose element type the compiler cannot prove -- iterates its own start,
# stop and step. The runtime-dispatched loop used to start every iterable at 0
# with step 1 and take only the stop from the range, so range(5, 8) summed to
# 28 and range(0, 10, 3) listed 0..9. Lists, tuples and strings share the path.


def total_of(value):
    count = 0
    for n in value:
        count = count + n
    return count


def listed(value):
    out = []
    for n in value:
        out.append(n)
    return out


def unknown(x):
    out = []
    out.insert(0, x)
    return out


print(total_of(unknown(range(5, 8))[0]), total_of(unknown(range(2, 9))[0]))
print(listed(unknown(range(5, 8))[0]), listed(unknown(range(0, 10, 3))[0]))
print(listed(unknown(range(10, 0, -3))[0]), total_of(unknown(range(3, 3))[0]),
      listed(unknown(range(-2, 3))[0]))
print(total_of(unknown([1, 2, 3])[0]), listed(unknown((4, 5))[0]), listed(unknown("ab")[0]))
