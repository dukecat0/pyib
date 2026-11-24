# Integer arithmetic produces an `Integer` fact: an int of either
# representation. Chained operations stay on the checked scalar path, so
# these pin the places that must still see the runtime tag: a value that
# promotes to a BigInt part-way through a chain or a loop, its negation,
# mixing with bool and float, and every consumer that reads it back.

def chain(a, b):
    c = a * b
    d = c + a - b
    return d * d - c

small = 3
print(chain(small, 4), chain(-small, 7))
edge = 9007199254740991
print(chain(edge, 2))
print(chain(edge, -edge))

# A loop-carried value that crosses into a BigInt and back down.
x = 1
trace = []
for step in range(70):
    x = x * 3 + step
    if step % 10 == 9:
        trace.append(x % 1000003)
print(x)
print(trace)
y = x
for _ in range(60):
    y = y // 7 - 1
print(y)

# Negation of an inline value whose result is still an integer.
n = 5 * 7
print(-n, -(n * edge), -(-(n * edge)))

# Bool operands: the result is an int, never a bool.
flag = True
count = flag + flag
print(count, flag * 7, count - flag, (flag + 0) * edge)

# Float mixed in leaves the integer domain.
z = small * 2
print(z + 0.5, z * 1.5, z / 4, z // 4.0, z % 4.0)

# Every consumer reads the actual value back.
values = [10, 20, 30, 40]
key = small * 2 - 5
print(values[key], values[key - 2])
table = {}
for i in range(5):
    table[i * i + 1] = i * edge
print(sorted(table), table[17])
print(str(n * n), f"{n * edge}", repr(chain(edge, 3)))
print(n * 2 == 70, n * 2 < 71, n * edge == 35 * edge, n * edge != edge)
print(divmod(n * edge, 1000003), abs(-(n * 3)))
total = 0
for i in range(1, 200):
    total = total + i * i * i
print(total, total % 997, total // 1000)
