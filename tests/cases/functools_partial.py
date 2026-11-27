"""functools.partial over a function (bound positionally and by keyword,
with a later keyword overriding a bound one) and over a bound method."""
import functools
from functools import partial


def power(base, exp=2, scale=1):
    return scale * base ** exp


class Tokenizer:
    def __init__(self, lower):
        self.lower = lower

    def encode(self, text, max_length=None, prefix=""):
        out = prefix + (text.lower() if self.lower else text)
        return out[:max_length] if max_length else out


square = partial(power, exp=2)
cube = functools.partial(power, exp=3)
two_to = partial(power, 2)
print(square(5), cube(2), two_to(10), two_to(3, scale=3), cube(2, exp=4))
tok = Tokenizer(True)
enc = partial(tok.encode, max_length=4)
short = partial(tok.encode, prefix=">")
print([enc(w) for w in ["HELLO", "Hi"]], short("AB"), short("CD", prefix="#"))
handlers = {name: partial(power, exp=n) for name, n in [("sq", 2), ("cu", 3)]}
print({k: f(3) for k, f in handlers.items()})
