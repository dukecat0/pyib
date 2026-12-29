# Wave 4 Slice 1: core coroutine state machines (async def, await, .send())

def run_coro(coro):
    try:
        while True:
            coro.send(None)
    except StopIteration as e:
        return e.value

# 1. Basic async def returning a value
async def simple(x):
    return x * 2 + 1

print("simple", run_coro(simple(20)))

# 2. Nested async def / await chain (3 levels deep)
async def leaf(n):
    return n + 10

async def middle(a, b):
    x = await leaf(a)
    y = await leaf(b)
    return x + y

async def top(a, b):
    m = await middle(a, b)
    return m * 3

print("nested", run_coro(top(2, 5)))

# 3. Locals and loops surviving across multiple awaits
async def sum_async(n):
    total = 0
    for i in range(n):
        v = await leaf(i)
        total += v
    return total

print("loop_await", run_coro(sum_async(5)))

# 4. Closures capturing enclosing scope inside async def
def make_adder(offset):
    async def add(x):
        base = await leaf(x)
        return base + offset
    return add

adder = make_adder(100)
print("closure", run_coro(adder(7)))

# 5. Bidirectional send on a generator and nested coroutine await
def ping_pong(start):
    x = yield start
    y = yield x + 1
    return y * 10

g = ping_pong(1)
v1 = g.send(None)
v2 = g.send(10)
try:
    g.send(3)
    print("ERR: expected StopIteration")
except StopIteration as e:
    print("ping_pong", v1, v2, e.value)

async def inner_pair(a, b):
    return await leaf(a) + await leaf(b)

async def outer_pair(a, b):
    return await inner_pair(a, b) * 2

print("outer_pair", run_coro(outer_pair(3, 4)))

# 6. try / except inside async def
async def may_fail(flag):
    try:
        if flag:
            raise ValueError("boom")
        return await leaf(4)
    except ValueError as e:
        return "caught:" + str(e)

print("try_ok", run_coro(may_fail(False)))
print("try_err", run_coro(may_fail(True)))
