# A tuple's positions, carried across a parameter.
#
# `ParamElems` gives a sequence parameter one element type, which is the right
# shape for a list and the wrong one for a tuple: `(i, u)` has no single element
# type and a perfectly good pair of them. Without the pair, `def part(i_u): i, u
# = i_u` read both halves as `Bottom`, and `Bottom` operands are what turn `+`
# into a runtime dispatch over strings, lists and tuples. DESIGN.md#performance finding 10.
#
# Every shape below is one the new `ParamTupleElems` could get wrong:
#
#   * positions of different types, read by unpacking and by index
#   * a negative index, which counts from the end
#   * two callers that agree, and two that disagree -- disagreement has to fall
#     back to the answer the parameter had before, not to one caller's
#   * a tuple carrying a list, whose elements the callee then mutates
#   * a tuple of tuples, where a position is itself a shape
#   * an index out of range, which still has to raise
#   * a parameter reassigned inside the callee, after which the shape is gone


def unpacked(pair):
    a, b = pair
    return a + b


def by_index(pair):
    return pair[0] * pair[1]


def from_the_end(triple):
    return triple[-1] - triple[-3]


def mixed(pair):
    # Position 0 is a string and position 1 a number, so `+` on them means two
    # different operators in the same function.
    name, count = pair
    return name + "!", count + 1


def with_list(pair):
    i, xs = pair
    xs.append(i)
    total = 0
    for value in xs:
        total = total + value
    return total


def nested(pair):
    head, rest = pair
    left, right = rest
    return head + left * right


def disagreeing(pair):
    # Two callers pass different shapes, so no shape is agreed and this compiles
    # exactly as it did before the map existed. The answers still have to be
    # Python's.
    first, second = pair
    return first + second


def reassigned(pair):
    a, b = pair
    pair = (b, a)
    c, d = pair
    return a * 1000 + b * 100 + c * 10 + d


def out_of_range(pair):
    return pair[2]


print(unpacked((3, 4)))
print(by_index((5, 6)))
print(from_the_end((10, 20, 45)))
print(mixed(("pyib", 41)))

numbers = [1, 2, 3]
print(with_list((4, numbers)), numbers)

print(nested((1, (2, 3))))

# The same callee, two shapes: ints on one call, strings on the other.
print(disagreeing((7, 8)))
print(disagreeing(("a", "b")))

print(reassigned((2, 5)))

try:
    print(out_of_range((1, 2)))
except IndexError:
    print("IndexError")

# A tuple that reaches the call through a variable rather than being built at
# the call site, and one that reaches it through a global.
pair = (9, 10)
print(unpacked(pair))
print(by_index(pair))
