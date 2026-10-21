# A library module of the shape every real one has: it imports more than any
# single caller needs, and carries code paths pyib cannot lower.
#
# None of that stops the parts a caller *does* use from compiling. What pyib
# cannot build becomes a body that reports and exits if it is ever reached, so
# the failure is loud rather than silent -- and never reached at all here.

# pyib has no `configparser`, so this binds nothing. Only reading the name
# fails, which is why a module-level import of it is survivable.
from configparser import ConfigParser

import sys

print("init helper on", sys.platform)


def double(n):
    return n * 2


def parse(text):
    # Reading `ConfigParser` is the point of failure, not the import above.
    parser = ConfigParser()
    return parser.read_string(text)


def counted(limit):
    # A generator. pyib cannot lower one, so this whole function becomes a
    # stub; nothing below calls it.
    for value in range(limit):
        yield value


def describe(values):
    # `with` is unsupported too, and again only this function pays for it.
    with open("/dev/null") as stream:
        return stream.read() + str(values)
