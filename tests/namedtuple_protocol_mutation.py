from typing import NamedTuple

list_target = []
dict_target = {}
grow_target = {}


class ClearList(NamedTuple):
    value: int

    def __repr__(self):
        list_target.clear()
        return "cleared list"


class ClearDict(NamedTuple):
    value: int

    def __repr__(self):
        for key in list(dict_target.keys()):
            dict_target.pop(key)
        return "cleared dict"


class GrowDict(NamedTuple):
    value: int

    def __repr__(self):
        for i in range(30):
            grow_target[i + 10] = i
        return "grown dict"


class GrowList(NamedTuple):
    value: int

    def __repr__(self):
        for i in range(30):
            list_target.append(i)
        return "grown list"


class ClearTruth(NamedTuple):
    value: int

    def __bool__(self):
        list_target.clear()
        return False


list_target.append(ClearList(0))
list_target.append(123)
print(list_target)
dict_target[0] = ClearDict(0)
dict_target[1] = 123
print(dict_target)
dict_target[ClearDict(1)] = "retained value"
dict_target[1] = 123
print(dict_target)
grow_target[GrowDict(0)] = "retained value"
print(grow_target)
list_target.append(ClearTruth(0))
list_target.append(True)
print(any(list_target), list_target)
list_target.append(GrowList(0))
print(list_target)
coerce = bool
print(coerce(ClearTruth(1)), list(map(bool, [ClearTruth(2)])))
while ClearTruth(3):
    print("incorrect truth")
print("finished")
