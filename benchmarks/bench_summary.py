#!/usr/bin/env python3
"""Collapse hyperfine's per-test JSON exports into one table.

`make bench` runs hyperfine once per test, which prints a comparison for each.
That is the right level of detail while watching a single test, and the wrong
one for answering "did anything get slower" across seventy of them -- the
interesting number is buried in seventy blocks of output.

Reads the directory of exports `make bench` writes and prints one row per test,
plus the aggregate at the bottom.
"""

from __future__ import annotations

import importlib.util
import json
import sys
from dataclasses import dataclass
from pathlib import Path


def tk_is_comparable() -> bool:
    """Whether a Tk test measures the same work on both sides.

    `tests/cases/tk_widgets.py` guards its Tk on `import tkinter` and prints the
    expected lines from a fallback when the import fails, so the suite stays
    green on a machine without `_tkinter`. That is right for a differential
    test and wrong for a *timing* one: pyib links Tcl/Tk in and always takes
    the real path, so on such a machine the row compares initialising a GUI
    toolkit against printing eight strings. Measured here: 331 ms of pyib's
    359 ms is `tk.Tk()` alone, and CPython's 24 ms is 23 ms of interpreter
    startup.

    Reporting that as "slower than CPython" sends a reader looking for a
    regression in generated code that is not there, so the row is marked and
    kept out of the comparisons instead.
    """
    return importlib.util.find_spec("_tkinter") is not None


@dataclass
class Row:
    name: str
    cpython: float
    pyib: float

    @property
    def speedup(self) -> float:
        # pyib timings land in the microseconds for trivial programs, so guard
        # the division rather than reporting inf on a fast enough machine.
        return self.cpython / self.pyib if self.pyib > 0 else float("inf")


def read_export(path: Path) -> Row | None:
    """One hyperfine export: two results, CPython's and pyib's.

    Matched by stable command name, with command-text fallback for old unnamed
    exports, so reordering commands cannot silently invert every speedup.
    """
    data = json.loads(path.read_text(encoding="utf-8"))
    results = data.get("results", [])
    cpython = next((r for r in results if r["command"] == "CPython"), None)
    pyib = next((r for r in results if r["command"] == "pyib"), None)
    if cpython is None and pyib is None:
        cpython = next((r for r in results if "python3" in r["command"]), None)
        pyib = next((r for r in results if "python3" not in r["command"]), None)
    if cpython is None or pyib is None:
        return None
    return Row(path.stem, cpython["mean"], pyib["mean"])


def main() -> int:
    if len(sys.argv) != 2:
        print("usage: bench_summary.py <directory of hyperfine exports>", file=sys.stderr)
        return 2

    exports = sorted(Path(sys.argv[1]).glob("*.json"))
    rows = [row for row in (read_export(path) for path in exports) if row is not None]
    if not rows:
        print("No benchmark results to summarise.")
        return 0

    # Fastest first, so the table reads as results; the worst case is called out
    # by name underneath rather than being found by scanning to the bottom.
    rows.sort(key=lambda row: row.speedup, reverse=True)

    # Rows whose two sides ran different code. Kept in the table -- the numbers
    # are real -- but out of every claim made about them below.
    comparable = tk_is_comparable()
    incomparable = {row.name for row in rows if row.name.startswith("tk_")} if not comparable else set()
    ranked = [row for row in rows if row.name not in incomparable]

    # The numeric columns are `9.1f` plus a two-character unit, so the headers
    # are 11 wide to sit over them.
    name_width = max(len("program"), max(len(row.name) for row in rows))
    header = f"{'program':<{name_width}}  {'CPython':>11}  {'pyib':>11}  {'speedup':>9}"
    rule = "-" * len(header)

    print()
    print("Timing summary (mean of 20 runs, after 3 warmups)")
    print()
    print(header)
    print(rule)
    for row in rows:
        note = "  (not comparable: CPython has no _tkinter)" if row.name in incomparable else ""
        print(
            f"{row.name:<{name_width}}  "
            f"{row.cpython * 1000:>9.1f}ms  {row.pyib * 1000:>9.1f}ms  "
            f"{row.speedup:>8.1f}x{note}"
        )
    print(rule)

    total_cpython = sum(row.cpython for row in rows)
    total_pyib = sum(row.pyib for row in rows)
    print(
        f"{'total':<{name_width}}  "
        f"{total_cpython * 1000:>9.1f}ms  {total_pyib * 1000:>9.1f}ms  "
        f"{total_cpython / total_pyib:>8.1f}x"
    )
    print()

    # Say what the total is and is not. Nearly every test here runs for a few
    # milliseconds, so both columns are mostly startup -- CPython's interpreter
    # against an execve -- and the ratio says little about generated code. The
    # totals are also dominated by whichever test actually computes something.
    # The narrowest margin is the number worth watching for a regression.
    slowest = ranked[-1] if ranked else rows[-1]
    print(
        f"{len(rows)} programs. Narrowest margin: {slowest.name} at {slowest.speedup:.1f}x.\n"
        "Most of these are too short to measure anything but startup; the totals\n"
        "follow whichever test does real work."
    )
    if incomparable:
        print(
            f"Excluded from that: {', '.join(sorted(incomparable))} -- this CPython has no\n"
            "_tkinter, so its side takes the test's fallback while pyib initialises Tk."
        )
    behind = [row for row in ranked if row.speedup < 1.0]
    if behind:
        print("Slower than CPython: " + ", ".join(row.name for row in behind))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
