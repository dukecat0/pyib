import _thread
import time

# 1. Single-thread identity and TIMEOUT_MAX
main_id = _thread.get_ident()
print("main_id_ok", main_id > 0)
print("timeout_max_ok", _thread.TIMEOUT_MAX > 1000.0)

# 2. Spawn threads with 0, 1, 2 args, closure, and callable object
done = []
results = []
worker_ids = []


def worker0():
    wid = _thread.get_ident()
    worker_ids.append(wid != main_id and wid > 0)
    results.append("w0")
    done.append(0)


def worker1(x):
    time.sleep(0.01)
    results.append("w1:" + str(x * 2))
    done.append(1)


def worker2(a, b):
    acc = 0
    for i in range(a, b):
        acc += i
    results.append("w2:" + str(acc))
    done.append(2)


def make_closure(tag):
    def inner(n):
        items = []
        for i in range(n):
            items.append(tag + str(i))
        results.append("cl:" + ",".join(items))
        done.append(3)
    return inner


class Adder:
    def __init__(self, base):
        self.base = base

    def __call__(self, delta):
        results.append("obj:" + str(self.base + delta))
        done.append(4)


_thread.start_new_thread(worker0, ())
_thread.start_new_thread(worker1, (21,))
_thread.start_new_thread(worker2, (1, 11))
_thread.start_new_thread(make_closure("x"), (3,))
_thread.start_new_thread(Adder(100), (23,))

waits = 0
while len(done) < 5 and waits < 500:
    time.sleep(0.01)
    waits += 1

print("all_done", len(done))
print("worker_id_distinct", worker_ids)
results.sort()
print("results", results)

# 3. Multi-thread allocation stress (exercises TLS pool arenas and GC safepoints)
alloc_done = []


def allocator(tid, count):
    total = 0
    for i in range(count):
        lst = [i, i + 1, i + 2]
        d = {"k": str(tid) + "_" + str(i), "v": lst[1]}
        total += d["v"]
    alloc_done.append((tid, total))


_thread.start_new_thread(allocator, (1, 200))
_thread.start_new_thread(allocator, (2, 200))
_thread.start_new_thread(allocator, (3, 200))

waits = 0
while len(alloc_done) < 3 and waits < 500:
    time.sleep(0.01)
    waits += 1

alloc_done.sort()
print("alloc_stress", alloc_done)
