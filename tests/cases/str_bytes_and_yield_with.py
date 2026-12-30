class Guard:
    def __init__(self, log):
        self.log = log

    def __enter__(self):
        self.log.append("enter")
        return self

    def __exit__(self, exc_type, exc, tb):
        self.log.append("exit")
        return False


def gen_with(log):
    with Guard(log):
        yield 1
        yield 2


log = []
print(list(gen_with(log)), log)
print(str(b"hello", "utf-8"))
