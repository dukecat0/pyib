class Include(str):
    """A string carrying a distinct marker type, as used by Pygments."""


class Nested(Include):
    pass


class Other(str):
    pass


def build(factory, value):
    return factory(value)


def empty(factory):
    return factory()


def shadow(Include):
    return Include("shadowed")


for value in [Include(), Include("root"), Nested("root"), Other("root"), "root"]:
    print(repr(value), str(value), len(value), bool(value))
    print(isinstance(value, str), isinstance(value, Include),
          isinstance(value, Nested), isinstance(value, Other), isinstance(value, int))
    print(value == "root", "root" == value, value in ["root"], value in {"root"})
    print({"root": 7}.get(value, -1))

blank = ""
print(str(Include()) is blank, str(Include()) is str(Include()))
text = Include("héllo\x00世界")
print(text.__class__ is Include, text.__class__ is str)
print(text == "héllo\x00世界", len(text), text[1], text[-1], text[1:5])
print("世界" in text, text.startswith("hé"), text.endswith("世界"))
for result in [str(text), text.upper(), text.lower(), text.strip(), text.replace("absent", "x"),
               text[:], text + "", "" + text, text * 1, text.ljust(1),
               text.removeprefix("absent"), text.removesuffix("absent"),
               f"{text}", f"{text!s}", f"{text:>1}"]:
    print(repr(result), isinstance(result, Include), result.__class__ is str)
print([isinstance(part, Include) for part in Include("a b").split()])
plain = "plain" + str(7)
marked = Include(plain)
copied = Include(marked)
print(marked == plain, marked is plain, copied == marked, copied is marked)
print(str(plain) is plain, str(marked) is marked)
print(f"{marked:>1}" is marked)


def unchanged(value):
    return f"{value:>1}"


def discard_format(value):
    unused = f"{value:>1}"


def returned_format():
    value = Include("returned" + str(9))
    return f"{value:>1}"


for index in range(5):
    discard_format(marked)
    print(unchanged(marked) is marked, marked)
returned = returned_format()
print(returned, isinstance(returned, Include))
print(plain.__class__("plain class"), marked.__class__("marker class"))
for factory in [Include, Nested, Other, str]:
    made = build(factory, "callback")
    print(made, isinstance(made, factory), isinstance(made, str), len(empty(factory)))
print(Include(42), Include(False), Include(None), Include([1, 2]))
print(shadow(str), isinstance(shadow(str), Include))
kept = [Include("keep"), Nested("child")]
for index in range(2500):
    scratch = Include("temporary" + str(index))
    if index % 500 == 0:
        print(scratch, isinstance(scratch, Include))
        fresh = "fresh" + str(index)
        print(isinstance(fresh, Include), fresh.__class__ is str)
print(kept, isinstance(kept[0], Include), isinstance(kept[1], Nested))
print(len({Include("key"), Nested("key"), "key"}))
print({Include("key"): 1, "key": 2})
