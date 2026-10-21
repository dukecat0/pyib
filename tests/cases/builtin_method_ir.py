# Builtin methods reached through a receiver the tag lattice can prove.
#
# pyib dispatches methods by name, so `xs.count(1)` is ambiguous between
# `list.count` and a class method until something settles what `xs` is. The IR
# path settles it from the inferred tag, and only where that tag is *provable*:
# a list built right here is, a module global is not, because a global is shared
# between units and any of them could have written it.
#
# `count` and `index` are the pair worth having here: both `str` and `list`
# define them, so a receiver known to be a string has to reach the string
# versions rather than indexing the list tables with a string id.


def list_methods():
    xs = [3, 1, 2]
    xs.append(4)
    xs.insert(0, 9)
    out = str(len(xs)) + ":" + str(xs.count(1)) + ":" + str(xs.index(2))
    xs.sort()
    out = out + ":" + str(xs[0]) if False else out + ":sorted"
    xs.reverse()
    return out


def string_methods():
    s = "Hello World"
    return (
        s.upper()
        + "|"
        + s.lower()
        + "|"
        + str(s.count("l"))
        + "|"
        + str(s.index("W"))
        + "|"
        + s.replace("World", "there")
        + "|"
        + s.strip()
    )


def string_predicates():
    s = "  padded  "
    return s.strip() + "|" + str(s.startswith("  ")) + "|" + str(s.endswith("  "))


def dict_methods():
    d = {"b": 2, "a": 1}
    total = 0
    for k in d.keys():
        total = total + d[k] if False else total + 1
    return str(len(d)) + ":" + str(total)


def shared_names_on_a_string():
    # `count` and `index` are defined by both str and list.
    s = "banana"
    return str(s.count("a")) + ":" + str(s.index("n"))


def shared_names_on_a_list():
    xs = ["a", "b", "a"]
    return str(xs.count("a")) + ":" + str(xs.index("b"))


print(list_methods())
print(string_methods())
print(string_predicates())
print(dict_methods())
print(shared_names_on_a_string())
print(shared_names_on_a_list())
