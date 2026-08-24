# Supporting enum in pyib

Three modules, three different problems. Worth naming them together, because the
instinct carried from either of the others is wrong here:

| module | what it is | what pyib does |
|---|---|---|
| `numpy` | a C extension needing CPython's object model | **rebuild** the behaviour ([`NUMPY.md`](NUMPY.md)) |
| `tkinter` | a bridge to Tcl/Tk, ordinary C libraries | **link** them ([`TKINTER.md`](TKINTER.md)) |
| `enum` | **pure Python, and almost entirely compile-time** | **fold it away** |

`enum` has no C in it at all — `Lib/enum.py` is 2,103 lines of Python. That
sounds like the easy case and is not: it is built on `class EnumType(type)`, a
metaclass, plus `__prepare__`, descriptors and `__set_name__`. That is the most
dynamic machinery the language has, and it is precisely what an AOT compiler
with a static class layout cannot execute.

**But almost nothing a user does with an enum is dynamic.**

```python
class Color(Enum):
    RED = 1
    GREEN = 2
```

That is a closed set of named constants, fully known at compile time. CPython
pays for it at runtime — a metaclass call, a members dict, a descriptor lookup
on every `Color.RED`. pyib does not have to. **`Color.RED` can be an immediate,
and this is the one module where the compiled version is strictly better than
the interpreted one, not merely equal.**

Read [`STDLIB.md`](STDLIB.md) first; its rule governs, as always:

> **Never fabricate a value.** If you cannot match CPython, leave it out.

---

## Where it is now

Measured, not recalled:

```
import_enum   cannot import 'enum'                       REFUSED
enumclass     class Color(Enum): ...                     REFUSED (the import)
classvar      class C: RED = 1  →  print(C.RED)          REFUSED
consts        module-level RED = 1, compared in a def    OK
```

The second refusal is the one that matters, and its message is
**`'RED' on a receiver inferred as Class`** — pyib has no class-level variables
at all. That is a general language gap, not enum work, and it is Stage 0.

## The observable surface, exactly

Every line below is what a differential test compares. Captured from CPython
3.12, because several are version-sensitive and none is guessable:

```
str(Color.RED)          Color.RED
repr(Color.RED)         <Color.RED: 1>
f"{Color.RED}"          Color.RED
Color.RED.name          RED          .value  1
[c.name for c in Color] ['RED', 'GREEN', 'BLUE']        len(Color)  3
Color.CRIMSON is Color.RED    True   (an alias, defined as CRIMSON = 1)
Color(1) is Color.RED         True   Color["RED"] is Color.RED   True
list(Color.__members__) ['RED', 'GREEN', 'BLUE', 'CRIMSON']   ← alias included
Color.RED == Color.RED  True   Color.RED == 1   False
Color.RED in Color      True

str(Pri.LOW)            1            ← IntEnum, and NOT "Pri.LOW"
repr(Pri.LOW)           <Pri.LOW: 1>
Pri.LOW + 1             2            Pri.LOW == 1   True

str(S.A)                a            repr(S.A)  <S.A: 'a'>   S.A == "a"  True
repr(P.R | P.W)         <P.R|W: 3>   ← note: no class prefix on the second name
auto()                  1, 2, ...
```

Four traps live in there:

1. **`Color.RED == 1` is `False` but `Pri.LOW == 1` is `True`.** A plain `Enum`
   member equals nothing but itself; an `IntEnum` member *is* an int.
2. **`str()` differs by base class.** `Enum` gives `Color.RED`; `IntEnum` and
   `StrEnum` inherit the mixin's `__str__` (since 3.11, via `ReprEnum`) and give
   `1` and `a`. `repr()` keeps the angle-bracket form for all of them.
3. **An alias is in `__members__` but not in iteration.** `len(Color)` is 3 with
   four names defined.
4. **`Flag`'s repr elides the class on subsequent names**: `<P.R|W: 3>`, not
   `<P.R|P.W: 3>`.

---

