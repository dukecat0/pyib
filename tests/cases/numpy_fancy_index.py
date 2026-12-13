# NumPy advanced indexing (integer gather on axis 0, boolean masks), np.round,
# arange(dtype=), np.ndarray as a class.
import numpy as np
def attempt(name, thunk):
    try:
        print(name, thunk())
    except IndexError as error:
        print(name, "IndexError", error)
emb = np.arange(12, dtype=np.float64).reshape(4, 3)
print(emb[np.array([2, 0, -1])])
print(emb[[1, 1]])
ids = np.array([[0, 1], [3, 2]])
print(emb[ids].shape, emb[ids][1, 0])
v = np.array([5, -2, 7, 0])
print(v[v > 0], v[np.array([True, False, True, False])], emb[np.array([True, False, False, True])])
print(emb[emb > 6.5])
attempt("oob", lambda: emb[np.array([4])])
attempt("float idx", lambda: emb[np.array([1.0])])
attempt("mask shape", lambda: v[np.array([True, False])])
picked = [emb, 0][0][np.array([3])]
print(picked)

a = np.arange(3, dtype=np.float64)
print(a, np.arange(4, dtype=np.int64), isinstance(a, np.ndarray), isinstance(3, np.ndarray), type(a) is np.ndarray, np.round(np.array([1.25, 2.5, -0.5]), 1), np.array([1.234, 5.678]).round(2), np.round(2.675, 2))
for x in [a, 1.5, [1]]:
    print(isinstance(x, np.ndarray))
