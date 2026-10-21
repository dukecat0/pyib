# CPython numeric edge behavior, including errors propagated out of callees.
def right(value, count):
    return value >> count


def left(value, count):
    return value << count


for count in [0, 1, 2, 8, 52, 53, 63, 64, 65, 1000, 1152921504606846976]:
    print(count, right(5, count), right(-5, count), right(0, count), left(0, count))
for count in range(8):
    print(left(17, count), left(-17, count), right(-17, count))
print(left(True, True), right(True, True), left(False, 1000))
print(right(-9223372036854775808, 11), right(-9223372036854775808, 63))
print(right(4611686018427387904, 11), right(4611686018427387904, 64))

# Both the direct operator and an operation in a callee must transfer to the
# active handler before any invalid machine shift is evaluated.
for count in [-1, -64, -1152921504606846976]:
    try:
        print(0 << count)
    except ValueError as error:
        print(str(error), error.args)
    try:
        print(right(5, count))
    except ValueError as error:
        print(str(error), error.args)
    try:
        print(left(0, count))
    except ValueError:
        print('left caught')
    finally:
        print('finally')

x = 9
x <<= 2
x >>= 1000
print(x)
try:
    x >>= -1
except ValueError:
    print('inplace caught', x)


def rounded(value, digits):
    return round(value, digits)


def rounded_integer(value):
    return round(value)


for value in [1.6e308, -1.6e308, 1.7976931348623157e308]:
    try:
        print(rounded(value, -308))
    except OverflowError as error:
        print(str(error), error.args)
print(rounded(1.4e308, -308), rounded(1.6e308, -309))
print(round(True), round(True, 0), round(False, -1), round(2.675, 2))
print(round(1152921504606846976), round(1152921504606846976, 1))
print(round(-1.0, -1000), round(-0.0, -1000), round(-1.0, -1152921504606846976))
for text in ['inf', '-inf', 'nan']:
    value = float(text)
    print(round(value, 0), round(value, -1000), round(value, 1000))
    try:
        print(rounded_integer(value))
    except ValueError as error:
        print(str(error), error.args)
    except OverflowError as error:
        print(str(error), error.args)
print('after errors', rounded(12.25, 1), right(-123, 3))
