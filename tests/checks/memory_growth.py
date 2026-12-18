#!/usr/bin/env python3
"""How much memory a compiled program keeps per allocation it drops.

A loop that allocates and drops one value per iteration should not grow with the
iteration count. This measures the *slope* -- bytes of peak RSS per iteration --
rather than a peak, because the slope is what "grows forever" means and it is
what DESIGN.md#memory's layers take to zero.

`CEILINGS_WITH_REGIONS` is the only ceiling table. The emitter is gone, so there
is no second path to hold to a looser ceiling; the old emitter figures are kept
in a comment below as the "nothing is reclaimed" baseline, which is the only
record of them once the path no longer exists.

Measuring a slope rather than a peak also makes the number stable enough to
assert on. The base RSS of a compiled binary depends on the libc, the loader and
the kernel; the difference between two runs of the *same* binary at different
iteration counts cancels all of it, and what is left is driven by an exact
allocation count.

The ceilings below are today's behaviour plus headroom, so this is a ratchet: it
fails if a change makes the leak worse, and the ceilings come down as DESIGN.md#memory's
layers land. `control` is the harness's own teeth -- a loop allocating nothing
must measure flat, and if it does not, the measurement is broken rather than the
compiler.

Run directly; `run_compare.py` runs it after the fuzz harnesses.
"""
from __future__ import annotations

import os
import subprocess
import sys
from pathlib import Path

# Iteration counts to measure at. Six points rather than three so the slope can
# settle: a per-allocation leak is a straight line, but the id tables double, so
# the truth is a staircase and where a handful of points land on it moves the
# slope. The figure only settles past ~800k, which is why the lower four points
# exist to show convergence rather than to drive the ceiling.
COUNTS = (50_000, 100_000, 200_000, 400_000, 800_000, 1_600_000)

# name -> loop body
#
# Each body allocates exactly one value per iteration and drops it. The
# accumulator is what stops the allocation being dead code: its result is
# printed, so the value has to be built.
#
# The ceilings that once accompanied these are gone with the emitter. The
# "nothing is reclaimed" baseline they were measured against -- 49.8 / 152.3 /
# 443.5 B/iter for string / list / dict, ceilings ~65 / ~190 / ~550 with ~25%
# headroom -- is the only record of the emitter path. DESIGN.md's table reports
# ~104 for a string and ~149 for a list: the list agrees, and the string
# differs because `str(i)` builds a 1-6 byte buffer where that measurement
# built a longer one. A dict cost the most by far because it allocates nine
# parallel columns, sized for eight entries and sixteen hash slots, to hold one
# key.
SHAPES: dict[str, str] = {
    # A loop that allocates nothing. Not a leak measurement -- a check that the
    # measurement itself reads zero when there is nothing to find.
    "control": "    t = i * 2\n    total = total + t\n",
    "string": "    s = str(i)\n    total = total + len(s)\n",
    "list": "    xs = [i, i + 1, i + 2]\n    total = total + len(xs)\n",
    "dict": "    d = {\"k\": i}\n    total = total + len(d)\n",
    # Raise and catch one exception per iteration.
    #
    # The exception table is the *generated module*'s, so no region reaches
    # it and the collector's sweep is the only thing that hands a row back.
    # Before it had a free list this was 33 B/iter and linear -- 58MB at
    # 1.6M iterations -- because `pyib_next_exc_id` was every exception the
    # program had ever raised. Module level is the only place it can be
    # measured flat: a loop inside a function reaches no safepoint, so
    # nothing collects and the same shape still grows there (DESIGN.md#memory,
    # *Known limits*).
    "exception": "    try:\n        raise ValueError(\"bad\")\n    except ValueError:\n        total = total + 1\n",
}

