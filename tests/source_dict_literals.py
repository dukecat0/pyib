"""The native dictionary-literal slice, including branching operands."""
def choose(flag):
    d = {"a": 1 if flag else 2, "b": 3}
    return d["a"] + d["b"]
print(choose(True), choose(False))
d = {True: 1, 1.0: 2, -0.0: 3}
print(len(d), d[True], d[0.0])
