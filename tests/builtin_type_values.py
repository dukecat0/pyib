def convert(factory, value):
    return factory(value)


def empty(factory):
    return factory()


factories = [str, int, float, bool]
print(str(), int(), float(), bool())
for factory in factories:
    print(factory, factory.__name__, factory.__qualname__, factory.__module__)
    print(repr(factory), str(factory), bool(factory))
    print(convert(factory, "42"))
    print(empty(factory))

text_factory = str
print(text_factory is str, text_factory == str, text_factory != int)
print(convert(text_factory, [1, 2, 3]))
print(convert(int, 3.9), convert(float, True), convert(bool, []))
print(list(map(str, [1, 2, 3])))
print(sorted([10, 2, 1], key=str))
for key in [str, int]:
    print(sorted(["10", "2", "1"], key=key))


def parse(value, factory=str):
    return factory(value)


print(parse(8), parse("9", int))


def choose(flag):
    if flag:
        return str
    return int


for flag in [True, False]:
    factory = choose(flag)
    print(factory("7"))

# The outer call marker belongs to choose(True)'s result, not to its argument.
print(choose(True)(int))
print(choose(True)(str(3)))

lookup = {str: "text", int: "integer", float: "real", bool: "boolean"}
print(lookup[str], lookup[int], lookup[float], lookup[bool])
print(len({str, int, str, float, bool}), str in lookup, int in {str, int})

for value in ["hello", 4, 3.5, True, None, [1]]:
    print(isinstance(value, str), isinstance(value, int),
          isinstance(value, float), isinstance(value, bool))
    print(isinstance(value, (str, (int, float))))

print(isinstance("hello", (str, 3)))
print(isinstance(3, ()))
print(isinstance(3, (str, ValueError)))
error = ValueError("test")
print(isinstance(error, ValueError), isinstance(error, Exception),
      isinstance(error, (str, TypeError, ValueError)), isinstance(error, str))
try:
    print(isinstance([], (str, 3)))
except TypeError:
    print("invalid class")
try:
    print(isinstance(1, 3))
except TypeError as error:
    print(str(error))


class Label:
    def __init__(self, text):
        self.text = text

    def __str__(self):
        return self.text


print(convert(str, Label("label")))
print(isinstance(Label("x"), str), isinstance(Label("x"), Label))


def user_factory(value):
    return value + 2


# A mixed native constructor / Python function must preserve the result tag.
for factory in [str, user_factory]:
    print(convert(factory, 5))

# Likewise a mixed native constructor / user-class value.
for factory in [str, Label]:
    print(str(convert(factory, "mixed")))

try:
    print(convert(int, "bad number"))
except ValueError:
    print("bad int")

for index in range(60):
    result = convert(str, [index, index + 1])
    churn = [index] * 20
print(result)


def shadow(str):
    return str + 1


print(shadow(8))