# The same list allocation, inside a function instead of at module level.
#
# Not a duplicate: the escape analysis (DESIGN.md#memory stage 2) says these two are
# different problems. At module level every binding is a *global*, so `xs = [..]`
# stores into a slot that outlives the loop and no region can roll it back --
# reclaiming it needs the collector. In a function `xs` is a local, the value
# dies with the iteration, and rollback alone is enough. Both leak identically
# today; when regions land this one should go to zero and the module-level `list`
# above should not move, and a harness that could not tell them apart would
# report that as regions having done nothing.
FUNCTION_SCOPED = (
    "def work(n):\n"
    "    total = 0\n"
    "    for i in range(n):\n"
    "        xs = [i, i + 1, i + 2]\n"
    "        total = total + len(xs)\n"
    "    return total\n"
    "\n"
    "print(work({count}))\n"
)
# A loop calling a helper that allocates. The shape *frame* regions reclaim:
# `xs` dies when `build` returns, so the region frees it once per call rather
# than once per program -- where `list_in_fn` above allocates inside a loop that
# never returns until the work is done, and so needs loop regions instead.
#
# It is also the ordinary shape of real code: platformdirs is 85% function-scoped
# allocations, and this is what they look like.
CALL_SCOPED = (
    "def build(i):\n"
    "    xs = [i, i + 1, i + 2]\n"
    "    return len(xs)\n"
    "\n"
    "total = 0\n"
    "for i in range({count}):\n"
    "    total = total + build(i)\n"
    "print(total)\n"
)
# The same, allocating strings: an f-string per iteration inside a function.
# Every `str()`, f-string and concatenation goes through the string table, so
# this is the shape most real code allocates in.
STRING_SCOPED = (
    "def label(i):\n"
    "    s = f\"item {i}\"\n"
    "    return len(s)\n"
    "\n"
    "total = 0\n"
    "for i in range({count}):\n"
    "    total = total + label(i)\n"
    "print(total)\n"
)
# An instance per iteration, built and dropped inside a helper.
#
# An instance is two things: a row in the object table -- its class and the id
# of its storage -- and that storage, `count` values and `count` tags in the
# runtime's slots table. Only the second is reclaimable, for the same reason a
# list's table row is not: ids are monotonic until stage 4 reuses them.
#
# `total()` is what makes this shape worth measuring rather than a repeat of
# `list_in_call`. Calling a method on an instance is the ordinary thing to do
# with one, and whether the region may still free it depends on a whole-program
# question -- does any method of that name keep `self` -- that no other shape
# here asks. A conservative answer to it reads as this shape not moving.
#
# One attribute is a string on purpose. An instance of two numbers is pure data
# with a paired allocation and free around it, and LLVM deletes the whole
# construction the way it deletes `list_in_call`'s list -- which is a real win
# and a useless measurement, since what is left measures nothing. A buffer built
# by rendering a number into it cannot be folded away, so what this reports is
# the residue rather than the absence of the program.
OBJECT_SCOPED = (
    "class Point:\n"
    "    def __init__(self, x, y):\n"
    "        self.name = f\"p{x}\"\n"
    "        self.y = y\n"
    "\n"
    "    def total(self):\n"
    "        return len(self.name) + self.y\n"
    "\n"
    "def make(i):\n"
    "    p = Point(i, i + 1)\n"
    "    return p.total()\n"
    "\n"
    "total = 0\n"
    "for i in range({count}):\n"
    "    total = total + make(i)\n"
    "print(total)\n"
)
# A generator built, driven to exhaustion and dropped, once per iteration.
#
# The shape that made Task 9 measurable: a generator's frame is two heap buffers
# the *generated module* owns, so no region and no runtime free list ever saw
# one, and ids came from a counter that only went up. That is a leak no other
# shape here can find -- every one of them allocates through the runtime -- and
# it ran at ~124 B/iter, 26.0MB at 200k generators against CPython's flat 10.3MB
# and 99.6MB at 800k.
#
# What flattens it is the generator table's own free list: a generator that runs
# off the end has its frame freed and its row recycled at the step that finished
# it. So this measures reclamation on exhaustion specifically, and a generator
# abandoned mid-iteration -- `break` out of the loop driving it -- is still the
# collector's to reclaim and is deliberately not this shape.
#
# `while` rather than `for i in range(...)`: the outer loop has to be the plain
# one so the only iterator in the program is the generator being measured.
GENERATOR_SCOPED = (
    "def counter(n):\n"
    "    i = 0\n"
    "    while i < n:\n"
    "        yield i\n"
    "        i = i + 1\n"
    "\n"
    "total = 0\n"
    "k = 0\n"
    "while k < {count}:\n"
    "    for v in counter(3):\n"
    "        total = total + v\n"
    "    k = k + 1\n"
    "print(total)\n"
)
# The other generator shape: one abandoned part-way, every iteration.
#
# `break` leaves the generator suspended forever, so it never reaches the step
# that frees its frame and recycles its row -- the free list cannot help here,
# and this is the shape that measured 27.7MB at 200k and 106.3MB at 800k while
# the collector could see generator frames but not sweep them. It is the
# collector's now: a generator is marked through its id, and a row nothing
# marks is released the same way the finishing step releases one.
#
# It is also the one shape here whose *trigger* is the point. A generator frame
# is malloc'd by emitted code rather than by a runtime function, so nothing was
# counting it against the collection threshold; with a sweep in place and
# nothing to fire it, this measured exactly what it did before. `emit_make_
# generator` bumps `pyib_gc_allocated` for that reason.
ABANDONED_GENERATOR = (
    "def counter(n):\n"
    "    i = 0\n"
    "    while i < n:\n"
    "        yield i\n"
    "        i = i + 1\n"
    "\n"
    "total = 0\n"
    "k = 0\n"
    "while k < {count}:\n"
    "    for v in counter(10):\n"
    "        total = total + v\n"
    "        break\n"
    "    k = k + 1\n"
    "print(total)\n"
)
# Five shapes whose loop is *inside a function*, so no safepoint runs and the
# collector never sees them: whatever a region does not take, nothing does. That
# is what makes this group the sharp instrument -- the module-level version of
# any of them measures a few bytes an iteration whatever happens, because
# collection is triggered by allocation volume and a bounded amount of garbage
# is always in flight. Here the honest answer is 0.0 or it is a leak.
#
# Every one of them measured between 25 and 205 B/iter and grew without bound
# until the work DESIGN.md#memory records under *Untracked intermediates*. They are
# here because a ratchet only holds what it measures, and four of the five are
# the allocation no site names: one made inside a single instruction, with no
# ValueId for the escape analysis to reach and so no site for a region to track.

