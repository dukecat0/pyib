import reprlib

print(reprlib.repr([1, 2, 3, 4, 5, 6, 7, 8]))
print(reprlib.repr("abcdefghijklmnopqrstuvwxyz"))
print(reprlib.repr({"a": 1, "b": 2, "c": 3, "d": 4, "e": 5}))
print(reprlib.repr((1, 2, 3, 4, 5, 6, 7)))
print(reprlib.repr({1, 2, 3, 4, 5, 6, 7, 8}))
print(reprlib.repr(10 ** 50))
print(reprlib.repr([[1, 2], [3, 4]]))
