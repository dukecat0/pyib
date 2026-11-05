# Integer operations must promote before losing any original operand bits.
def add(a, b):
    return a + b


def sub(a, b):
    return a - b


def mul(a, b):
    return a * b


edge = 9007199254740991
print(add(edge, 2), sub(-edge, 2))
print(mul(edge, edge))
large = 1234567890123456789012345678901234567890
print(add(large, 7), sub(large, 7), mul(large, 7))
print(sub(large, large), mul(large, 0), add(large, -1234567890123456789012345678901234567890))
print(add(True, edge), mul(False, large), sub(True, True))
values = [edge, 2, large]
print(values[0] + values[1], values[2] * values[1])
value = edge
value += 2
value *= 7
value -= 11
print(value)
# Promotion must retain loop-carried values, even without container allocations.
x = 1
for i in range(100):
    x *= 3
print(x)
print(sub(x, x))
# Evaluating the slow path must not repeat an operand's side effects.
events = []

def operand(label, value):
    events.append(label)
    return value


print(operand("left", edge) * operand("right", edge))
print(events)
print(-large, -add(edge, 2))
print(sum([edge, 2]), sum([large, large]), sum([large, -large]))
print(add(2.5, 3), sub(2.5, 3), mul(2.5, 3))
d = {"value": edge}
d["value"] += 2
print(d)
print(add(edge, 2) == 9007199254740993, large == 1234567890123456789012345678901234567890)
# Former range refusals must now produce the exact result, including break.
total = 0
for k in range(200):
    total = total + 99999999999999
print(total)
print(add(1152921504606846976, 1), mul(4611686018427387904, 4))
print(sub(-9223372036854775808, 1))
minimum = -9223372036854775808
print(add(-minimum, 1))
total = 0
for k in range(200):
    total = total + 99999999999999
    if k > 150:
        break
print(total)
