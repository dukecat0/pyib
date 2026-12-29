import asyncio


# 1. gen.throw() caught and yields recovery value
def gen_recover_yield():
    try:
        yield "first"
        yield "unreachable"
    except ValueError as e:
        yield "caught:" + str(e)
    return "done"


g1 = gen_recover_yield()
print("g1_1:", next(g1))
print("g1_2:", g1.throw(ValueError("bad")))
try:
    next(g1)
except StopIteration as e:
    print("g1_end:", e.value)


# 2. gen.throw() caught and returns value via StopIteration
def gen_recover_return():
    try:
        yield 1
    except KeyError:
        return 99
    return 0


g2 = gen_recover_return()
print("g2_1:", next(g2))
try:
    g2.throw(KeyError("k"))
except StopIteration as e:
    print("g2_end:", e.value)


# 3. gen.throw() uncaught runs finally cleanup
fin_log = []


def gen_finally_prop():
    try:
        yield "a"
    finally:
        fin_log.append("finally_throw")


g3 = gen_finally_prop()
print("g3_1:", next(g3))
try:
    g3.throw(RuntimeError("boom"))
except RuntimeError as e:
    print("g3_err:", str(e), fin_log)


# 4. gen.close() runs finally cleanup & context manager __exit__
close_log = []


class SyncCM:
    def __enter__(self):
        close_log.append("enter")
        return self

    def __exit__(self, exc_type, exc, tb):
        close_log.append("exit:" + str(exc_type is not None))
        return False


def gen_close_cleanup():
    with SyncCM():
        try:
            yield "open"
        finally:
            close_log.append("finally_close")


g4 = gen_close_cleanup()
print("g4_1:", next(g4))
g4.close()
g4.close()
print("g4_log:", close_log)


# 5. gen.close() raises RuntimeError if generator ignores GeneratorExit
def gen_ignore_exit():
    try:
        yield 1
    except GeneratorExit:
        yield 2


g5 = gen_ignore_exit()
print("g5_1:", next(g5))
ignored_err = False
try:
    g5.close()
except RuntimeError:
    ignored_err = True
print("g5_ignored:", ignored_err)


# 6. gen.close() on never-started generator
never_log = []


def gen_never():
    never_log.append("ran")
    yield 1


g6 = gen_never()
g6.close()
print("g6_never:", never_log)


# 7. asyncio in-coroutine try/except for wait_for TimeoutError, failing Future, and CancelledError
async def long_sleep():
    await asyncio.sleep(5.0)
    return "never"


async def fail_coro():
    await asyncio.sleep(0)
    raise ValueError("async_boom")


async def cancellable_worker(log):
    try:
        log.append("start")
        await asyncio.sleep(5.0)
        log.append("unreachable")
    except asyncio.CancelledError:
        log.append("cancelled")
        raise
    finally:
        log.append("finally")


async def test_async_exceptions():
    # wait_for TimeoutError caught inside async def
    timed_out = False
    try:
        await asyncio.wait_for(long_sleep(), 0.01)
    except TimeoutError:
        timed_out = True

    # Failing child task caught inside async def
    child_err = ""
    try:
        await asyncio.create_task(fail_coro())
    except ValueError as e:
        child_err = str(e)

    # CancelledError + finally inside async def
    cancel_log = []
    t = asyncio.create_task(cancellable_worker(cancel_log))
    await asyncio.sleep(0)
    t.cancel()
    await asyncio.sleep(0)
    return (timed_out, child_err, t.cancelled(), cancel_log)


print("async_exc:", asyncio.run(test_async_exceptions()))
