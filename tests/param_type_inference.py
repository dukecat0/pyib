# Interprocedural parameter type inference.
#
# A parameter arrives holding whatever the callers pass. The whole-program pass
# joins the argument tags at every static call site, so a parameter every caller
# passes a string settles as a string -- which is what lets `text.upper()` below
# route to the string method table instead of refusing as an unknown receiver.
#
# The call sites that carry a tag sit inside functions rather than the module
# body: the IR path sees an argument's type only through a caller that itself
# lowers. A value read out of a list is untyped, so `label` is passed a string
# local directly -- that is the fact the pass can prove.


def shout(text):
    # `text` is only ever passed a string, so this is a string method.
    return text.upper()


def label(prefix, n):
    # `prefix` is always a string; `shout(prefix)` threads that tag on to
    # `shout`'s own parameter, so both settle without a single annotation.
    loud = shout(prefix)
    return loud + str(n)


def first_letters(items):
    # `items` is always a list, so `.append` reaches the list method table and
    # the subscript reads a sequence.
    out = []
    for item in items:
        out.append(item)
    return out


def run():
    total = 0
    tag = "item"
    for i in range(3):
        text = label(tag, i)
        total = total + len(text)
    heads = first_letters([1, 2, 3])
    return total, heads


amount, heads = run()
print(amount)
print(heads)