# `{i, i + 1, i + 2}`. A set literal is built through a list -- the members go
# into one and `pyib_set_from_list` copies them out -- and that list was the
# allocation nothing could name. 124 B/iter.
SET_IN_FN = (
    "def work(n):\n"
    "    total = 0\n"
    "    for i in range(n):\n"
    "        s = {i, i + 1, i + 2}\n"
    "        total = total + len(s)\n"
    "    return total\n"
    "\n"
    "print(work({count}))\n"
)
# `f"a{i}b"`. Three parts and two concatenations, of which only the second is
# the instruction's result; the first was the same unnamed intermediate, 36
# B/iter. Worth its own row beside `string_in_call` because it is the shape most
# real code allocates in.
FSTRING_IN_FN = (
    "def work(n):\n"
    "    total = 0\n"
    "    for i in range(n):\n"
    "        s = f\"a{i}b\"\n"
    "        total = total + len(s)\n"
    "    return total\n"
    "\n"
    "print(work({count}))\n"
)
# `base[1:]`. Not an intermediate at all: the escape analysis had always called
# a slice an allocation site, and codegen never handed the result to the region
# -- a verdict nothing acted on, which measures exactly like no analysis. 125
# B/iter.
SLICE_IN_FN = (
    "base = [1, 2, 3, 4]\n"
    "\n"
    "def work(n):\n"
    "    total = 0\n"
    "    for i in range(n):\n"
    "        xs = base[1:]\n"
    "        total = total + len(xs)\n"
    "    return total\n"
    "\n"
    "print(work({count}))\n"
)
# `range(3)` as a value. The range table was grow-only by design, on the
# argument that a row owns no memory so there is nothing to reclaim; the row
# itself is 24 bytes, and a program evaluating `range()` in a loop kept every
# one of them. 25 B/iter. `for x in range(n)` allocates no row and is not this
# shape.
RANGE_IN_FN = (
    "def work(n):\n"
    "    total = 0\n"
    "    for i in range(n):\n"
    "        r = range(3)\n"
    "        total = total + len(r)\n"
    "    return total\n"
    "\n"
    "print(work({count}))\n"
)
# `",".join([...])`. The list is built in the frame and handed to a method, and
# a method's arguments were treated as escaping whatever the receiver -- so the
# list and every string in it leaked, 161 B/iter. A `str` receiver is immutable,
# which is the proof its methods keep nothing: there is no `s.append(x)`.
JOIN_IN_FN = (
    "def work(n):\n"
    "    total = 0\n"
    "    for i in range(n):\n"
    "        s = \",\".join([\"a\", str(i)])\n"
    "        total = total + len(s)\n"
    "    return total\n"
    "\n"
    "print(work({count}))\n"
)

# A call result in a loop inside a function, where neither side of the call
# tracks it unless the callee is known to return fresh -- the one case the
# escape analysis has an interprocedural answer for. See DESIGN.md#memory, *The open
# leaks* #3.
CALL_RESULT_IN_FN = (
    "def build(i):\n"
    "    return [i, i + 1, i + 2]\n"
    "\n"
    "def work(n):\n"
    "    i = 0\n"
    "    while i < n:\n"
    "        xs = build(i)\n"
    "        i = i + 1\n"
    "    return 0\n"
    "\n"
    "work({count})\n"
)

# A string built from an element of a list that arrived as a *parameter*. The
# leak was not in the concatenation but in what the compiler knew about it: a
# parameter's element type stopped at the call boundary, so `names[i]` was
# unknown, so `names[i] + ":"` had no result type -- and an allocation site is
# named by that type. The escape analysis never saw an allocation, so no region
# ever freed one: 80 B/iter, 130MB at 1.6M iterations.
#
# The list is built by `append` and handed over by a `return`, which is the
# shape that needs both halves of the interprocedural element type -- what a
# function returns and what a parameter receives.
ELEMENT_PARAM_IN_FN = (
    "def build(count):\n"
    "    names = []\n"
    "    for i in range(count):\n"
    "        names.append(\"cat\" + str(i))\n"
    "    return names\n"
    "\n"
    "def work(names, n):\n"
    "    total = 0\n"
    "    for i in range(n):\n"
    "        s = names[i % 8] + \":\" + str(i % 500)\n"
    "        total = total + len(s)\n"
    "    return total\n"
    "\n"
    "print(work(build(8), {count}))\n"
)

# `text.split(":")`, whose pieces the *runtime* allocates inside the call. The
# list was always freed and its contents never were: an element is ordinarily
# owned by the site that made it, and these have no site in the IR at all --
# DESIGN.md#memory's second open leak, 80 B/iter and the largest in the corpus until
# `escape::deep_owned` proved the pieces die with the list.
#
# Both spellings, because they read the pieces through different instructions
# and the proof has to reach both: subscripts, and the `for` that binds each
# piece in turn.
SPLIT_IN_FN = (
    "def work(n):\n"
    "    total = 0\n"
    "    for i in range(n):\n"
    "        parts = (\"a\" + str(i) + \":bb:ccc\").split(\":\")\n"
    "        total = total + len(parts[0]) + len(parts[1])\n"
    "    return total\n"
    "\n"
    "print(work({count}))\n"
)
SPLIT_ITER_IN_FN = (
    "def work(n):\n"
    "    total = 0\n"
    "    for i in range(n):\n"
    "        for piece in (\"a\" + str(i) + \",bb,ccc\").split(\",\"):\n"
    "            total = total + len(piece)\n"
    "    return total\n"
    "\n"
    "print(work({count}))\n"
)

