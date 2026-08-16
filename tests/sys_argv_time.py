import sys
import time

print(len(sys.argv))
print(len(sys.argv[0]) > 0)

t0 = time.time()
t1 = time.time()
print(t1 >= t0)

s = 0
for _ in range(1000000):
    s += 1
t2 = time.time()
print(t2 >= t0)