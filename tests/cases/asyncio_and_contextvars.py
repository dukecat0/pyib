import asyncio
import contextvars
import os


# 1. contextvars basics, Token, reset, copy_context().run()
var_default = contextvars.ContextVar("var_default", default="base")
var_nodefault = contextvars.ContextVar("var_nodefault")

print("default:", var_default.name, var_default.get())

missing_caught = False
try:
    var_nodefault.get()
except LookupError:
    missing_caught = True
print("lookup_error:", missing_caught)
print("get_fallback:", var_nodefault.get("fb"))

tok = var_default.set("override")
print("set:", var_default.get(), tok.old_value is contextvars.Token.MISSING, tok.var is var_default)

tok2 = var_nodefault.set(99)
print("nodefault_set:", var_nodefault.get(), tok2.old_value is contextvars.Token.MISSING)

def inside_ctx(v):
    old = var_default.get()
    var_default.set(v)
    return (old, var_default.get())

ctx = contextvars.copy_context()
print("ctx_run:", ctx.run(inside_ctx, "isolated"))
print("after_ctx_run:", var_default.get(), ctx.get(var_default))

var_default.reset(tok)
var_nodefault.reset(tok2)
print("after_reset:", var_default.get(), var_nodefault.get("gone"))

reused_caught = False
try:
    var_default.reset(tok)
except RuntimeError:
    reused_caught = True
print("token_reused:", reused_caught)


# 2. asyncio.run, sleep(0), sleep(>0), create_task interleaving
async def worker(name, log, steps):
    i = 0
    while i < steps:
        log.append(name + ":" + str(i))
        await asyncio.sleep(0)
        i += 1
    return name + "_done"


async def test_interleave():
    log = []
    t1 = asyncio.create_task(worker("A", log, 2))
    t2 = asyncio.create_task(worker("B", log, 2))
    r1 = await t1
    r2 = await t2
    slept = await asyncio.sleep(0.01, "woke")
    return (r1, r2, slept, log)


print("interleave:", asyncio.run(test_interleave()))


# 3. asyncio.gather (order preservation & return_exceptions)
async def delayed_val(delay, val):
    await asyncio.sleep(delay)
    return val


async def fail_val(msg):
    await asyncio.sleep(0)
    raise ValueError(msg)


async def test_gather():
    res = await asyncio.gather(
        delayed_val(0.02, "slow"),
        delayed_val(0.0, "fast"),
        delayed_val(0.01, "mid"),
    )
    mixed = await asyncio.gather(
        delayed_val(0.0, 10),
        fail_val("err1"),
        delayed_val(0.0, 20),
        return_exceptions=True,
    )
    return (res, mixed[0], isinstance(mixed[1], ValueError), str(mixed[1]), mixed[2])


print("gather:", asyncio.run(test_gather()))


# 4. Future manual completion, InvalidStateError, done callback
async def test_future():
    loop = asyncio.get_running_loop()
    fut = loop.create_future()
    seen = []

    def on_done(f):
        seen.append(f.result())

    def set_res(f, v):
        f.set_result(v)

    fut.add_done_callback(on_done)
    loop.call_soon(set_res, fut, 42)
    val = await fut

    invalid = False
    try:
        fut.set_result(99)
    except asyncio.InvalidStateError:
        invalid = True
    return (val, seen, invalid)


print("future:", asyncio.run(test_future()))


# 5. Task cancellation and wait_for (pass + TimeoutError)
async def long_sleep():
    await asyncio.sleep(5.0)
    return "never"


async def test_cancel_and_timeout():
    t = asyncio.create_task(long_sleep())
    await asyncio.sleep(0)
    cancelled = t.cancel()
    await asyncio.sleep(0)
    fast = await asyncio.wait_for(delayed_val(0.0, "ok"), 1.0)
    return (cancelled, t.cancelled(), fast)


timed_out = False
try:
    asyncio.run(asyncio.wait_for(long_sleep(), 0.01))
except TimeoutError:
    timed_out = True
print("cancel_timeout:", asyncio.run(test_cancel_and_timeout()), timed_out)


# 6. Event, Lock (async with), Queue
async def test_sync_primitives():
    ev = asyncio.Event()
    lock = asyncio.Lock()
    q = asyncio.Queue(maxsize=2)
    order = []

    async def waiter():
        await ev.wait()
        async with lock:
            order.append("waiter")
            await q.put("item2")

    async def setter():
        async with lock:
            order.append("setter")
            await q.put("item1")
            ev.set()

    t1 = asyncio.create_task(waiter())
    t2 = asyncio.create_task(setter())
    a = await q.get()
    b = await q.get()
    await t1
    await t2
    return (order, a, b, q.empty())


print("primitives:", asyncio.run(test_sync_primitives()))


# 7. contextvars isolation across asyncio tasks
req_id = contextvars.ContextVar("req_id", default="none")


async def tag_task(val):
    req_id.set(val)
    await asyncio.sleep(0)
    return req_id.get()


async def test_ctx_isolation():
    res = await asyncio.gather(tag_task("t1"), tag_task("t2"), tag_task("t3"))
    return (res, req_id.get())


print("ctx_isolation:", asyncio.run(test_ctx_isolation()))


# 8. Event loop add_reader / remove_reader on POSIX pipe
async def test_pipe_io():
    r_fd, w_fd = os.pipe()
    loop = asyncio.get_running_loop()
    fut = loop.create_future()

    def on_readable():
        data = os.read(r_fd, 16)
        loop.remove_reader(r_fd)
        fut.set_result(data)

    loop.add_reader(r_fd, on_readable)
    os.write(w_fd, b"ping")
    got = await fut
    os.close(r_fd)
    os.close(w_fd)
    return got


print("pipe_io:", asyncio.run(test_pipe_io()))
