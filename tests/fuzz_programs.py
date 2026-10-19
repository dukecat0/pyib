#!/usr/bin/env python3
"""Random *programs* in the supported subset, diffed against CPython.

The other three `fuzz_*` harnesses each fix one subsystem and vary its input:
`fuzz_float_repr` varies a float, `fuzz_format_specs` varies a spec,
`fuzz_int_overflow` varies an expression's magnitude. Nothing varied the
*program*, and the argument for doing so is written down in DESIGN.md#roadmap: every P0
this project has had was found by probing shapes rather than by a test going
red, because the test that would have gone red was one nobody had written. A
generator writes the ones nobody would.

**How a program is made valid.** Generating text and hoping is useless -- almost
every random program is a `TypeError` and CPython rejects it before pyib gets a
chance to disagree. So the generator carries a *typed environment*: every name
it binds has a known type, and every expression it builds is requested at a
type and produced from the operators and values that type actually has. A
program that reaches the end of generation runs under CPython by construction,
which is what makes a CPython failure a bug in this file rather than a finding.

**What counts as a finding.** Three outcomes, and only the last two are:

  * pyib *refuses* the program -- at compile time with a diagnostic, or at run
    time by reaching a function it could not lower, which reports itself and
    exits. The subset is small on purpose and both refusals name their reason;
    that is the documented behaviour, so they are counted and reported rather
    than failed. Watch the count: a generator that drifts outside the subset
    stops testing anything and says so here.
  * pyib compiles it and the program *fails where CPython succeeded*, for any
    reason other than the refusal above. A trap is loud, but a trap on a program
    CPython runs is still a gap, and the point of generating programs is to find
    the ones nobody wrote by hand.
  * the two *disagree about the output*. The finding this exists for.

Determinism is the whole value: a failure prints the seed, and the program is
written to `.pyib_artifacts/fuzz_programs/` so it can be re-run by hand.
`PYIB_FUZZ_SEED` fixes the run, `PYIB_FUZZ_PROGRAMS` sets how many.

Every value the generator makes is bounded so no program can leave the exact
integer range (pyib traps at 2**53, and correctly -- `fuzz_int_overflow` owns
that boundary), divide by zero, or fail to terminate.

Run directly; `run_compare.py` runs it as a harness, like the others.
"""
from __future__ import annotations

import os
import random
import subprocess
import sys
from pathlib import Path

# How many programs, and from where. A fixed default seed so a green run today
# is a green run tomorrow: this is a regression harness that happens to be
# generative, not a search.
PROGRAMS = int(os.environ.get("PYIB_FUZZ_PROGRAMS", "120") or 120)
SEED = int(os.environ.get("PYIB_FUZZ_SEED", "20260829") or 20260829)

# The types the generator tracks. Every expression is requested at one of these
# and produced only from what that type has, which is what keeps the programs
# runnable. `LIST`/`DICT`/`SET` are all keyed to one element type each --
# integers for the containers, strings for dict keys -- because a heterogeneous
# container has no operators that are total over it, and generating one would
# mostly generate TypeErrors.
INT, FLOAT, STR, BOOL, LIST, STRS, DICT, SET = (
    "int", "float", "str", "bool", "list", "strs", "dict", "set",
)
ALL_TYPES = (INT, FLOAT, STR, BOOL, LIST, STRS, DICT, SET)

WORDS = ("alpha", "beta", "gamma", "delta", "epsilon", "zeta", "eta", "theta")