# `try: raise ... except ... as e:` in a loop *inside a function*, where no
# safepoint runs. The exception table recycles, but only the collector handed a
# row back, so this grew by 152 B an iteration without bound -- DESIGN.md#memory's
# first open leak, and the one a region could never reach, since the instance
# leaves the frame that built it through the unwind.
#
# Two spellings, because the proof has to reach both: one that binds the
# instance to a name and one that does not, and the bound one is the shape
# whose local the handler has to be seen clearing.
EXCEPTION_IN_FN = (
    "def work(n):\n"
    "    total = 0\n"
    "    for i in range(n):\n"
    "        try:\n"
    "            raise ValueError(\"boom\")\n"
    "        except ValueError as e:\n"
    "            total = total + len(str(e))\n"
    "    return total\n"
    "\n"
    "print(work({count}))\n"
)
# Raised in another frame, which is where most exceptions come from and the
# case with no site in the catching function at all.
EXCEPTION_FROM_CALLEE_IN_FN = (
    "def boom():\n"
    "    raise ValueError(\"boom\")\n"
    "\n"
    "def work(n):\n"
    "    total = 0\n"
    "    for i in range(n):\n"
    "        try:\n"
    "            boom()\n"
    "        except ValueError:\n"
    "            total = total + 1\n"
    "    return total\n"
    "\n"
    "print(work({count}))\n"
)

# A widget created and destroyed in a loop, which is a GUI's most ordinary
# pattern and was DESIGN.md#memory's last open leak: ~605 B a widget, with `.destroy()`
# called. Every Tk command in `runtime/tcl.c` was built as a `Tcl_Obj` list and
# handed to `Tcl_EvalObjv`, and not one of them was ever released.
#
# Run with no `$DISPLAY`, which is what the harness can assume: Tk is not
# initialised, so this measures pyib's own side of a widget -- the command
# object, the path, the table row -- rather than Tcl's. That is the side pyib
# controls and the side that leaked. What Tk itself retains is recorded in
# DESIGN.md#memory against CPython's tkinter on the same machine, because a ratchet
# cannot hold another library to account.
WIDGETS_IN_LOOP = (
    "import tkinter as tk\n"
    "\n"
    "root = tk.Tk()\n"
    "total = 0\n"
    "for i in range({count}):\n"
    "    w = tk.Label(root, text=\"x\")\n"
    "    total = total + 1\n"
    "    w.destroy()\n"
    "print(total)\n"
)

# Objects built by a callee in a function loop, in a function that also runs
# an `enumerate` index loop. Returned objects are not the loop region's to
# free, so the function loop's safepoint is the only thing that reclaims them.
# Any index loop in a function used to remove every safepoint in it, and the
# source frontend compiles `{ch: i for i, ch in enumerate(...)}` inline as
# one, so this leaked 216 B/iter there (331MB at 1.6M; the autograd GPT
# example peaked at 6.4GB) while the same program built from bytecode stayed
# flat. Only the loops that contain or sit inside an index loop give up their
# safepoint now. See `SOURCE_FRONTEND_SHAPES`.
OBJECTS_AFTER_ENUMERATE_IN_FN = (
    "class Node:\n"
    "    def __init__(self, prev):\n"
    "        self.prev = prev\n"
    "\n"
    "def chain(k):\n"
    "    node = None\n"
    "    for _ in range(k):\n"
    "        node = Node(node)\n"
    "    return node\n"
    "\n"
    "def work(n):\n"
    "    index = {ch: i for i, ch in enumerate(\"abc\")}\n"
    "    total = 0\n"
    "    for i in range(n):\n"
    "        if chain(3) is not None:\n"
    "            total = total + index[\"b\"]\n"
    "    return total\n"
    "\n"
    "print(work({count}))\n"
)

# Shapes whose leak only one frontend produced, compiled with that frontend.
# An executable is built from bytecode by default, which would measure the
# other one.
SOURCE_FRONTEND_SHAPES = {"objects_after_enumerate_in_fn"}

