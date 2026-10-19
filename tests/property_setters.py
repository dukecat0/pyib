class Reading:
    def __init__(self, value):
        self._value = value

    @property
    def value(self):
        return self._value * 2

    @value.setter
    def value(self, new):
        if new < 0:
            raise ValueError("negative reading")
        self._value = new + 1

    @value.deleter
    def value(self):
        self._value = 0


class Inherited(Reading):
    pass


class ReadOnly(Reading):
    @property
    def value(self):
        return self._value + 10


class Ordinary:
    def __init__(self, value):
        self.value = value


def assign(obj, value):
    obj.value = value


for obj in [Reading(2), Inherited(3), Ordinary(4)]:
    print(obj.value)
    assign(obj, 5)
    print(obj.value)

read_only = ReadOnly(7)
print(read_only.value)
try:
    assign(read_only, 4)
except AttributeError:
    print("read only")
print(read_only.value)

obj = Reading(1)
try:
    obj.value = -1
except ValueError as error:
    print(str(error))
print(obj.value)
del obj.value
print(obj.value)
ordinary = Ordinary(8)
del ordinary.value
try:
    print(ordinary.value)
except AttributeError:
    print("missing value")
try:
    del ordinary.value
except AttributeError:
    print("already deleted")
try:
    del read_only.value
except AttributeError:
    print("cannot delete")


class Stored:
    def __init__(self):
        self._items = []

    @property
    def items(self):
        return self._items

    @items.setter
    def items(self, value):
        self._items = value


stored = Stored()
for index in range(40):
    stored.items = [index, index + 1]
print(stored.items)


class Replaced:
    @property
    def value(self):
        return 1

    @value.setter
    def value(self, value):
        print("stale setter must not run")

    @property
    def value(self):
        return 8


replaced = Replaced()
print(replaced.value)
try:
    replaced.value = 3
except AttributeError:
    print("fresh descriptor")


class Constant:
    @property
    def value(self):
        return 1

    value = 12


print(Constant().value)


class Masked(Reading):
    value = 100


masked = Masked(1)
print(masked.value)
masked.value = 2
print(masked.value)
del masked.value
print(masked.value)


class Discarded:
    @property
    def payload(self):
        return None

    @payload.setter
    def payload(self, value):
        pass


class PlainPayload:
    def __init__(self):
        self.payload = None


def attach(holder, index):
    # The real setter discards its argument, but the ordinary-field dispatch
    # retains it. Escape analysis must account for both implementations.
    holder.payload = [index, index + 1]


plain_payload = PlainPayload()
discarded = Discarded()
for index in range(40):
    attach(discarded, index)
    attach(plain_payload, index)
    churn = [index] * 20
print(plain_payload.payload)


class AccessorNames:
    def __init__(self):
        self._value = 0

    @property
    def value(self):
        return self._value

    @value.setter
    def value(self, value):
        self._value = value

    def _pyib_set_value(self, value):
        return value + 100


names = AccessorNames()
names.value = 6
print(names.value, names._pyib_set_value(7))
