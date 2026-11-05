# Exact integer division: floor quotient, divisor-signed remainder, no float-first work.
def show(a, b):
    q = a // b
    r = a % b
    pair = divmod(a, b)
    print(q, r, pair)
    print(pair[0] == q, pair[1] == r, a == b * q + r)


# The first heap integer may have handle zero, but it is not a zero divisor.
first_divisor = 9007199254740993
show(5, first_divisor)
show(-5, first_divisor)
show(5, -first_divisor)
show(-5, -first_divisor)
for a, b in [(7, 3), (-7, 3), (7, -3), (-7, -3),
             (0, 7), (0, -7), (True, 2), (False, -3),
             (9007199254740993, 2), (-9007199254740993, 2),
             (9007199254740993, -2), (-9007199254740993, -2),
             (1152921504606846976, 1), (-9223372036854775808, -1),
             (123456789012345678901234567890123456789012345678901, 1234567890123456789),
             (-123456789012345678901234567890123456789012345678901, 1234567890123456789),
             (123456789012345678901234567890123456789012345678901, -1234567890123456789),
             (-123456789012345678901234567890123456789012345678901, -1234567890123456789)]:
    show(a, b)

value = 123456789012345678901234567890123456789
value //= -7
print(value)
value %= 9007199254740993
print(value)

calls = []
def left():
    calls.append('left')
    return 123456789012345678901234567890123456789

def right():
    calls.append('right')
    return -9007199254740993

print(left() // right(), calls)
calls = []
print(left() % right(), calls)
calls = []
print(divmod(left(), right()), calls)

# Retain both outputs across real GC/allocation churn.
kept = divmod(123456789012345678901234567890123456789012345678901, -9007199254740993)
for i in range(300):
    garbage = divmod(123456789012345678901234567890123456789012345678901 + i, 9007199254740993)
print(kept)
# Both results can be heap integers; storing one must not invalidate the other.
factor = 9007199254740993
divisor = 9007199254740995
both = divmod(divisor * factor + divisor - 1, divisor)
print(both, both[0] == factor, both[1] == divisor - 1)

# A returned element outlives its temporary pair and must not be deep-freed.
def take_quotient(a, b):
    return divmod(a, b)[0]


def take_remainder(a, b):
    return divmod(a, b)[1]


saved_q = take_quotient(divisor * factor + divisor - 1, divisor)
saved_r = take_remainder(divisor * factor + divisor - 1, divisor)
for i in range(300):
    garbage = divmod(123456789012345678901234567890123456789012345678901 + i, divisor)
print(saved_q, saved_r, saved_q == factor, saved_r == divisor - 1)
# Existing mixed inline/float behavior must stay float-valued.
print(7 // 2.0, 7 % 2.0, divmod(7.0, -2))