SHAPES_WHOLE_PROGRAM: dict[str, str] = {
    "retained_lists_in_fn": (
        "def work(n):\n    keep = []\n    total = 0\n"
        "    for i in range(n):\n        xs = [i, i + 1, i * 2, i ^ 7]\n"
        "        if i % 100 == 0:\n            keep.append(xs)\n"
        "            if len(keep) > 64:\n                keep = keep[1:]\n"
        "            total = total + xs[0]\n"
        "    return total + len(keep)\nprint(work({count}))\n"
    ),
    "regex_discarded": (
        "import re\ntotal = 0\nfor i in range({count}):\n"
        "    m = re.search('a' + str(i), 'a' + str(i))\n"
        "    total = total + len(m.group())\nprint(total)\n"
    ),
    "regex_retained": (
        "import re\nlive = re.search('(?P<x>a+)', 'a' + str(1))\n"
        "total = 0\nfor i in range({count}):\n"
        "    m = re.search('b' + str(i), 'b' + str(i))\n"
        "    total = total + len(m.group())\nprint(total)\nprint(live.group('x'))\n"
    ),
    # Array temporaries two calls below a function loop, where the collector
    # never runs: only the region of the function that made them can free
    # them, at its return. They were not region allocations at all, so this
    # grew by every temporary's buffer per iteration -- the shape of GPT-2's
    # prompt pass, which held every layer's temporaries until the run ended.
    "array_temps_deep": (
        "import numpy as np\n"
        "def inner(x):\n    return float(np.exp((x * 0.5) + 1.0)[0])\n"
        "def middle(x, n):\n    total = 0.0\n"
        "    for i in range(n):\n        total = total + inner(x)\n    return total\n"
        "def outer(x, n):\n    return middle(x, n)\n"
        "print(outer(np.ones(64), {count}))\n"
    ),
    "generator_in_loop": GENERATOR_SCOPED,
    "abandoned_generators": ABANDONED_GENERATOR,
    "list_in_fn": FUNCTION_SCOPED,
    "list_in_call": CALL_SCOPED,
    "string_in_call": STRING_SCOPED,
    "object_in_call": OBJECT_SCOPED,
    "dict_in_call": (
        "def tally(i):\n"
        "    d = {\"a\": i, \"b\": i + 1}\n"
        "    return len(d)\n"
        "\n"
        "total = 0\n"
        "for i in range({count}):\n"
        "    total = total + tally(i)\n"
        "print(total)\n"
    ),
    "set_in_fn": SET_IN_FN,
    "frozenset_in_fn": (
        "def work(n):\n    total = 0\n    for i in range(n):\n"
        "        f = frozenset([i])\n        f |= {i + 1}\n"
        "        total = total + len(f)\n    return total\nprint(work({count}))\n"
    ),
    "fstring_in_fn": FSTRING_IN_FN,
    "slice_in_fn": SLICE_IN_FN,
    "range_in_fn": RANGE_IN_FN,
    "join_in_fn": JOIN_IN_FN,
    "call_result_in_fn": CALL_RESULT_IN_FN,
    "element_param_in_fn": ELEMENT_PARAM_IN_FN,
    "split_in_fn": SPLIT_IN_FN,
    "split_iter_in_fn": SPLIT_ITER_IN_FN,
    "exception_in_fn": EXCEPTION_IN_FN,
    "exception_from_callee_in_fn": EXCEPTION_FROM_CALLEE_IN_FN,
    "widgets_in_loop": WIDGETS_IN_LOOP,
    "objects_after_enumerate_in_fn": OBJECTS_AFTER_ENUMERATE_IN_FN,
}

