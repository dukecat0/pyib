events = []


class LoggedField:
    def __set_name__(self, owner, name):
        self.owner_name = owner.__name__
        self.name = name
        self.private_name = "_" + name
        events.append(("set_name", owner.__name__, name))

    def __get__(self, obj, objtype=None):
        if obj is None:
            return self
        return getattr(obj, self.private_name)

    def __set__(self, obj, value):
        if value < 0:
            raise ValueError("must be non-negative")
        events.append(("set", self.name, value))
        setattr(obj, self.private_name, value)

    def __delete__(self, obj):
        events.append(("delete", self.name))
        setattr(obj, self.private_name, -999)


class ReadOnlyDescr:
    def __init__(self, value):
        self.value = value

    def __get__(self, obj, objtype=None):
        if obj is None:
            return self.value * 10
        return self.value


class Item:
    price = LoggedField()
    label = ReadOnlyDescr(7)

    def __init__(self, price):
        self.price = price


def main():
    it = Item(10)
    print(it.price)
    it.price = 25
    print(it.price)
    print(Item.price.owner_name, Item.price.name)
    print(Item.label, it.label)

    try:
        it.price = -1
        print("FAIL negative")
    except ValueError:
        print("rejected negative")

    del it.price
    print(it.price)

    for e in events:
        print(e)


main()
