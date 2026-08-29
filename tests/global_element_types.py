# What a module-level list holds, when the thing that put it there is not the
# assignment.
#
# The whole-program element type of a global is joined over its *stores*, and a
# store is not the only way something gets into a list. Every shape below
# mutates one somewhere other than at its assignment and then reads an element
# back from a *different function* -- which is the case the per-unit
# flow-sensitive view cannot reach, because the mutation and the read are in
# different units.
#
# The three at the top each printed a wrong answer: the element type stayed at
# whatever the assignment put there, so `xs[1] + 1` compiled as a string
# concatenation and printed the id of a string rather than a number.

# Appended in another function, through `global`.
appended = ["a"]


def append_number():
    global appended
    appended.append(2)


def read_appended():
    return appended[1] + 1


append_number()
print(read_appended())

# Appended in another function, through a parameter -- the global is not even
# named there, so nothing in that unit says which binding was mutated.
through_param = ["a"]


def append_to(target):
    target.append(3)


def read_through_param():
    return through_param[1] + 1


append_to(through_param)
print(read_through_param())

# Assigned into by index, which replaces an element rather than adding one.
assigned = ["a", "b"]


def assign_number():
    global assigned
    assigned[1] = 7


def read_assigned():
    return assigned[1] + 1


assign_number()
print(read_assigned())

# Aliased and then mutated under the other name.
aliased = ["a"]
alias = []


def alias_and_append():
    global alias
    alias = aliased
    alias.append(4)


def read_aliased():
    return aliased[1] + 1


alias_and_append()
print(read_aliased())

# Extended with a sequence of something else.
extended = ["a"]


def extend_it():
    global extended
    extended.extend([5, 6])


def read_extended():
    return extended[1] + 1


extend_it()
print(read_extended())

# And the case the join is *for*: a global list built entirely by appending,
# read from a function, with nothing else touching it. Every element is a
# string, and knowing that is what makes `names[i] + ":"` a concatenation the
# compiler can name -- and so an allocation a region can free.
names = []
for index in range(8):
    names.append("cat" + str(index))


def label(index):
    return names[index % 8] + ":"


print(label(3))
print(label(11))

# A list of numbers built the same way, so the join is exercised in the
# direction that is *not* a string.
sizes = []
for index in range(8):
    sizes.append(index * 3)


def total():
    running = 0
    for index in range(8):
        running = running + sizes[index] + 1
    return running


print(total())