# The one ceiling table. Regions and id reuse run on every build now, and these
# are the numbers they have to hold.
#
# Two mechanisms are being held to account here and they reclaim different
# things. A *region* frees an allocation's buffers when the frame or the loop
# iteration that made it ends -- the frame region frees `list_in_call`'s list
# when the helper returns, the loop region frees `list_in_fn`'s at the top of
# the next iteration. *Reuse* hands the table row itself back, which is what the
# region could not do while ids had to stay monotonic.
#
# Measured at 50k/100k/200k/400k/800k/1.6M iterations, and the settled slope is
# the 800k -> 1.6M pair: the figure only settles past ~800k, because the id
# tables double and a three-point figure lands wherever the doublings put it --
# which is exactly what made an earlier `string` ceiling wrong (12.2 B/iter on
# three points, 0.8 settled). Each ceiling is the settled figure rounded up to a
# round number, at least 5.0; the noise on a flat shape is ~0.02 B/iter.
CEILINGS_WITH_REGIONS: dict[str, float] = {
    # Conditional retention defeats region rollback. A rooted direct function
    # loop must collect the discarded rows instead of growing per iteration.
    "retained_lists_in_fn": 5.0,
    "regex_discarded": 5.0,
    "regex_retained": 5.0,
    # The three module-level shapes are the ones the collector reaches: `xs =
    # [...]` in a module body stores into a *global*, which no region rolls
    # back, and a safepoint at the top of that loop is the only place a
    # collection can run. See runtime/collect.c.
    #
    # Settles at 0.8 B/iter (2192K@50k, 2688K@100k, 3488K@200k, 3872K@400k,
    # 5664K@800k, 6288K@1600k). Not zero -- collection is triggered by
    # allocation volume, so a bounded amount of garbage is always in flight --
    # and collecting at every safepoint (`PYIB_GC_STRESS=1`) takes it to ~0.
    "string": 5.0,
    # 4.6 B/iter (3520K@50k, 4608K@100k, 6400K@200k, 8256K@400k, 11728K@800k,
    # 15392K@1600k). 4.6 * 2 = 9.2, rounded to 10.0.
    "list": 10.0,
    # 13.5 B/iter (7504K@50k, 10512K@100k, 15072K@200k, 20384K@400k,
    # 29808K@800k, 40576K@1600k). Highest of the three for the same reason and
    # more of it: a dict is nine table columns and six buffers.
    "dict": 30.0,
    # 0.0 B/iter (2624K@200k, 2716K@800k, 2724K@1600k), against 33 B/iter and
    # 58MB at 1.6M before the exception table recycled anything. Flat rather
    # than merely bounded because an exception dies at the end of its handler,
    # so almost every row is free again by the next safepoint.
    "exception": 5.0,
    # The function-scoped shapes, which regions and reuse handle between them
    # and the collector never sees -- a loop inside a function gets no
    # safepoint. All four settle at 0.0: their RSS is flat at every count
    # (~1264K / 1264K / 1280K / 1312K). The 5.0 ceiling is a regression
    # threshold, not a cost -- a region or a free list that stopped reclaiming
    # would push one of these past it.
    "list_in_call": 5.0,
    "list_in_fn": 5.0,
    # Flat (~2.1MB at 400k) once array arithmetic, NumPy calls and element
    # reads stopped pinning their temporaries; 1.5 KB/iter -- 2.5GB at 1.6M --
    # before.
    "array_temps_deep": 5.0,
    "string_in_call": 5.0,
    "dict_in_call": 5.0,
    # 1.3 B/iter (2852K@50k, 2996K@100k, 3676K@200k, 4104K@400k, 5064K@800k,
    # 6060K@1600k), down from ~15 and a ceiling of 30.
    #
    # That 15 was the object table's row -- an `int32_t` class and a `double`
    # attrs, 12 bytes an instance that nothing ever handed back, because the
    # table was the generated module's and only emitted code could reach it.
    # It is `containers.c`'s now, with a free list threaded through the class
    # column and a generation beside it, so a reclaimed instance gives back its
    # row as well as its storage. Every table pyib has now recycles.
    #
    # Down to 5.0 with the other reclaimed shapes: the ratchet is the point of
    # this table, and a ceiling left at 30 would not notice the free list
    # breaking. What is left is the same residue the other four carry.
    "object_in_call": 5.0,
    # 0.0 B/iter (1784K@200k, 1888K@800k), against ~124 B/iter and 26.0MB /
    # 99.6MB at those two counts before the generator table had a free list.
    # The same 5.0 regression threshold as the other reclaimed shapes: a change
    # that stopped releasing an exhausted generator's frame would clear it by
    # more than an order of magnitude.
    "generator_in_loop": 5.0,
    # 0.0 B/iter (2408K@200k, 2344K@800k), against ~124 B/iter and 27.7MB /
    # 106.3MB before the collector swept the generator table. Flat, but at a
    # higher floor than `generator_in_loop`'s and for a real reason: the free
    # list hands a row back the instant a generator finishes, while this one
    # waits for a collection, so a bounded amount of garbage is always in
    # flight -- the same reason the module-level shapes above are not zero.
    "abandoned_generators": 5.0,
    # The loop-inside-a-function shapes. All measure 0.0 to within the
    # noise (~1800-1900K flat at every count), against 124 / 36 / 125 / 25 /
    # 161 / 112 B/iter before, each of which grew linearly and without bound --
    # 99MB, 30MB, 102MB, 21MB, 128MB and 357MB at 800k/3.2M iterations. The
    # ceiling is the same 5.0 regression threshold the other reclaimed shapes
    # carry: nothing here should cost anything at all, and a change that
    # stopped reclaiming one would clear it by more than an order of magnitude.
    "set_in_fn": 5.0,
    "frozenset_in_fn": 5.0,
    "fstring_in_fn": 5.0,
    "slice_in_fn": 5.0,
    "range_in_fn": 5.0,
    "join_in_fn": 5.0,
    "call_result_in_fn": 5.0,
    # 0.0 B/iter (6MB flat), against 80 B/iter and 130MB at 1.6M before the
    # element type crossed the call boundary. Unlike its neighbours this one
    # was never a missing *release* -- the region machinery was working and had
    # nothing to work on, because with no element type there was no allocation
    # site for the analysis to name. It is here because that is a second way to
    # lose a value, and a ratchet that only watched releases would not see it.
    "element_param_in_fn": 5.0,
    # 0.0 B/iter (8.6MB flat), against 80 B/iter and 130MB at 1.6M while the
    # pieces had no owner. The ceiling is the usual regression threshold, and
    # for these two it guards something sharper than a leak: the release is
    # only sound while `escape::deep_owned` refuses every shape that lets a
    # piece out, so a change that widened it would show up in
    # `tests/cases/split_ownership.py` as a wrong answer long before it showed up
    # here as a number.
    "split_in_fn": 5.0,
    "split_iter_in_fn": 5.0,
    # 0.0 B/iter (8.6MB flat), against 152 B/iter and 245MB at 1.6M while only
    # the collector could hand an exception row back. Like the two above, the
    # ceiling guards something sharper than a leak: the release is sound only
    # while `escape::handled_exceptions` refuses every shape that lets an
    # instance out, and `tests/cases/exception_kept.py` is where widening it shows up
    # as a wrong answer.
    "exception_in_fn": 5.0,
    "exception_from_callee_in_fn": 5.0,
    # 17.1 B/iter, against ~605 while every Tk command object was leaked. This
    # is a *module-level* shape, so like `dict` and `list` above it is not zero
    # and cannot be: collection is triggered by allocation volume, so a bounded
    # amount of garbage is always in flight, and `PYIB_GC_STRESS=1` takes it to
    # 0.0. The ceiling is `dict`'s for the same reason.
    #
    # Skipped entirely when this pyib was built without Tcl/Tk headers -- see
    # `tkinter_available`, which asks the compiler rather than the machine.
    "widgets_in_loop": 30.0,
    # 0.0 B/iter with the source frontend, against 216 B/iter while any index
    # loop removed every safepoint in its function.
    "objects_after_enumerate_in_fn": 5.0,
}

# Below this the slope is noise rather than a leak, and the shape of the line
# says nothing worth checking.
FLAT_SLOPE = 4.0

# A leak per allocation is a straight line, but the id tables double, so the
# truth is a staircase and where the measurement points land on it moves the
# slope -- the string shape bends 39% over the settled region for that reason
# alone. Only a bend far past that is evidence the slope describes something
# other than a per-allocation cost.
MAX_BEND = 0.5


def program(body: str, count: int) -> str:
    return f"total = 0\nfor i in range({count}):\n{body}print(total)\n"


# `/usr/bin/time`, if it is there. See `peak_rss_bytes` for why it is worth
# preferring over measuring the child directly.
GNU_TIME = "/usr/bin/time"


