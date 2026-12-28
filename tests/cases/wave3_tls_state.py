import threading
import time

# 1. Per-thread exception isolation: one thread raises/catches while another sleeps mid-except
results = {}
lk = threading.Lock()
ev1 = threading.Event()
ev2 = threading.Event()

def exc_worker_a():
    try:
        raise ValueError("from_a")
    except ValueError as e:
        ev1.set()
        ev2.wait(2.0)
        try:
            raise
        except ValueError as e2:
            with lk:
                results["a"] = str(e2)

def exc_worker_b():
    ev1.wait(2.0)
    try:
        raise RuntimeError("from_b")
    except RuntimeError as e:
        with lk:
            results["b"] = str(e)
    ev2.set()

ta = threading.Thread(target=exc_worker_a)
tb = threading.Thread(target=exc_worker_b)
ta.start()
tb.start()
ta.join()
tb.join()
print("exc_isolation", results["a"], results["b"])

# 2. Per-thread closure + generator isolation
def make_counter(start, step):
    def gen(n):
        cur = start
        for _ in range(n):
            yield cur
            cur += step
    return gen

gen_out = {}
def gen_worker(name, start, step):
    fn = make_counter(start, step)
    vals = []
    for x in fn(4):
        vals.append(x)
        time.sleep(0.005)
    with lk:
        gen_out[name] = vals

tg1 = threading.Thread(target=gen_worker, args=("g1", 10, 2))
tg2 = threading.Thread(target=gen_worker, args=("g2", 100, 5))
tg1.start()
tg2.start()
tg1.join()
tg2.join()
print("gen_isolation", gen_out["g1"], gen_out["g2"])

# 3. Per-thread region rollback + GC allocation stress
region_out = {}
def alloc_worker(name, n):
    total = 0
    for i in range(n):
        tmp = [i, i + 1, i + 2, i + 3]
        d = {"k": name + str(i), "v": tmp[2]}
        total += d["v"]
    with lk:
        region_out[name] = total

tw1 = threading.Thread(target=alloc_worker, args=("r1", 250))
tw2 = threading.Thread(target=alloc_worker, args=("r2", 250))
tw3 = threading.Thread(target=alloc_worker, args=("r3", 250))
tw1.start()
tw2.start()
tw3.start()
tw1.join()
tw2.join()
tw3.join()
print("region_stress", region_out["r1"], region_out["r2"], region_out["r3"])
