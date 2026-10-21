# Iterating a string.
#
# A string is counted like a sequence: the iterator ends at its length and each
# step cuts one character out of its buffer as a fresh one-character string.
# Both halves dispatch on the iterable's tag -- at compile time when it is
# known, at runtime when it is not -- and the payload is an id into the *string*
# table, so it must never reach the list or dict length reads.


# A literal, whose tag is known while emitting.
for c in "abc":
    print(c)

# A string held in a local.
word = "hey"
for c in word:
    print(c)

# Empty: the end bound equals the start, so the body never runs.
for c in "":
    print("never")

empty = ""
for c in empty:
    print("never")
print("empty done")

# The items really are strings: they concatenate, compare, and have length 1.
joined = ""
for c in "xyz":
    joined = joined + c
print(joined)
print(joined == "xyz")
for c in "ab":
    print(len(c))

count = 0
for c in "banana":
    if c == "a":
        count = count + 1
print(count)

# Nested, so the inner iterator is set up again on every outer step.
for a in "ab":
    for b in "cd":
        print(a + b)

# Through a parameter, where the tag only shows up at runtime.
def spell(text):
    for c in text:
        print(c)


spell("dog")
spell("")


# A string built at runtime rather than one of the constants.
def shout(text):
    return text.upper()


for c in shout("hi"):
    print(c)

# Collected into a list, and via a comprehension.
letters = []
for c in "list":
    letters.append(c)
print(letters)
print(len(letters))
print([c for c in "comp"])


# One loop fed strings, lists, and dicts in turn, so the runtime dispatch has
# to pick the right arm each time rather than folding to one.
def collect(value):
    out = []
    for item in value:
        out.append(item)
    return out


print(collect("str"))
print(collect(["a", "b"]))
print(collect({"k": 1, "j": 2}))
print(collect(range(3)))


# `yield from` a string: the sub-iterator is counted the same way, and its
# position lives in the generator's frame across the suspension.
def letters_of(text):
    yield from text


for c in letters_of("gen"):
    print(c)


def around():
    yield "<"
    yield from "ab"
    yield ">"


for c in around():
    print(c)


def nothing():
    yield from ""


for c in nothing():
    print("never")
print("done")