def peak_rss_bytes(args: list[str], cwd: Path, env: dict[str, str] | None = None) -> int:
    """Peak RSS of one child process.

    Measured through `/usr/bin/time` rather than by reaping the child here, and
    the reason is a floor that made this quietly useless for small programs.

    `ru_maxrss` is a maximum over the child's whole life, and a child forked
    from this script starts as a copy of it -- so the reading can never go below
    *this interpreter's* RSS, which is 10-13MB. A compiled pyib binary starts
    around 2MB and a reclaiming loop stays there, so three measurements of a
    program that behaves perfectly all come back as the same floor, the slope
    computes as 0.0, and the harness reports success for a number it never saw.
    That is the worst possible failure for a ratchet: it passes.

    `/usr/bin/time` is a ~1MB process doing the same `wait4`, which puts the
    floor below anything worth measuring. Two binaries share that name: GNU
    time (`-f %M`, kilobytes) on Linux, BSD time (`-l`, bytes) on macOS, so the
    flag and the unit differ. Where it is missing the old path is used and the
    floor is reported, so a 0.0 that means "too small to see" is not mistaken
    for one that means "nothing leaked".
    """
    if os.path.exists(GNU_TIME):
        if sys.platform == "darwin":
            # BSD time: `-l` prints `maximum resident set size` in bytes on its
            # own line at the end of stderr.
            result = subprocess.run(
                [GNU_TIME, "-l", *args],
                cwd=str(cwd),
                stdout=subprocess.DEVNULL,
                stderr=subprocess.PIPE,
                text=True,
                env=env,
            )
            if result.returncode != 0:
                raise RuntimeError(f"{args[0]} exited with status {result.returncode}")
            for line in result.stderr.splitlines():
                if "maximum resident set size" in line:
                    return int(line.split()[0])
            raise RuntimeError(f"BSD time did not report a peak RSS for {args[0]}")
        # GNU time: `%M` is peak RSS in kilobytes, on its own line at the end of
        # stderr.
        result = subprocess.run(
            [GNU_TIME, "-f", "%M", "--", *args],
            cwd=str(cwd),
            stdout=subprocess.DEVNULL,
            stderr=subprocess.PIPE,
            text=True,
            env=env,
        )
        if result.returncode != 0:
            raise RuntimeError(f"{args[0]} exited with status {result.returncode}")
        return int(result.stderr.strip().splitlines()[-1]) * 1024

    proc = subprocess.Popen(
        args, cwd=str(cwd), stdout=subprocess.DEVNULL, stderr=subprocess.PIPE, env=env
    )
    _, status, usage = os.wait4(proc.pid, 0)
    proc.stderr.close()
    if status != 0:
        raise RuntimeError(f"{args[0]} exited with status {status}")
    # ru_maxrss is kilobytes on Linux and bytes on macOS.
    return usage.ru_maxrss if sys.platform == "darwin" else usage.ru_maxrss * 1024


def measurement_floor(cwd: Path) -> int:
    """The smallest peak this harness can distinguish from nothing."""
    # `true` rather than a hard path: it is `/usr/bin/true` on macOS and a
    # shell builtin or `/bin/true` on Linux, and `/bin/true` does not exist on
    # macOS.
    return peak_rss_bytes(["true"], cwd)


def slope(points: list[tuple[int, int]]) -> float:
    """Bytes per iteration, over the settled region.

    The slope only settles past ~800k iterations, once the id-table doublings
    have averaged out, so it is taken between the last two points (800k and
    1.6M) rather than across the whole series. The lower points exist to show
    the convergence, not to drive the number.
    """
    (low_n, low_rss), (high_n, high_rss) = points[-2], points[-1]
    return (high_rss - low_rss) / (high_n - low_n)


def linearity(points: list[tuple[int, int]]) -> float:
    """How far the settled middle point sits from the line through its neighbours.

    Reported as a fraction of the rise, and taken over the last three points
    (400k, 800k, 1.6M), where the slope has settled -- the lower points bend on
    purpose as the id tables double, so they are not part of the check.
    """
    (low_n, low_rss), (mid_n, mid_rss), (high_n, high_rss) = points[-3], points[-2], points[-1]
    rise = high_rss - low_rss
    if rise <= 0:
        return 0.0
    expected = low_rss + rise * (mid_n - low_n) / (high_n - low_n)
    return abs(mid_rss - expected) / rise


def tkinter_available(pyib: Path, artifacts: Path, project_root: Path) -> bool:
    """Whether this pyib can run a tkinter program at all.

    Asked by compiling and running the smallest one there is, because the answer
    is a property of *the compiler* -- `build.rs` looks for Tcl/Tk headers and
    sets `pyib_tk` -- rather than of the machine running the harness. A build
    without them still compiles `import tkinter`; it prints a refusal and exits
    when the program runs.
    """
    source = artifacts / "memory_tk_probe.py"
    binary = artifacts / "memory_tk_probe"
    # `tk.Tk()`, not merely the import: a build without the headers compiles the
    # import fine and refuses at the first Tk *call*.
    source.write_text("import tkinter as tk\nroot = tk.Tk()\nprint(1)\n", encoding="utf-8")
    compiled = subprocess.run(
        [str(pyib), str(source), str(binary)],
        capture_output=True,
        text=True,
        cwd=str(project_root),
    )
    if compiled.returncode != 0:
        return False
    return subprocess.run(
        [str(binary)], capture_output=True, text=True, cwd=str(project_root)
    ).returncode == 0


