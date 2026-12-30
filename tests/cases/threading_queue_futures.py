import threading
import queue
from queue import Empty, Full
import concurrent.futures
from concurrent.futures import ThreadPoolExecutor, as_completed
import time

# 1. Lock & RLock with context managers and cross-thread counter
lk = threading.Lock()
counter = [0]

def bump(n):
    for _ in range(n):
        with lk:
            counter[0] += 1

t1 = threading.Thread(target=bump, args=(200,))
t2 = threading.Thread(target=bump, args=(200,))
t1.start()
t2.start()
t1.join()
t2.join()
print("lock_counter", counter[0])
print("lock_locked_after", lk.locked())

rl = threading.RLock()
with rl:
    with rl:
        print("rlock_reentrant", True)

# 2. Event
ev = threading.Event()
ev_out = []
def waiter():
    ev.wait(2.0)
    ev_out.append("seen")

tw = threading.Thread(target=waiter)
tw.start()
time.sleep(0.02)
print("event_before", ev.is_set())
ev.set()
tw.join()
print("event_after", ev.is_set(), ev_out)
ev.clear()
print("event_cleared", ev.is_set())

# 3. Condition producer/consumer
cond = threading.Condition(threading.Lock())
items = []
def producer():
    time.sleep(0.02)
    with cond:
        items.append("hello")
        cond.notify()

tp = threading.Thread(target=producer)
tp.start()
with cond:
    while len(items) == 0:
        cond.wait(2.0)
    got = items.pop(0)
tp.join()
print("cond_got", got)

# 4. Semaphore & BoundedSemaphore
sem = threading.Semaphore(2)
print("sem_acq1", sem.acquire(False))
print("sem_acq2", sem.acquire(False))
print("sem_acq3", sem.acquire(False))
sem.release()
print("sem_acq4", sem.acquire(False))

bsem = threading.BoundedSemaphore(1)
bsem.acquire()
bsem.release()
try:
    bsem.release()
    print("ERR: bsem should raise")
except ValueError:
    print("bsem_overflow_raised", True)

# 5. Barrier
bar = threading.Barrier(2)
bar_res = []
def bar_worker():
    bar.wait(2.0)
    bar_res.append("done")

tb = threading.Thread(target=bar_worker)
tb.start()
bar.wait(2.0)
tb.join()
print("barrier", bar_res)

# 6. Timer (one fires, one cancelled)
tm_res = []
def tm_cb(v):
    tm_res.append(v)

tm1 = threading.Timer(0.02, tm_cb, ("fired",))
tm2 = threading.Timer(0.5, tm_cb, ("cancelled",))
tm1.start()
tm2.start()
tm2.cancel()
tm1.join()
tm2.join()
print("timer", tm_res)

# 7. Queue, LifoQueue, PriorityQueue
q = queue.Queue(2)
q.put(10)
q.put(20)
print("q_full", q.full(), q.qsize())
try:
    q.put_nowait(30)
    print("ERR: q full")
except Full:
    print("q_full_raised", True)

q_out = []
def consumer():
    for _ in range(2):
        q_out.append(q.get(True, 2.0))
        q.task_done()

tc = threading.Thread(target=consumer)
tc.start()
q.join()
tc.join()
print("q_out", q_out, q.empty())
try:
    q.get_nowait()
    print("ERR: q empty")
except Empty:
    print("q_empty_raised", True)

lq = queue.LifoQueue()
lq.put("a")
lq.put("b")
lq.put("c")
print("lifo", lq.get(), lq.get(), lq.get())

pq = queue.PriorityQueue()
pq.put(3)
pq.put(1)
pq.put(2)
print("prio", pq.get(), pq.get(), pq.get())

# 8. concurrent.futures ThreadPoolExecutor
def square(x):
    return x * x

def add_pair(a, b):
    return a + b

with ThreadPoolExecutor(3) as ex:
    f1 = ex.submit(square, 7)
    f2 = ex.submit(add_pair, 10, 32)
    print("fut_results", f1.result(), f2.result(), f1.done())
    mapped = list(ex.map(square, [1, 2, 3, 4]))
    print("fut_map", mapped)
    fs = [ex.submit(square, 5), ex.submit(square, 6)]
    vals = []
    for f in as_completed(fs):
        vals.append(f.result())
    vals.sort()
    print("as_completed", vals)

# Future callback & cancel
f_cb = concurrent.futures.Future()
cb_log = []
def on_done(fut):
    cb_log.append(fut.result())
f_cb.add_done_callback(on_done)
f_cb.set_result(99)
print("fut_cb", cb_log)

f_cancel = concurrent.futures.Future()
print("fut_cancel", f_cancel.cancel(), f_cancel.cancelled(), f_cancel.done())

# 9. Thread exception propagation in Future
def boom():
    raise ValueError("kaboom")

with ThreadPoolExecutor(1) as ex:
    fb = ex.submit(boom)
    try:
        fb.result()
        print("ERR: boom should raise")
    except ValueError:
        print("fut_exc_propagated", True)
