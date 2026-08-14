# Features that each hold ids somewhere the collector could not previously
# read, exercised at a module-level loop so a safepoint actually runs.
#
# `os.environ` is a dict in a module-internal global, and an argparser keeps its
# argument names in a compile-time registry. Both used to take the whole program
# out of collection; the env dict is a root now, and the argparser's names are
# interned constants (already permanently live), so a loop that uses either is
# collected without freeing what it still names. Run under `PYIB_GC_STRESS=1`
# the collector runs at every one of these safepoints.

import os
from argparse import ArgumentParser

# The env dict survives collection while a loop keeps reading it. HOME is
# machine-dependent, so this compares rather than printing its value.
home = os.environ["HOME"]
total = 0
for i in range(6):
    total = total + len(home)
print(total == 6 * len(home))

# A parser built and torn down each iteration: its argument names are string
# constants, so they must never be swept out from under a later use.
for i in range(6):
    parser = ArgumentParser()
    parser.add_argument("--count")
print("ok")
