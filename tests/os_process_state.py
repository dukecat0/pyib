import os

# os.uname() returns a 5-tuple of host descriptions. All five fields describe
# the machine the test runs on, which is the same for the compiled binary and
# CPython, so printing them directly is deterministic.
u = os.uname()
print(len(u))
print(u[0])
print(u[1])
print(u[2])
print(u[3])
print(u[4])

# The result behaves like an ordinary tuple.
print(u[0] == u[0])
print(u[0] != u[1])
print(len(os.uname()) == 5)
print(u == os.uname())

# os.times() returns a 5-tuple of seconds. The values themselves differ
# between the two runs (process start time, scheduling), so only their shape
# and rough properties are printed.
t = os.times()
print(len(t))
print(t[0] >= 0)
print(t[1] >= 0)
print(t[2] >= 0)
print(t[3] >= 0)
print(t[4] > 0)
print(t[0] == t[0])
print(len(os.times()) == 5)

# os.getloadavg() returns a 3-tuple of floats. Load changes between the two
# runs, so again only shape and non-negativity are printed.
g = os.getloadavg()
print(len(g))
print(g[0] >= 0)
print(g[1] >= 0)
print(g[2] >= 0)
print(len(os.getloadavg()) == 3)

# The three answer with tuples whether called through os or a bare import.
from os import uname, times, getloadavg
print(len(uname()) == 5)
print(len(times()) == 5)
print(len(getloadavg()) == 3)