def main() -> int:
    tests_dir = Path(__file__).resolve().parents[1]
    project_root = tests_dir.parent
    pyib = project_root / "target" / "release" / "pyib"
    if not pyib.exists():
        print(f"compiler not built: {pyib}", file=sys.stderr)
        return 2

    # A sanitized build is not measurable here and must not be reported as if it
    # were. ASan gives every allocation a redzone and maps a shadow byte for
    # every eight of the program's, so peak RSS is several times the real
    # figure -- and the ceilings below are absolute numbers, not ratios. Running
    # anyway would fail every shape for a reason that has nothing to do with
    # what leaked, which is the ratchet crying wolf. See `.github/workflows/ci.yml`,
    # where the sanitized job and the measuring job are deliberately separate.
    if os.environ.get("PYIB_SANITIZE") == "1":
        print("skipped: PYIB_SANITIZE=1 -- peak RSS under a sanitizer is not this")
        print("         harness's number. Run the ratchet on an ordinary build.")
        return 0

    artifacts = tests_dir / ".pyib_artifacts"
    artifacts.mkdir(exist_ok=True)

    failures: list[str] = []
    rows: list[str] = []

    # What this run can actually see. A shape whose largest peak sits under the
    # floor has not been measured at all, and reporting its slope as 0.0 would
    # be the ratchet passing on a number nobody took.
    floor = measurement_floor(project_root)

    def source_for(shape: str, count: int) -> str:
        if shape in SHAPES:
            return program(SHAPES[shape], count)
        # A plain substitution, not `str.format`: these templates are Python
        # source full of braces -- an f-string, a dict literal -- and every one
        # of them would have to be doubled to survive a format call.
        return SHAPES_WHOLE_PROGRAM[shape].replace("{count}", str(count))

    ceilings = dict(CEILINGS_WITH_REGIONS)
    # A pyib built without Tcl/Tk headers compiles a tkinter program and then
    # refuses at *runtime*, which this harness would read as a crash rather than
    # as a shape it cannot measure. So it is asked first, and dropped quietly:
    # a machine without Tk is not a machine with a leak.
    if "widgets_in_loop" in ceilings and not tkinter_available(pyib, artifacts, project_root):
        del ceilings["widgets_in_loop"]
        print("note: skipping widgets_in_loop -- this pyib has no Tcl/Tk\n")

    for name, ceiling in ceilings.items():
        points: list[tuple[int, int]] = []
        for count in COUNTS:
            source = artifacts / f"memory_{name}_{count}.py"
            binary = artifacts / f"memory_{name}_{count}"
            source.write_text(source_for(name, count), encoding="utf-8")
            compile_env = None
            if name in SOURCE_FRONTEND_SHAPES:
                compile_env = dict(os.environ, PYIB_FRONTEND="source")
            compiled = subprocess.run(
                [str(pyib), str(source), str(binary)],
                capture_output=True,
                text=True,
                cwd=str(project_root),
                env=compile_env,
            )
            if compiled.returncode != 0:
                failures.append(f"  {name}: pyib failed to compile it: {compiled.stderr.strip()}")
                break
            # This ratchet measures pyib's widget bookkeeping, as DESIGN.md#memory
            # specifies. WSLg supplies DISPLAY even in unattended runs; clear it
            # for this shape so real Tk/X allocations do not change the test.
            measured_env = None
            if name == "widgets_in_loop":
                measured_env = dict(os.environ)
                measured_env.pop("DISPLAY", None)
            points.append((count, peak_rss_bytes([str(binary)], project_root, measured_env)))
        if len(points) != len(COUNTS):
            continue

        per_iteration = slope(points)
        bend = linearity(points)
        peaks = ", ".join(f"{rss / 1024:.0f}K@{n // 1000}k" for n, rss in points)
        under_floor = max(rss for _, rss in points) <= floor
        rows.append(
            f"  {name:<8} {per_iteration:7.1f} B/iter"
            f"   (ceiling {ceiling:5.1f}, bend {bend:.0%})   {peaks}"
            + ("   [under the floor]" if under_floor else "")
        )

        if under_floor:
            failures.append(
                f"  {name}: every peak is at or below the {floor / 1024:.0f}K"
                " measurement floor,\n"
                "    so this shape was not measured -- the slope above means nothing.\n"
                f"    peaks: {peaks}"
            )
            continue

        if per_iteration > ceiling:
            failures.append(
                f"  {name}: {per_iteration:.1f} bytes per iteration, ceiling {ceiling:.1f}\n"
                f"    peaks: {peaks}"
            )
        elif per_iteration > FLAT_SLOPE and bend > MAX_BEND:
            # Only worth saying when the slope passed and is large enough to
            # mean anything: a number that is not a line is not the number this
            # harness claims to report.
            failures.append(
                f"  {name}: growth is not linear (middle point off by {bend:.0%} of the rise),\n"
                f"    so the slope is not a per-allocation cost\n"
                f"    peaks: {peaks}"
            )

    print("\n".join(rows))
    if failures:
        print(f"\n{len(failures)} of {len(ceilings)} allocation shapes regressed:\n")
        print("\n".join(failures))
        return 1

    print(f"\nall {len(ceilings)} allocation shapes within their ceilings")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
