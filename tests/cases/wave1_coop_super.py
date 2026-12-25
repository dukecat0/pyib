class Base:
    def __init__(self, log):
        log.append("Base")

    def chain(self):
        return ["Base"]


class Left(Base):
    def __init__(self, log):
        log.append("Left")
        super().__init__(log)

    def chain(self):
        return ["Left"] + super().chain()


class Right(Base):
    def __init__(self, log):
        log.append("Right")
        super().__init__(log)

    def chain(self):
        return ["Right"] + super().chain()


class Diamond(Left, Right):
    def __init__(self, log):
        log.append("Diamond")
        super().__init__(log)

    def chain(self):
        return ["Diamond"] + super().chain()


# Direct Left skips Right; Diamond follows C3 MRO through Left -> Right -> Base.
print(Left([]).chain())
print(Right([]).chain())
print(Diamond([]).chain())

log_left = []
Left(log_left)
print(log_left)

log_diamond = []
Diamond(log_diamond)
print(log_diamond)


# Cooperative mixin with no direct base class
class ShoutMixin:
    def speak(self):
        return super().speak().upper() + "!"


class Greeter:
    def speak(self):
        return "hello"


class LoudGreeter(ShoutMixin, Greeter):
    pass


print(LoudGreeter().speak())
