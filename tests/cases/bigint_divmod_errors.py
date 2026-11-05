# Integer zero division must use catchable Python errors, not handle arithmetic.
def check(a, b):
    try:
        print(a // b)
    except ZeroDivisionError as error:
        print('floor', str(error))
    try:
        print(a % b)
    except ZeroDivisionError as error:
        print('modulo', str(error))
    try:
        print(divmod(a, b))
    except ZeroDivisionError as error:
        print('divmod', str(error))


check(9007199254740993, 0)
check(-123456789012345678901234567890123456789, False)
check(7, 0)

# Type validation must precede the divisor-zero test on dynamic operands.
def operand(flag):
    if flag:
        return [1]
    return 1


def invalid(a, b):
    try:
        a // b
    except TypeError:
        print('floor type')
    try:
        a % b
    except TypeError:
        print('modulo type')
    try:
        divmod(a, b)
    except TypeError:
        print('divmod type')


invalid(operand(True), 0)
print('continued')
