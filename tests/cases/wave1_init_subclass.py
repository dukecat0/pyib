log = []


class Plugin:
    def __init_subclass__(cls, tag="default"):
        super().__init_subclass__()
        log.append(("Plugin", cls.__name__, tag))


class Alpha(Plugin, tag="alpha"):
    pass


class Beta(Plugin):
    pass


class Explicit:
    @classmethod
    def __init_subclass__(cls, code=0):
        super().__init_subclass__()
        log.append(("Explicit", cls.__name__, code))


class SubExplicit(Explicit, code=7):
    pass


class Root:
    def __init_subclass__(cls):
        log.append(("Root", cls.__name__))


class Left(Root):
    def __init_subclass__(cls):
        log.append(("Left", cls.__name__))
        super().__init_subclass__()


class Right(Root):
    def __init_subclass__(cls):
        log.append(("Right", cls.__name__))
        super().__init_subclass__()


class Diamond(Left, Right):
    pass


def main():
    for entry in log:
        print(entry)


main()
