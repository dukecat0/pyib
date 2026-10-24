# Large enough to cross the guarded native numeric-sort boundary. These exact
# results also run with SIMD disabled, both linkages, JIT and collecting GC.
def make_values(size, seed):
    values = []
    state = seed
    for i in range(size):
        state = (state * 25173 + 13849) % 65536
        values.append(state - 32768)
    return values


for size in (4095, 4096, 4097, 8193):
    numbers = make_values(size, 953)
    numbers.sort()
    print(numbers)
    numbers.sort()
    print(numbers[:8], numbers[-8:])
    numbers.reverse()
    numbers.sort()
    print(numbers[:8], numbers[-8:])

fractions = []
for number in make_values(8193, 491):
    fractions.append(number / 8.0)
fractions.append(float('inf'))
fractions.append(float('-inf'))
fractions.sort()
print(fractions)

# One exceptional representation outside the fixed prefilter positions must
# disable the unstable path, retaining the order of equal signed zeros.
zeroes = []
for number in make_values(4097, 799):
    zeroes.append(number / 8.0)
zeroes[1] = -0.0
zeroes[2] = 0.0
zeroes[3] = -0.0
zeroes.sort()
print(zeroes)

# Bool/int/float values can compare equal while remaining distinguishable.
mixed = []
for i in range(4097):
    mixed.append(i % 7)
    if i % 11 == 0:
        mixed.append(True)
    if i % 13 == 0:
        mixed.append(1.0)
mixed.sort()
print(mixed)


def first(pair):
    return pair[0]


records = []
for i in range(4097):
    records.append(((i * 37) % 23, i))
print(sorted(records, key=first))
print(sorted(records, key=first, reverse=True))

words = []
for i in range(4097):
    words.append(str((i * 97) % 127))
words.sort()
print(words)
