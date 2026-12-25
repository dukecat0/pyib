class RegistryMeta(type):
    @classmethod
    def __prepare__(mcs, name, bases):
        return {"prepared": True, "kind": "plugin"}

    def __new__(mcs, name, bases, namespace):
        namespace["registered_name"] = name
        cls = super().__new__(mcs, name, bases, namespace)
        return cls


class TagMeta(type):
    def __instancecheck__(cls, obj):
        return isinstance(obj, int) and obj > 0

    def __subclasscheck__(cls, sub):
        return sub is bool or sub is int


class Plugin(metaclass=RegistryMeta):
    version = 2


class PositiveInt(metaclass=TagMeta):
    pass


def main():
    print(Plugin.prepared, Plugin.kind, Plugin.registered_name, Plugin.version)
    p = Plugin()
    print(p.version)
    print(isinstance(5, PositiveInt), isinstance(-1, PositiveInt), isinstance("x", PositiveInt))
    print(issubclass(int, PositiveInt), issubclass(bool, PositiveInt), issubclass(str, PositiveInt))


main()
