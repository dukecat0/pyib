# An unsettled receiver can be a string or an instance with the same methods.
class Custom:
    def casefold(self):
        return "custom fold"

    def expandtabs(self, tabsize=8):
        return "custom tabs " + str(tabsize)

    def isidentifier(self):
        return False

    def find(self, needle, start=0, end=None):
        return 41

    def rfind(self, needle, start=0, end=None):
        return 42

    def rindex(self, needle, start=0, end=None):
        return 43

    def split(self, sep=None, maxsplit=-1, other=None):
        return ["custom split", str(maxsplit), other]

    def rsplit(self, sep=None, maxsplit=-1):
        return ["custom rsplit", str(maxsplit)]

    def replace(self, old, new, count=-1):
        return "custom replace " + str(count)


def show(value):
    print(repr(value.casefold()))
    print(repr(value.expandtabs()))
    print(repr(value.expandtabs(tabsize=4)))
    print(value.isidentifier())
    print(value.split(maxsplit=1), value.rsplit(maxsplit=1, sep=None))
    print(value.replace("", "-", 2))
    print(value.find("a"), value.rfind("a", 1), value.rindex("a", 0, None))


show("A\ta")
show(Custom())

# Shared count/index can receive bounds when the argument's tag is unsettled.
def bounded(value, needle, start, end):
    print(value.count(needle, start, end), value.index(needle, start, end))


bounded("é🙂é🙂", "🙂", 1, None)
bounded("abba", "b", None, -1)

# No accidental string-table access for an invalid receiver.
try:
    show(4)
except AttributeError:
    print("invalid receiver")

# Class keyword arguments keep their names on a receiver of unsettled type.
def keyword_find(value):
    try:
        print(value.find(needle="a"))
    except TypeError:
        print("search keyword type error")

keyword_find(Custom())
keyword_find("abc")

# A class-specific keyword must reach its method, while a string raises.
def custom_split_keyword(value):
    try:
        print(value.split(other="x"))
    except TypeError:
        print("split keyword type error")
custom_split_keyword(Custom())
custom_split_keyword("abc")