class Generator:
    """One program's worth of state: names in scope, and what each holds."""

    def __init__(self, rng: random.Random) -> None:
        self.rng = rng
        # name -> type, for the scope being generated.
        self.scope: dict[str, str] = {}
        # Generated functions: name -> (parameter types, return type).
        self.functions: dict[str, tuple[list[str], str]] = {}
        # Generated classes: name -> {attribute: type}.
        self.classes: dict[str, dict[str, str]] = {}
        self.counter = 0
        # How deep in nested expressions we are. The generator leans on literals
        # near the limit so an expression always terminates.
        self.depth = 0

    # -- names ------------------------------------------------------------

    def fresh(self, prefix: str) -> str:
        self.counter += 1
        return f"{prefix}{self.counter}"

    def names_of(self, type_name: str) -> list[str]:
        return [name for name, held in self.scope.items() if held == type_name]

    # -- literals ---------------------------------------------------------

    def literal(self, type_name: str) -> str:
        rng = self.rng
        if type_name == INT:
            return str(rng.randint(-50, 50))
        if type_name == FLOAT:
            # Two decimal places: exactly representable questions belong to
            # `fuzz_float_repr`, and a value with a short decimal form keeps a
            # disagreement here about arithmetic rather than about printing.
            return f"{rng.uniform(-40, 40):.2f}"
        if type_name == STR:
            return repr(rng.choice(WORDS))
        if type_name == BOOL:
            return rng.choice(("True", "False"))
        if type_name == LIST:
            return "[" + ", ".join(str(rng.randint(-20, 20)) for _ in range(rng.randint(0, 4))) + "]"
        if type_name == STRS:
            return "[" + ", ".join(repr(rng.choice(WORDS)) for _ in range(rng.randint(0, 4))) + "]"
        if type_name == DICT:
            keys = rng.sample(WORDS, rng.randint(0, 3))
            return "{" + ", ".join(f"{key!r}: {rng.randint(-20, 20)}" for key in keys) + "}"
        if type_name == SET:
            members = {rng.randint(-10, 10) for _ in range(rng.randint(0, 4))}
            return "{" + ", ".join(str(m) for m in sorted(members)) + "}" if members else "set()"
        raise AssertionError(type_name)

    # -- expressions ------------------------------------------------------

    def expr(self, type_name: str) -> str:
        """An expression of `type_name`, from the values and operators it has."""
        rng = self.rng
        choices = [self.literal]
        held = self.names_of(type_name)
        if held:
            choices += [lambda t: rng.choice(self.names_of(t))] * 2
        if self.depth < 3:
            choices.append(self.compound)
        self.depth += 1
        try:
            return rng.choice(choices)(type_name)
        finally:
            self.depth -= 1

    def compound(self, type_name: str) -> str:
        rng = self.rng
        builders = {
            INT: self.int_expr,
            FLOAT: self.float_expr,
            STR: self.str_expr,
            BOOL: self.bool_expr,
            LIST: self.list_expr,
            STRS: self.strs_expr,
            DICT: self.dict_expr,
            SET: self.set_expr,
        }
        options = [builders[type_name]]
        calls = [
            name
            for name, (_, returns) in self.functions.items()
            if returns == type_name
        ]
        if calls:
            options.append(lambda: self.call(rng.choice(calls)))
        reads = [
            (cls, attribute)
            for cls, attributes in self.classes.items()
            for attribute, held in attributes.items()
            if held == type_name and self.names_of(cls)
        ]
        if reads:
            options.append(lambda: self.attribute_read(*rng.choice(reads)))
        return rng.choice(options)()

    def call(self, name: str) -> str:
        params, _ = self.functions[name]
        return f"{name}(" + ", ".join(self.expr(param) for param in params) + ")"

    def attribute_read(self, cls: str, attribute: str) -> str:
        return f"{self.rng.choice(self.names_of(cls))}.{attribute}"

    def int_expr(self) -> str:
        rng = self.rng
        shape = rng.randint(0, 7)
        if shape == 0:
            # Bounded on both sides so no chain can leave the exact range.
            op = rng.choice(("+", "-", "*"))
            return f"({self.small(INT)} {op} {self.small(INT)})"
        if shape == 1:
            # A non-zero divisor by construction, so `//` and `%` cannot raise.
            op = rng.choice(("//", "%"))
            return f"({self.expr(INT)} {op} {rng.choice((1, 2, 3, 5, 7, -3))})"
        if shape == 2:
            return f"len({self.expr(rng.choice((LIST, STRS, STR, DICT, SET)))})"
        if shape == 3:
            return f"abs({self.small(INT)})"
        if shape == 4:
            return f"sum({self.expr(LIST)})"
        if shape == 5:
            return f"int({self.expr(FLOAT)})"
        if shape == 6:
            # Guarded with a default, because `min`/`max` of an empty sequence
            # raises in CPython and the generator makes empty lists. The *same*
            # expression on both sides of the guard: two calls to `expr` give
            # two different lists, and the one tested for emptiness would not be
            # the one measured.
            fn = rng.choice(("min", "max"))
            sequence = self.expr(LIST)
            return f"({fn}({sequence}) if {sequence} else 0)"
        return f"({self.expr(LIST)}.count({self.small(INT)}))"

    def float_expr(self) -> str:
        rng = self.rng
        shape = rng.randint(0, 3)
        if shape == 0:
            op = rng.choice(("+", "-", "*"))
            return f"({self.expr(FLOAT)} {op} {self.literal(FLOAT)})"
        if shape == 1:
            return f"({self.expr(FLOAT)} / {rng.choice(('2.0', '4.0', '-8.0', '3.5'))})"
        if shape == 2:
            return f"float({self.small(INT)})"
        return f"abs({self.expr(FLOAT)})"

    def str_expr(self) -> str:
        rng = self.rng
        shape = rng.randint(0, 6)
        if shape == 0:
            return f"({self.expr(STR)} + {self.literal(STR)})"
        if shape == 1:
            return f"({self.literal(STR)} * {rng.randint(0, 3)})"
        if shape == 2:
            return f"{self.expr(STR)}.{rng.choice(('upper', 'lower', 'strip', 'title'))}()"
        if shape == 3:
            return f"str({self.expr(rng.choice((INT, FLOAT, BOOL, LIST)))})"
        if shape == 4:
            return f"{self.literal(STR)}.join({self.expr(STRS)})"
        if shape == 5:
            return f"{self.expr(STR)}.replace({self.literal(STR)}, {self.literal(STR)})"
        return f'"{{}}-{{}}".format({self.small(INT)}, {self.expr(STR)})'

    def bool_expr(self) -> str:
        rng = self.rng
        shape = rng.randint(0, 4)
        if shape == 0:
            op = rng.choice(("<", "<=", ">", ">=", "==", "!="))
            return f"({self.expr(INT)} {op} {self.expr(INT)})"
        if shape == 1:
            op = rng.choice(("and", "or"))
            return f"({self.expr(BOOL)} {op} {self.expr(BOOL)})"
        if shape == 2:
            return f"(not {self.expr(BOOL)})"
        if shape == 3:
            return f"({self.small(INT)} in {self.expr(rng.choice((LIST, SET)))})"
        return f"({self.literal(STR)} in {self.expr(DICT)})"

    def list_expr(self) -> str:
        rng = self.rng
        shape = rng.randint(0, 4)
        if shape == 0:
            return f"({self.expr(LIST)} + {self.literal(LIST)})"
        if shape == 1:
            return f"sorted({self.expr(LIST)})"
        if shape == 2:
            item = self.fresh("it")
            self.scope[item] = INT
            body = self.expr(INT)
            del self.scope[item]
            return f"[{body} for {item} in range({rng.randint(0, 5)})]"
        if shape == 3:
            return f"{self.expr(LIST)}[{rng.randint(0, 2)}:{rng.randint(2, 5)}]"
        return f"list({self.expr(SET)})" if rng.random() < 0.5 else f"{self.literal(LIST)}"

    def strs_expr(self) -> str:
        rng = self.rng
        shape = rng.randint(0, 2)
        if shape == 0:
            return f"({self.expr(STRS)} + {self.literal(STRS)})"
        if shape == 1:
            return f"sorted({self.expr(STRS)})"
        return f"{self.expr(STR)}.split({rng.choice(('\"a\"', '\"e\"'))})"

    def dict_expr(self) -> str:
        return self.literal(DICT)

    def set_expr(self) -> str:
        rng = self.rng
        shape = rng.randint(0, 2)
        if shape == 0:
            return f"set({self.expr(LIST)})"
        if shape == 1:
            op = rng.choice(("|", "&", "-"))
            return f"({self.expr(SET)} {op} {self.literal(SET)})"
        return self.literal(SET)

    def small(self, type_name: str) -> str:
        """A deliberately shallow expression, for an operand of an operator.

        Nesting arithmetic without a bound is how a generated program leaves the
        exact integer range: five multiplications of two-digit numbers is past
        2**53, and pyib traps there on purpose. So an operand of `*` is a
        literal or a name, never another product.
        """
        held = self.names_of(type_name)
        if held and self.rng.random() < 0.5:
            return self.rng.choice(held)
        return self.literal(type_name)

    # -- statements -------------------------------------------------------

    def nested(self, count: int, indent: str, inside_function: bool) -> list[str]:
        """A body whose bindings do not escape it.

        A name bound inside an `if` or a `for` is not bound after it unless the
        branch ran, and the generator has no idea whether it did -- so the first
        version of this produced `NameError` on a third of its programs. The
        scope is snapshotted and restored instead: a nested body may *read*
        everything around it and rebind anything already there, and the names it
        introduces are its own. Conservative in the direction that keeps every
        generated program runnable.
        """
        outer = dict(self.scope)
        lines = self.statements(count, indent, inside_function)
        self.scope = outer
        return lines

    def statements(self, count: int, indent: str, inside_function: bool) -> list[str]:
        lines: list[str] = []
        for _ in range(count):
            lines += self.statement(indent, inside_function)
        if not lines:
            lines.append(f"{indent}pass")
        return lines

    def statement(self, indent: str, inside_function: bool) -> list[str]:
        rng = self.rng
        shape = rng.randint(0, 9)
        if shape in (0, 1):
            type_name = rng.choice(ALL_TYPES)
            held = self.names_of(type_name)
            # Rebinding an existing name half the time, so a program has data
            # flow through it rather than a wall of fresh names.
            name = rng.choice(held) if held and rng.random() < 0.5 else self.fresh("v")
            value = self.expr(type_name)
            self.scope[name] = type_name
            return [f"{indent}{name} = {value}"]
        if shape == 2:
            return [f"{indent}print({self.printable()})"]
        if shape == 3:
            name = rng.choice(self.names_of(INT)) if self.names_of(INT) else None
            if name is None:
                return [f"{indent}print({self.printable()})"]
            return [f"{indent}{name} {rng.choice(('+=', '-=', '*='))} {self.small(INT)}"]
        if shape == 4:
            condition = self.expr(BOOL)
            body = self.nested(rng.randint(1, 2), indent + "    ", inside_function)
            lines = [f"{indent}if {condition}:"] + body
            if rng.random() < 0.5:
                lines += [f"{indent}else:"] + self.nested(
                    rng.randint(1, 2), indent + "    ", inside_function
                )
            return lines
        if shape == 5:
            item = self.fresh("x")
            self.scope[item] = INT
            body = self.nested(rng.randint(1, 2), indent + "    ", inside_function)
            del self.scope[item]
            return [f"{indent}for {item} in range({rng.randint(0, 4)}):"] + body
        if shape == 6:
            counter = self.fresh("n")
            limit = rng.randint(1, 4)
            # Generated *before* the counter is in scope, so the body cannot
            # assign to it: `n = fn3()` inside the loop is a program that never
            # ends, and the first version of this generator wrote one.
            body = self.nested(1, indent + "    ", inside_function)
            self.scope[counter] = INT
            return [
                f"{indent}{counter} = 0",
                f"{indent}while {counter} < {limit}:",
                *body,
                f"{indent}    {counter} += 1",
            ]
        if shape == 7:
            target = self.names_of(LIST)
            if not target:
                return [f"{indent}print({self.printable()})"]
            return [f"{indent}{rng.choice(target)}.append({self.small(INT)})"]
        if shape == 8:
            # An exception raised and caught in the same program: the index is
            # out of range by construction, so both sides take the handler.
            source = self.expr(LIST)
            return [
                f"{indent}try:",
                f"{indent}    print({source}[99])",
                f"{indent}except IndexError:",
                f'{indent}    print("caught")',
            ]
        writable = [
            (cls, attribute)
            for cls, attributes in self.classes.items()
            for attribute, held in attributes.items()
            if self.names_of(cls)
        ]
        if not writable:
            return [f"{indent}print({self.printable()})"]
        cls, attribute = rng.choice(writable)
        instance = rng.choice(self.names_of(cls))
        held = self.classes[cls][attribute]
        return [f"{indent}{instance}.{attribute} = {self.expr(held)}"]

    def printable(self) -> str:
        """What a `print` takes. Sets are sorted: pyib matches CPython's own
        iteration order, but a harness that leans on that is testing the order
        rather than the program, and `runtime_api`'s tests own that question."""
        rng = self.rng
        type_name = rng.choice(ALL_TYPES)
        if type_name == SET:
            return f"sorted({self.expr(SET)})"
        if type_name == DICT:
            return f"sorted({self.expr(DICT)}.items())"
        return self.expr(type_name)

    # -- definitions ------------------------------------------------------

    def function(self) -> list[str]:
        rng = self.rng
        name = self.fresh("fn")
        params = [rng.choice(ALL_TYPES) for _ in range(rng.randint(0, 2))]
        returns = rng.choice(ALL_TYPES)
        outer, self.scope = self.scope, {}
        names = []
        for index, param in enumerate(params):
            param_name = f"p{index}"
            self.scope[param_name] = param
            names.append(param_name)
        body = self.statements(rng.randint(1, 3), "    ", True)
        result = self.expr(returns)
        self.scope = outer
        # Registered after the body, so a function cannot call itself: there is
        # no base case in a generated body and the recursion would not end.
        self.functions[name] = (params, returns)
        signature = ", ".join(names)
        return [f"def {name}({signature}):", *body, f"    return {result}", ""]

    def klass(self) -> list[str]:
        rng = self.rng
        name = self.fresh("C")
        attributes = {f"a{index}": rng.choice(ALL_TYPES) for index in range(rng.randint(1, 3))}
        outer, self.scope = self.scope, {}
        lines = [f"class {name}:", "    def __init__(self):"]
        for attribute, held in attributes.items():
            lines.append(f"        self.{attribute} = {self.literal(held)}")
        # One method, so the attributes are read through a receiver the compiler
        # cannot name as well as through the instance directly.
        method_type = rng.choice(list(attributes.values()))
        attribute = next(a for a, held in attributes.items() if held == method_type)
        lines += [
            "",
            "    def read(self):",
            f"        return self.{attribute}",
            "",
        ]
        self.scope = outer
        self.classes[name] = attributes
        return lines

    def program(self) -> str:
        rng = self.rng
        lines: list[str] = []
        for _ in range(rng.randint(0, 2)):
            lines += self.klass()
        for _ in range(rng.randint(0, 3)):
            lines += self.function()
        # An instance of each class, so the reads and writes have a receiver.
        for cls in self.classes:
            instance = self.fresh("obj")
            self.scope[instance] = cls
            lines.append(f"{instance} = {cls}()")
        lines += self.statements(rng.randint(4, 10), "", False)
        # Something is always printed, so a program that produces no output
        # cannot pass by producing none on both sides.
        lines.append(f"print({self.printable()})")
        for cls in self.classes:
            instance = self.names_of(cls)[0]
            lines.append(f"print({instance}.read())")
        return "\n".join(lines) + "\n"


