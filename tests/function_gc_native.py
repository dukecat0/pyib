# Native list equality can call a method while its i64 frame is suspended.
# Dropping the comparison operands from their list makes that hidden frame's
# roots matter: the callback must not authorize collection through it.
operands = []


class Probe:
    def __init__(self, value):
        self.value = value

    def __eq__(self, other):
        operands[0] = 0
        operands[1] = 0
        keep = []
        for i in range(160):
            row = [i, i + 1]
            if i % 17 == 0:
                keep.append(row)
        return self.value == other.value


def same(items):
    if items[0] == items[1]:
        return 1
    return 0


# Equality retains these inner lists in C registers while __eq__ removes their
# last ordinary owner. The callback's own object parameters do not root them.
operands = [[Probe(71), [1, 2]], [Probe(71), [1, 2]]]
print([901, 902], same(operands))
print(operands)
