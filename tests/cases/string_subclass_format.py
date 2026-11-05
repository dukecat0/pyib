class Marker(str):
    pass


def single(value):
    return f"{value:>1}"


def returned():
    return f"{Marker('returned'):>1}"


value = Marker("marked")
for result in [single(value), f"{value:>1}", f"{value:>1}" "", "" f"{value:>1}",
               f"{value:>1}" f"", f"" f"{value:>1}",
               f"prefix{value:>1}", f"{value:>1}{''}",
               f"{value!s:>1}", f"{value!r:>1}", f"{value:>12}",
               f"{value}", f"{value:}"]:
    print(repr(result), result is value, isinstance(result, Marker), result.__class__ is str)
result = returned()
print(result, isinstance(result, Marker))