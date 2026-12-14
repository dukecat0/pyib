# `del` of a module global unbinds it: later reads, from the module or from a
# function, raise NameError until the name is assigned again.
def show(label, thunk):
    try:
        print(label, thunk())
    except NameError as error:
        print(label, "NameError", error)


x = 5
show("x", lambda: x)
del x
show("x", lambda: x)
try:
    del x
except NameError as error:
    print("del twice", error)
x = "back"
show("x", lambda: x)


def read_total():
    return total * 2


total = 3
print(read_total())
del total
show("total", read_total)


def drop_counter():
    global counter
    del counter


counter = 10
drop_counter()
show("counter", lambda: counter)
counter = 1
for step in range(3):
    counter += step
print(counter)
drop_counter()
try:
    drop_counter()
except NameError as error:
    print("drop twice", error)

for item in [1, 2]:
    tmp = item * 10
    print(tmp)
    del tmp
show("tmp", lambda: tmp)

try:
    raise ValueError("handled")
except ValueError as caught:
    print("caught", caught)
show("caught", lambda: caught)