def generate(seed: int) -> str:
    return Generator(random.Random(seed)).program()


# Long enough that no generated program should reach it -- every loop is
# bounded by a literal -- and short enough that one which does is caught rather
# than hanging the suite. A timeout is reported like any other failure: a
# program that does not terminate is a generator bug, and silence about it is
# how a harness stops testing anything.
TIMEOUT = 60


class TimedOut(Exception):
    pass


def run(argv: list[str], cwd: Path | None = None) -> subprocess.CompletedProcess:
    try:
        return subprocess.run(
            argv, cwd=cwd, capture_output=True, text=True, timeout=TIMEOUT,
        )
    except subprocess.TimeoutExpired as expired:
        raise TimedOut(" ".join(argv)) from expired


def main() -> int:
    root = Path(__file__).resolve().parent.parent
    pyib = root / "target" / "release" / "pyib"
    if not pyib.exists():
        print(f"compiler not built: {pyib}", file=sys.stderr)
        return 2
    work = root / "tests" / ".pyib_artifacts" / "fuzz_programs"
    work.mkdir(parents=True, exist_ok=True)

    # What a stubbed unit prints when something calls it: the compiler said at
    # build time that it could not lower the function, and this is that same
    # refusal arriving at the moment it matters. Recognised so a breadth gap --
    # a string method nobody has written yet -- is counted as a refusal rather
    # than reported as a disagreement, which is what it is not.
    stub_marker = "is not supported ("

    failures: list[str] = []
    refused = 0
    compared = 0
    invalid = 0

    for index in range(PROGRAMS):
        seed = SEED + index
        source = generate(seed)
        path = work / f"p{seed}.py"
        path.write_text(source, encoding="utf-8")

        try:
            expected = run([sys.executable, str(path)])
        except TimedOut:
            invalid += 1
            failures.append(
                f"  seed {seed}: the generated program does not terminate under CPython\n"
                f"    program: {path}"
            )
            continue
        if expected.returncode != 0:
            # The generator promised a program CPython runs. It did not, so the
            # bug is here rather than in the compiler -- reported as loudly as a
            # disagreement, because a generator that emits invalid programs is a
            # harness that has stopped testing anything.
            invalid += 1
            failures.append(
                f"  seed {seed}: CPython rejected the generated program\n"
                f"    {expected.stderr.strip().splitlines()[-1] if expected.stderr.strip() else '(no stderr)'}\n"
                f"    program: {path}"
            )
            continue

        binary = work / f"p{seed}"
        compile_result = run([str(pyib), str(path), str(binary)])
        if compile_result.returncode != 0:
            # A refusal names its reason; anything else is a crash wearing a
            # refusal's exit code.
            if "error:" not in (compile_result.stderr + compile_result.stdout):
                failures.append(
                    f"  seed {seed}: pyib failed without a diagnostic\n"
                    f"    {compile_result.stderr.strip()[:400]}\n"
                    f"    program: {path}"
                )
            else:
                refused += 1
            continue

        try:
            actual = run([str(binary)])
        except TimedOut:
            failures.append(
                f"  seed {seed}: pyib's binary does not terminate; CPython did\n"
                f"    program: {path}"
            )
            continue
        compared += 1
        if actual.returncode != expected.returncode:
            if stub_marker in actual.stderr:
                refused += 1
                compared -= 1
                continue
            failures.append(
                f"  seed {seed}: pyib exited {actual.returncode}, CPython {expected.returncode}\n"
                f"    {actual.stderr.strip()[:400]}\n"
                f"    program: {path}"
            )
            continue
        if actual.stdout != expected.stdout:
            first = next(
                (
                    line
                    for line, (a, b) in enumerate(
                        zip(actual.stdout.splitlines(), expected.stdout.splitlines()), 1
                    )
                    if a != b
                ),
                min(len(actual.stdout.splitlines()), len(expected.stdout.splitlines())) + 1,
            )
            failures.append(
                f"  seed {seed}: output differs, first at line {first}\n"
                f"    cpython: {expected.stdout.splitlines()[first - 1:first]}\n"
                f"    pyib:    {actual.stdout.splitlines()[first - 1:first]}\n"
                f"    program: {path}"
            )

    if failures:
        print(f"{len(failures)} generated program(s) failed (seed {SEED}):\n")
        print("\n".join(failures[:20]))
        if len(failures) > 20:
            print(f"  ... and {len(failures) - 20} more")
        return 1

    print(
        f"{compared} of {PROGRAMS} generated programs match CPython "
        f"(seed {SEED}; {refused} refused by the compiler, {invalid} invalid)"
    )
    if compared == 0:
        print("  nothing was compared: every program was refused")
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
