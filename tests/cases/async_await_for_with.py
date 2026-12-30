def run_coro(coro, replies=None):
    sent = None
    yielded = []
    i = 0
    while True:
        try:
            item = coro.send(sent)
        except StopIteration as e:
            return (e.value, yielded)
        yielded.append(item)
        if replies is not None and i < len(replies):
            sent = replies[i]
        else:
            sent = None
        i += 1


# 1. Custom __await__ awaitable
class Delay:
    def __init__(self, tag, value):
        self.tag = tag
        self.value = value

    def __await__(self):
        got = yield ("delay", self.tag)
        return self.value if got is None else got


async def use_custom_await():
    a = await Delay("a", 10)
    b = await Delay("b", 20)
    c = await inner_coro(a + b)
    return c


async def inner_coro(n):
    x = await Delay("inner", n)
    return x + 5


print(run_coro(use_custom_await()))
print(run_coro(use_custom_await(), [3, 4, 100]))


# 2. async for over custom async iterator (normal, else, break, continue, error)
class AsyncCounter:
    def __init__(self, n, fail_at=-1):
        self.i = 0
        self.n = n
        self.fail_at = fail_at

    def __aiter__(self):
        return self

    async def __anext__(self):
        if self.i == self.fail_at:
            raise ValueError("boom")
        if self.i >= self.n:
            raise StopAsyncIteration
        v = await Delay("step", self.i)
        self.i += 1
        return v


async def test_async_for_else():
    items = []
    completed = False
    async for x in AsyncCounter(4):
        if x == 1:
            continue
        items.append(x)
    else:
        completed = True
    return (items, completed)


async def test_async_for_break():
    items = []
    completed = False
    async for x in AsyncCounter(5):
        if x == 3:
            break
        items.append(x)
    else:
        completed = True
    return (items, completed)


async def test_async_for_error():
    items = []
    caught = ""
    try:
        async for x in AsyncCounter(5, fail_at=2):
            items.append(x)
    except ValueError as e:
        caught = str(e)
    return (items, caught)


print(run_coro(test_async_for_else()))
print(run_coro(test_async_for_break()))
print(run_coro(test_async_for_error()))


# 3. async with: normal exit, suppressed error, propagated error, early return
class AsyncCM:
    def __init__(self, name, suppress, log):
        self.name = name
        self.suppress = suppress
        self.log = log

    async def __aenter__(self):
        await Delay("enter", self.name)
        self.log.append("enter:" + self.name)
        return self.name + "_res"

    async def __aexit__(self, exc_type, exc, tb):
        await Delay("exit", self.name)
        kind = "none" if exc is None else "exc"
        self.log.append("exit:" + self.name + ":" + kind)
        return self.suppress


async def test_async_with_normal():
    log = []
    async with AsyncCM("n", False, log) as r:
        log.append("body:" + r)
    return log


async def test_async_with_suppress():
    log = []
    async with AsyncCM("s", True, log) as r:
        log.append("body:" + r)
        raise RuntimeError("swallowed")
    log.append("after")
    return log


async def test_async_with_propagate():
    log = []
    caught = ""
    try:
        async with AsyncCM("p", False, log) as r:
            log.append("body:" + r)
            raise RuntimeError("propagated")
    except RuntimeError as e:
        caught = str(e)
    return (log, caught)


async def test_async_with_early_return():
    log = []
    async with AsyncCM("r", False, log) as r:
        log.append("body:" + r)
        return log


print(run_coro(test_async_with_normal()))
print(run_coro(test_async_with_suppress()))
print(run_coro(test_async_with_propagate()))
print(run_coro(test_async_with_early_return()))


# 4. Combined: async with + async for + await
async def test_combined():
    log = []
    total = 0
    async with AsyncCM("c", False, log) as r:
        log.append("with:" + r)
        async for x in AsyncCounter(3):
            total += x
    return (total, log)


print(run_coro(test_combined()))