## Stage 0 — class-level variables (prerequisite, not enum work)

```python
class C:
    RED = 1
print(C.RED)          # 'RED' on a receiver inferred as Class
```

Nothing about `enum` is reachable until a class can carry a constant. This is a
general gap worth its own change, and it lands value on its own — `class Config:
DEBUG = False` is ordinary code.

The shape: a class-level assignment in a class body is a compile-time constant
bound to `ClassName.member`, resolved statically where the receiver's tag is
`Class`. `objects.rs` already resolves methods that way; this is the same lookup
over a second table.

**Verify:**
```bash
cargo test -- --test-threads=1
python3.12 tests/run_compare.py
```
Add `tests/class_variables.py`: a constant read through the class, through an
instance (`C().RED` — CPython allows it), shadowed by an instance attribute, and
inherited by a subclass. The shadowing case is the one that separates a real
implementation from a lookup that happens to work.

---

## Stage 1 — `Enum`: the closed set

The core, and the stage that decides everything after it.

**The representation decision, first and in writing.** An enum member is a value
that must carry three things: which enum it belongs to, its name, and its value.
Two options:

* **A new `TAG_ENUM` whose payload is an id into a member table** — one row per
  member, columns for class id, name (a string id) and value. Uniform with every
  other table here, and the collector and regions already know the shape.
* **A packed payload**: class ordinal in the high bits, member ordinal in the
  low. No table, no allocation, and `Color.RED` compiles to a single constant.
  Identity (`is`) is then a bare integer compare, which is exactly right, since
  members are singletons.

**Take the second.** Members are compile-time constants and there are never more
of them than the source declares, so a table buys nothing and costs an
indirection. The name and value live in static arrays the module emits, indexed
by the same ordinals — the shape `pyib_user_class_bases` already uses.

Then: `Color.RED`, `.name`, `.value`, `is`, `==` (members only, so `Color.RED ==
1` is `False`), `str`, `repr`, and f-string interpolation.

**Verify:**
```bash
python3.12 tests/run_compare.py
```
`tests/enums.py`, printing every line of the surface table above. `str` and
`repr` are the check — they are what the whole stage is measured by, exactly as
array formatting was for numpy.

---

## Stage 2 — the collection protocol

`for c in Color`, `len(Color)`, `Color(1)`, `Color["RED"]`, `Color.RED in
Color`, `list(Color)`, `sorted(...)`, and `__members__`.

All static: iteration is over a constant array of ordinals, and lookup by value
is a compile-time-generated switch, not a dict probe. **This is where the AOT
version is visibly better than CPython's** — a `Color(n)` that CPython answers
with a dict lookup becomes a jump table.

Aliases are the subtlety: `CRIMSON = 1` makes `Color.CRIMSON is Color.RED` true,
puts `CRIMSON` in `__members__`, and keeps it *out* of iteration and `len`. So
the emitted tables are two, not one — the canonical members, and the full name
map.

`Color(99)` raises `ValueError: 99 is not a valid Color`. Transcribe the
message; it names the class.

**Verify:**
```bash
python3.12 tests/run_compare.py
```
The alias cases carry the stage. Print `len(Color)`, `list(Color.__members__)`
and `Color.CRIMSON is Color.RED` in the same test — an implementation with one
table instead of two passes two of those three.

---

## Stage 3 — `auto()`, `IntEnum`, `StrEnum`

`auto()` is compile-time: the next integer after the highest assigned so far,
starting at 1. It needs no runtime representation at all — resolve it in the
frontend and the rest of the compiler never learns it existed.

`IntEnum` and `StrEnum` are where the traps from the surface table bite. A member
of one *is* an int (or a str): it compares equal to a bare `1`, adds like a
number, sorts, and indexes a list. And `str()` gives `1`, not `Pri.LOW`, while
`repr()` still gives `<Pri.LOW: 1>`.

