# What a list holds, on both sides of a call.
#
# Two facts meet here, and each is a wrong answer if it is got wrong rather than
# a missed optimisation, because the emitter compiles `xs[i] + ":"` as a string
# concatenation exactly when it believes the elements are strings.
#
#   * a parameter holds what its callers pass, elements included -- so a list of
#     strings handed to a function is still a list of strings inside it;
#   * handing a list to a function only costs the *caller* what it knows when
#     the callee can actually change it. A function that subscripts its argument
#     and nothing else changes nothing.
#
# The second is the one with teeth: without it every call is the end of knowing
# what a list holds, and `names = build(); count(names); parse(names)` loses it
# at the first call. With it, a callee that appends -- directly, through another
# call, or through an alias it stored somewhere -- still has to cost the caller
# its answer.


def reads(xs):
    return len(xs)


def appends(xs):
    xs.append(2)


def hands_on(xs):
    appends(xs)


def assigns(xs):
    xs[0] = 5


kept = []


def stores(xs):
    global kept
    kept = xs


def build(count):
    names = []
    for index in range(count):
        names.append("cat" + str(index))
    return names


# A callee that appends. `xs[1]` is a number afterwards, whatever the list held
# when it went in.
def after_append():
    xs = ["a"]
    appends(xs)
    return xs[1] + 1


# The same, one call further away: `hands_on` does not touch the list itself.
def after_indirect_append():
    xs = ["a"]
    hands_on(xs)
    return xs[1] + 1


# A callee that assigns into it by index.
def after_assign():
    xs = ["a", "b"]
    assigns(xs)
    return xs[0] + 1


# A callee that keeps a reference, mutated later under the other name.
def after_alias():
    xs = ["a"]
    stores(xs)
    kept.append(3)
    return xs[1] + 1


# A callee that only reads. The caller still knows, which is the whole point.
def after_read():
    xs = ["a"]
    length = reads(xs)
    return xs[0] + str(length)


# Both halves at once, and the shape real code has: a list built by one
# function, handed to a second that only reads it, then to a third that reads an
# element back out.
def label(names, index):
    return names[index % 8] + ":" + str(index)


def count_of(names):
    return len(names)


def report(names):
    total = count_of(names)
    return label(names, 3) + "/" + str(total)


print(after_append())
print(after_indirect_append())
print(after_assign())
print(after_alias())
print(after_read())
print(report(build(8)))
