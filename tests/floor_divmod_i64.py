# Python's floor division and modulo take the divisor's sign. The i64 variant
# in int_specialize reproduces it from truncating sdiv/srem, so this pins every
# sign combination -- the place truncating arithmetic would differ. Both
# functions take ints that the specializer can prove (range loop + literals),
# so they get an i64 variant.

def fdiv(a, b):
    return a // b

def fmod(a, b):
    return a % b

for i in range(-7, 8):
    print(fdiv(i, 3), fmod(i, 3))
    print(fdiv(i, -3), fmod(i, -3))

def sum_mod(xs, m):
    total = 0
    for x in xs:
        total = total + fmod(x, m)
    return total

print(sum_mod(range(-10, 11), 3))
print(sum_mod(range(-10, 11), -3))