That is a second behaviour on the same tag, so the packed payload needs a flag —
or the member's *value* is simply the payload and the enum-ness is a compile-time
fact the emitter drops after checking it. **The second is likely right and worth
trying first**: an `IntEnum` member that behaves as an int everywhere except
`repr` is an int with a name attached, and the name is only needed where the
source asks for it.

**Verify:**
```bash
python3.12 tests/run_compare.py
```
Print `str()` and `repr()` for a member of each of `Enum`, `IntEnum` and
`StrEnum` in one test. They differ in exactly one of the two, which is the
property an implementation gets wrong by treating them uniformly.

---

## Stage 4 — `Flag` and `IntFlag`

Bitwise `|`, `&`, `^`, `~`, membership, and iteration over set bits. The values
are powers of two, so the member set of a composite is a popcount walk.

The repr is the fiddly part: `<P.R|W: 3>`, with the class named once. A composite
with no matching members is `<P: 0>`. `boundary=` (`STRICT`, `CONFORM`, `EJECT`,
`KEEP`) decides what happens to a bit no member claims, and the two Flag classes
default differently — `Flag` is `STRICT`, `IntFlag` is `KEEP`. Pick one, support
it, and refuse the keyword rather than accepting it and ignoring it.

**Verify:**
```bash
python3.12 tests/run_compare.py
```
Print the repr of every combination of a three-member flag — eight lines, and
they cover the empty case, the single case and the elision rule.

---

## Stage 5 — where an enum stops being static

Everything above folds to constants. These do not, and each is a separate
decision about whether to support it or name it:

- **Methods on an enum.** `def describe(self)` in the class body is an ordinary
  method on an ordinary receiver, and works once Stage 1 gives the receiver a
  tag. Cheap; do it.
- **`@property` on an enum**, and `enum.property`, which shadows the builtin
  inside `enum.py` itself.
- **`_missing_`** — a hook called when lookup by value fails. Genuinely dynamic:
  it turns `Color(99)` from a compile-time error into a call. Support or refuse,
  but do not silently keep raising.
- **`_generate_next_value_`**, custom `__new__`, functional creation
  (`Color = Enum("Color", "RED GREEN")`), and `@unique` / `@verify`.
  The functional form takes a *runtime string* and is the one that cannot be
  folded at all.

**Verify:** one `tests/enums_*.py` per item, and a refusal test for each item not
implemented — `tests/unguarded_errors.py` is the harness for a program that
asserts on stderr and an exit code.

---

## What cannot work

- **Compiling `enum.py` itself.** It is a metaclass, `__prepare__`, descriptors
  and `__set_name__`, and pyib's class layout is decided at compile time. This is
  the opposite of `tkinter`, where compiling the real Python layer was merely
  unattractive; here it is closed. **Design the module as a compiler feature from
  the start.**
- **Subclassing an enum that has members.** CPython forbids it too —
  `TypeError: <enum 'Sub'> cannot extend <enum 'Color'>` — so this is a refusal
  to transcribe rather than a limitation to apologise for.
- **`Enum("Color", "RED GREEN")` with a computed string.** Members would have to
  exist at runtime, which is the whole design turned inside out. Refuse by name.
- **Pickling, `copy`, and `__reduce_ex__`.** They need the module system pyib
  does not have.

---

## The verification that applies to every stage

```bash
cargo build --release
cargo test -- --test-threads=1
python3.12 tests/run_compare.py
```

No fuzz harness is proposed, and that is deliberate: unlike numpy, an enum's
surface is small, closed and enumerable by hand. The corpus *is* the surface
table at the top of this file — if every line of it is in `tests/enums.py` and
matches, there is no long tail for a generator to find.

The one thing worth generating: a program with fifty members, aliases scattered
through it, checking that iteration order is definition order and that `len`
counts canonical members only. Order is the property that a hash-based
implementation gets wrong and a small test never notices — the same lesson
`runtime/sets.c` records.

And the rule that decides ties: **an error naming the member beats a subtly
different answer.** For enums the wrong answer is nearly always a `str()` that
should have been a `repr()`, or an alias counted twice.
