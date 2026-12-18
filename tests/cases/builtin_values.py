# Builtins used as values: passed as a key, mapped, stored and called later.
#
# pyib calls builtins directly but cannot hold one as a value, so the bytecode
# bridge rewrites a builtin name outside a call's callee into a one-argument
# lambda calling it (`WrapBuiltinValues` in src/python_bridge.rs). Before,
# `sorted(xs, key=len)` was refused with "builtin 'len' is used as a value".

words = ["pear", "fig", "banana", "kiwi"]
print(sorted(words, key=len), min(words, key=len), max(words, key=len))
print(list(map(str, [1, 2, 3])), list(map(int, ["4", "5"])), list(map(abs, [-1, 2, -3])))
print(sorted([[3, 1], [2], [1, 1, 1]], key=sum), sorted(["b", "A", "c"], key=ord))
convert = float
print(convert("2.5") * 2)
table = {"len": len, "sum": sum}
print(table["len"]([1, 2, 3]), table["sum"]([1, 2, 3]))


def apply(function, value):
    return function(value)


print(apply(len, "abcd"), apply(sorted, [3, 1, 2]), apply(repr, "x"))
