from abc import ABC, ABCMeta, abstractmethod


class Shape(ABC):
    @abstractmethod
    def area(self):
        pass


class Polygon(Shape):
    def sides(self):
        return 0


class Square(Polygon):
    def __init__(self, s):
        self.s = s

    def area(self):
        return self.s * self.s

    def sides(self):
        return 4


class MetaBase(metaclass=ABCMeta):
    @abstractmethod
    def tag(self):
        pass


class Duck:
    def area(self):
        return 99


class SubDuck(Duck):
    pass


def instantiate(cls):
    return cls()


def main():
    try:
        Shape()
        print("FAIL direct")
    except TypeError:
        print("direct rejected")

    try:
        Polygon()
        print("FAIL partial")
    except TypeError:
        print("partial rejected")

    try:
        instantiate(Shape)
        print("FAIL indirect")
    except TypeError:
        print("indirect rejected")

    try:
        MetaBase()
        print("FAIL meta")
    except TypeError:
        print("meta rejected")

    sq = Square(5)
    print(sq.area(), sq.sides(), isinstance(sq, Shape), issubclass(Square, Shape))
    print(sorted(Shape.__abstractmethods__), sorted(Square.__abstractmethods__))

    print(isinstance(Duck(), Shape), issubclass(Duck, Shape))
    res = Shape.register(Duck)
    print(res is Duck, isinstance(Duck(), Shape), issubclass(Duck, Shape))
    print(isinstance(SubDuck(), Shape), issubclass(SubDuck, Shape))


main()
