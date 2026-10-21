# Function-loop collection must preserve locals, suspended module expressions,
# defaults and region-owned rows. Deeper callers are deliberately not collected.
def build(seed):
    return [seed, seed + 1]


def churn(count, borrowed=[31, 32]):
    keep = []
    original = build(17)
    for i in range(count):
        xs = [i, i + 1]
        if i % 13 == 0:
            keep.append(xs)
            if len(keep) > 9:
                keep = keep[1:]
    total = original[0] + borrowed[1]
    for row in keep:
        total = total + row[1]
    return total


def parent():
    # This caller's returned allocation is not region-owned. Collection in
    # churn must be suppressed while this unenumerated frame is suspended.
    held = build(91)
    result = churn(160)
    return held[0] + result


def fail():
    result = churn(120)
    raise ValueError(result)


print([701, 702], churn(1800))
print(parent())
try:
    print([801, 802], fail())
except ValueError as error:
    print(error.args)
# The exceptional return and module landing pad must remove their root scopes.
print([901, 902], churn(1600))


def recursive(depth):
    held = build(depth + 40)
    if depth > 0:
        value = recursive(depth - 1)
    else:
        value = churn(120)
    return held[0] + value


print(recursive(3))
