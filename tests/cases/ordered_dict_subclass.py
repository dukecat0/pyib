"""OrderedDict subclasses (repr `Name({...})`, move_to_end, popitem(last=)),
and `__contains__`/`__len__` defined by classes, beside classes without
them."""
from collections import OrderedDict


class Output(OrderedDict):
    pass


class Cache(OrderedDict):
    def __init__(self, limit):
        super().__init__()
        self.limit = limit

    def put(self, k, v):
        self[k] = v
        self.move_to_end(k)
        if len(self) > self.limit:
            self.popitem(last=False)


o = Output(a=1, b=2)
print(o, repr(Output()), isinstance(o, dict))
c = Cache(2)
c.put("x", 1)
c.put("y", 2)
c.put("x", 3)
c.put("z", 4)
print(c, list(c), c.limit)


class Stack(list):
    def __contains__(self, x):
        return x == "always"


class Box:
    def __init__(self, items):
        self.items = items

    def __len__(self):
        return len(self.items)

    def __contains__(self, x):
        return x in self.items


s = Stack([1])
print("always" in s, 1 in s, 3 in Box([3]), 4 in Box([3]), len(Box([1, 2])), "x" not in Box(["x"]))
class Empty:
    pass


try:
    print(1 in Empty())
except TypeError as e:
    print("TypeError", e)
