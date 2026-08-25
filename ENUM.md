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

Measured, not recalled (both backends — the emitter and the IR's `can_emit`
in [`src/compiler/ir_codegen.rs:872`](src/compiler/ir_codegen.rs) refuse the
same shape):

```
import_enum   cannot import 'enum'                       REFUSED
              → "'enum' is not a module pyib can build" (emitter)
                "'enum' is not a module pyib can build" (IR, Import arm)
enumclass     class Color(Enum): ...                     REFUSED (the import)
              → same, because the base `Enum` never resolves
classvar      class C: RED = 1  →  print(C.RED)          REFUSED
              → "'RED' on a receiver inferred as Class" (IR GetAttr arm)
                "'RED' is not a method of any class here" (emitter LOAD_ATTR)
              In the IR this surfaces as `can_emit` line 925:
                `'RED' on a receiver inferred as Class`
              In the emitter it is the `LOAD_ATTR` method check that rejects a
              non-method name on a `Class`-tagged receiver.
consts        module-level RED = 1, compared in a def    OK
```

The second refusal is the one that matters, and its message is
**`'RED' on a receiver inferred as Class`** — pyib has no class-level variables
at all. That is a general language gap, not enum work, and it is Stage 0.

`collect_classes` in [`src/compiler/analysis.rs:958`](src/compiler/analysis.rs)
today puts `RED` into `ClassInfo.unsupported` — the catch-all for "a name the
class body binds that is not a method or property". That set is what forces the
refusal above. Stage 0 replaces that single set with two: `unsupported` for
truly unsupported decorators, and a new `class_consts` for compile-time
constants that the two attribute paths can lower.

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
over a second table — one more column beside `ClassInfo.methods` and
`attr_slot_tables`, but holding a `JsonValue` rather than a slot index.

### What to change

1. **`src/compiler/types.rs:246` — `ClassInfo`**. Add
   `class_consts: HashMap<String, JsonValue>` (BTreeMap for deterministic
   ordering). A constant is `JsonValue::Number` / `String` / `Bool` / `Null`;
   only those four are honest to fold — an expression like `RED = 1 + 2` is not a
   `LOAD_CONST` and stays in `unsupported` with a named error.

2. **`src/compiler/analysis.rs:1023` — `collect_classes`**. In the `STORE_NAME`
   loop that already distinguishes `MAKE_FUNCTION` (method) and
   `decorators_before` (property / staticmethod / classmethod), add a third arm:
   when the *previous* significant instruction is `LOAD_CONST`,
   `LOAD_SMALL_INT`, or a `LOAD_CONST` that `const_tag` would fold (`None`,
   `True`, `False`, a string), record `member -> argval.clone()` in
   `class_consts` and `continue`. Otherwise fall through to `unsupported` as
   today. `LOAD_SMALL_INT` is 3.12's small-int opcode — `const_tag` in
   `analysis.rs:59` already handles it — so both spellings of `1` are caught.

3. **`src/compiler/ir_codegen.rs:872` — `can_emit`**. The `GetAttr`/`SetAttr`
   arm currently asks `could_be_object()` and `is_property_name()` / 
   `unsupported_member()` before it checks the receiver tag. Insert after the
   builtin-attribute check and before `!receiver.could_be_object()`:

   ```rust
   if receiver == Tag::Class || receiver == Tag::Top || receiver == Tag::Bottom {
       if let Some(constant) = class_const_for(state, &receiver, name) {
           // class_const_for walks the MRO via state.mro(class) just as
           // resolve_member does, so an inherited constant is found in the base.
           continue; // this GetAttr is lowerable
       }
   }
   ```

   A `Top`/`Bottom` receiver must also be considered — a class loaded from a
   module global is `Top` until the global fixpoint settles — otherwise a
   module-level `print(C.RED)` where `C` is a global would still refuse. The
   IR lowerer sits behind the same `Program::tags` view, so the same predicate
   works there.

4. **Codegen — two sites, one table.**
   * `GetAttr` where `tags.tag(obj) == Tag::Class` (or `Top` with a unique
     class constant) — emit `const_json_runtime_value` (the helper already in
     `analysis.rs:8` for list literals) and `push_value`. No allocation, no
     branch — `C.RED` is an immediate.
   * `GetAttr` where `receiver.could_be_object()` — the existing
     `emit_object_load_attr` path. Before it traps on `TAG_UNSET`, probe the
     class-const table: load the slot, check `is_set`, and on the `missing_bb`
     load the class constant instead of exiting. That is what makes `C().RED`
     and the shadowing test work — an instance attribute, when present (tag !=
     `TAG_UNSET`), wins; when absent, the class constant is the answer.

   Inheritance is the MRO walk; no extra table per subclass is emitted. A
   subclass that redefines `RED` gets its own entry that shadows the base's
   during the walk, matching CPython's `C.__mro__` order.

5. **IR lowerer** — `src/ir/lower.rs` already turns `LOAD_ATTR` into
   `Inst::GetAttr`; no new instruction is needed. The same `can_emit` predicate
   that lets the unit lower is what lets it codegen — the two cannot drift,
   which is the point of `Program::scan_drift`.

6. **`src/compiler/entry.rs` — string interning**. A class constant that is a
   string must be interned before the string table freezes, exactly as
   `builtin_constant_texts` is. `collect_string_constants` already scans
   `LOAD_CONST` strings; a `STORE_NAME` whose preceding constant is a string
   will have interning covered via the same path the module-global constants
   use, but verify with `cargo test`'s `constants_are_interned_before_compilation`
   after the change.

Limits for the stage, stated up front: a non-constant class value
(`RED = 1 + 2`, `RED = other`, `RED = [1]`) stays `unsupported` and refuses by
name; mutating a class attribute after the class body (`C.RED = 2`) is a
`STORE_ATTR` on a `Class` receiver and is also refused (CPython allows it, but
a folded constant cannot be mutated without storage).

**Verify:**
```bash
cargo test -- --test-threads=1
python3.12 tests/run_compare.py
```
Add `tests/class_variables.py`: a constant read through the class, through an
instance (`C().RED` — CPython allows it), shadowed by an instance attribute, and
inherited by a subclass. The shadowing case is the one that separates a real
implementation from a lookup that happens to work.

```python
# tests/class_variables.py — must match CPython byte for byte
class C:
    RED = 1
    NAME = "hi"

class D(C):
    pass

print(C.RED)          # 1
print(C.NAME)         # hi
print(C().RED)        # 1 — instance fallback, no instance slot
print(C().NAME)       # hi

c = C()
c.RED = 9
print(c.RED)          # 9 — instance slot shadows class
print(C.RED)          # 1 — class unchanged
print(D.RED)          # 1 — inherited
print(D().RED)        # 1
print(isinstance(C.RED, int))
```

Bonus check: `python3.12 -c "import dis; dis.dis('class C:\n RED=1')"` shows
`LOAD_CONST 1` / `STORE_NAME RED` inside the class body — the exact pair the
collector keys on.

---

## Stage 1 — `Enum`: the closed set

The core, and the stage that decides everything after it.

### Detecting an enum class

An enum class is a normal class whose bases include `Enum`, `IntEnum`,
`StrEnum`, `Flag` or `IntFlag`. The base name arrives qualified
(`enum.Enum` or `Enum` via `from enum import Enum`), so the check runs *after*
`resolve_class_bases` — the same place inheritance is resolved — and reads the
simple name off the qualified base. A class that inherits from an enum but also
defines `__init__` is still an enum; a plain `class C: pass` is not.

`import enum` itself must succeed for the base to resolve. Stage 1 registers
`enum` as a builtin module — not via the `stdlib.rs` registry (there is no
runtime behaviour to emit), but as a synthetic module whose members
`Enum`, `IntEnum`, `StrEnum`, `Flag`, `IntFlag`, `auto`, `unique`, `verify` are
*marker* values only. `is_builtin_module("enum")` returns true so the import
binds, but `emit_builtin_member` for `enum.Enum` produces no code: the name is
only ever a base, never a value. `auto` is handled in Stage 3; the other two
decorators are refused by name in Stage 5.

### The representation decision, first and in writing

An enum member is a value that must carry three things: which enum it belongs
to, its name, and its value. Two options:

* **A new `TAG_ENUM` whose payload is an id into a member table** — one row per
  member, columns for class id, name (a string id) and value. Uniform with every
  other table here, and the collector and regions already know the shape. Adding
  the tag touches `src/compiler/types.rs:23` (`TAG_ENUM = 27`), `src/ir/tags.rs`,
  `src/ir/builtins.rs` (no builtin methods yet), `src/compiler/ir_codegen.rs`
  (`known_tag_of`, `builtin_method_kind`) and `runtime/pyib_rt.h` — the checklist
  in [`STDLIB.md` — Returning something that is not a value](STDLIB.md#returning-something-that-is-not-a-value)
  names all but the last two, which are silent.

* **A packed payload**: class ordinal in the high bits, member ordinal in the
  low. No table, no allocation, and `Color.RED` compiles to a single constant.
  Identity (`is`) is then a bare integer compare, which is exactly right, since
  members are singletons.

**Take the second.** Members are compile-time constants and there are never more
of them than the source declares, so a table buys nothing and costs an
indirection. The name and value live in static arrays the module emits, indexed
by the same ordinals — the shape `pyib_user_class_bases` in
[`src/compiler/entry.rs:537`](src/compiler/entry.rs) already uses for the MRO,
and `runtime/pyib_rt.h` holds the extern for the generated side.

Today that payload is a `double` holding a 32-bit index (the `RuntimeValue`
pair in `types.rs:762`), not a NaN-boxed `i64` — the NaN box was built,
measured and reverted (see `DESIGN.md` — *Values*). Fitting 27 tags and a 32-bit
enum id under 2^53 is safe, so the pair is the immediate, and the table-vs-pack
choice is orthogonal to boxing. If the NaN box returns, the same ordinal packs
into 46 payload bits unchanged.

What Stage 0 did for class constants it now does for members: `Color.RED` is a
`RuntimeValue { payload = packed_id as f64, tag = TAG_ENUM }` produced at the
`LOAD_ATTR` site when the receiver is `Tag::Class` (or `Top` with a unique
enum) and the member is known. `Color.RED.name` and `.value` are then
`emit_enum_attribute` branches that index static `pyib_enum_names` /
`pyib_enum_values` arrays by the unpacked member ordinal — no dispatch on the
value's *value*, only on its tag.

Then: `Color.RED`, `.name`, `.value`, `is`, `==` (members only, so
`Color.RED == 1` is `False`), `str`, `repr`, and f-string interpolation.
`==` and `is` are tag-then-payload compares; mixing an `Enum` member with a
plain value of the same tag (there is none — `TAG_ENUM` is distinct) is
therefore `False` without a string compare.

**Verify:**
```bash
python3.12 tests/run_compare.py
```
`tests/enums.py`, printing every line of the surface table above. `str` and
`repr` are the check — they are what the whole stage is measured by, exactly as
array formatting was for numpy. Include the `is` / `==` lines — they are the
predicate that the packed compare gets right and a table id that accidentally
aliasing `TAG_INT` would not.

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
map. `CRIMSON = RED` (alias by reference, not just by duplicate value) is the
same: the re-used `LOAD_ATTR` value is folded to the same packed id at compile
time, so `is` is again a single integer compare.

`Color(1)` and `Color["RED"]` are `CallStatic` sites with one argument —
`Color` is the class value (`Tag::Class`) and the call is dispatched like a
constructor, but on the *enum* tables rather than on `__init__`. The IR for
`for c in Color` is `GetIter` over a `Tag::Class` receiver whose `__iter__` is
the canonical-member array.

`Color(99)` raises `ValueError: 99 is not a valid Color`. Transcribe the
message; it names the class. **A catchable `ValueError` works today** —
`raise ValueError(...)` inside `try`/`except` compiles and catches — so raise
rather than `emit_trap`, and `Color(99)` stays catchable as CPython's is. The
message is a constant, so it must be interned via `intern_string` before the
string table freezes, exactly as the exception message texts are in
`entry.rs:707`.

`__members__` is a `MappingProxyType` in CPython, but every use pyib needs
(`list(...)`, iteration, `len`, `in`) is satisfied by a fresh `TAG_DICT` or
`TAG_LIST` view built from the full-name array. Returning a list for
`list(Color.__members__)` and an integer for `len(Color.__members__)` matches the
differential test without modelling the proxy; a program that stores
`Color.__members__` and mutates it is out of scope for the same reason pickling
is.

**Verify:**
```bash
python3.12 tests/run_compare.py
```
The alias cases carry the stage. Print `len(Color)`, `list(Color.__members__)`
and `Color.CRIMSON is Color.RED` in the same test — an implementation with one
table instead of two passes two of those three. Also print `list(Color)` and
`Color(1) is Color.RED` — the first shows canonical order (definition order, not
value order), the second shows the jump table.

---

## Stage 3 — `auto()`, `IntEnum`, `StrEnum`

`auto()` is compile-time: the next integer after the highest assigned so far,
starting at 1. It needs no runtime representation at all — resolve it in the
frontend and the rest of the compiler never learns it existed.

For `Flag`/`IntFlag` (Stage 4) `auto()` is a power of two — `1, 2, 4, 8, …` —
because the members are meant to be bit positions. The frontend must therefore
know *which* enum is being built when it folds `auto()`: an `Enum`/`IntEnum`/
`StrEnum` auto-increments, a `Flag` auto-shifts. `StrEnum` with `auto()` raises
CPython's `TypeError: auto() value must be a string` — refuse it rather than
inventing `_generate_next_value_` (Stage 5).

Implementation: `collect_classes` already walks the class body's `STORE_NAME`s in
order. Keep a `next_auto` counter per enum (reset to 1, or `1 << n` for flags)
and when a `LOAD_GLOBAL auto` + `CALL 0` + `STORE_NAME` sequence is seen,
replace the call's result with the counter's current JsonValue and bump it.
`_generate_next_value_` (Stage 5) is the hook that makes this uniform in
CPython; pyib handles `auto()` as the one blessed non-hook case and refuses the
hook itself.

`IntEnum` and `StrEnum` are where the traps from the surface table bite. A member
of one *is* an int (or a str): it compares equal to a bare `1`, adds like a
number, sorts, and indexes a list. And `str()` gives `1`, not `Pri.LOW`, while
`repr()` still gives `<Pri.LOW: 1>`.

That is a second behaviour on the same tag, so the packed payload needs a flag —
or the member's *value* is simply the payload and the enum-ness is a compile-time
fact the emitter drops after checking it. **Do not take the second.** An
`IntEnum` member that behaved as an int everywhere would make `Pri.LOW is 1`
true (it is `False` in CPython) and `Pri.LOW is Pri.LOW` indistinguishable from
`1 == 1`. Identity matters — `is` on two members of the same enum must compare
the packed id, while `==` against a bare `int` must compare the member's *value*
field. That requires the tag.

So `IntEnum`/`StrEnum` members stay `TAG_ENUM` — the same packed id Stage 1
uses — and the *operations* dispatch on the enum's kind. `==` between
`Tag::Enum(Int)` and `Tag::Int` extracts the member's value and compares it;
`+` does the same; `str()` checks the kind and returns the value's string
representation rather than `Color.RED`. `repr()` stays `<Pri.LOW: 1>` for all
kinds, branching only on the member table. `is` stays a bare payload compare
whatever the kind, so it never leaks the value.

Concretely: add `EnumKind { Plain, Int, Str }` to `ClassInfo` (or alongside
`EnumTag`), set at class-collection time from the base name, and store the
member's *value* `JsonValue` in the same static arrays Stage 1 already emits.
Arithmetic and ordering arms then emit `emit_enum_value_compare` /
`emit_enum_value_binop` that load the value field (a double for `IntEnum`, a
string id for `StrEnum`). A `StrEnum` member's value is always a string — a
numeric literal there is `ValueError` in CPython and a refusal in pyib.

**Verify:**
```bash
python3.12 tests/run_compare.py
```
Print `str()` and `repr()` for a member of each of `Enum`, `IntEnum` and
`StrEnum` in one test. They differ in exactly one of the two, which is the
property an implementation gets wrong by treating them uniformly.

```python
from enum import Enum, IntEnum, StrEnum, auto
class C(Enum): RED = 1
class P(IntEnum): LOW = 1
class S(StrEnum): A = auto()  # "a" after Stage 3 fold? Check CPython 3.12: StrEnum auto is lowercased name
print(str(C.RED), repr(C.RED))  # Color.RED  <C.RED: 1>
print(str(P.LOW), repr(P.LOW))  # 1          <P.LOW: 1>
print(str(S.A), repr(S.A))      # a          <S.A: 'a'>
print(P.LOW == 1, C.RED == 1)   # True False
print(P.LOW + 1)                # 2
```

---

## Stage 4 — `Flag` and `IntFlag`

Bitwise `|`, `&`, `^`, `~`, membership, and iteration over set bits. The values
are powers of two, so the member set of a composite is a popcount walk.
A composite's payload is still a packed id — but the *value* field is the
bitwise combination (e.g. `3` for `R|W`), not a member ordinal. `Flag` members
therefore need *both* a singleton identity (for `is`) and a value that
participates in the algebra.

How CPython squares that: `Flag` instances are members *or* composites, and a
composite is allocated on the fly yet `repr` still knows which bits to name.
pyib can stay folded: a `|` node whose operands are both `Tag::Enum(Flag)` with
known packed ids can be constant-folded to a *pseudo-member* whose value is the
OR of the operands' values and whose bitset is the union of their bits. The tag
remains `TAG_ENUM`; whether the id refers to a declared member or to a
composite is known from the value's membership in the canonical set. That is
enough for `in`, iteration, and `repr` without allocating.

The repr is the fiddly part: `<P.R|W: 3>`, with the class named once. A composite
with no matching members is `<P: 0>`. `boundary=` (`STRICT`, `CONFORM`, `EJECT`,
`KEEP`) decides what happens to a bit no member claims, and the two Flag classes
default differently — `Flag` is `STRICT`, `IntFlag` is `KEEP`. Pick one, support
it, and refuse the keyword rather than accepting it and ignoring it.

Concretely, `boundary` is a `STORE_NAME` in the class body like any other, but
with a string value (`"STRICT"` etc.). Stage 4 refuses the name `boundary` in an
enum's `STORE_NAME` arm — the error names the keyword — which is cheaper than
accepting it and silently doing `STRICT` for a program that asked for `KEEP`.

`~` on a `Flag` is masked to the bits the enum claims (again CPython's
`boundary` rule), so it needs the canonical bitset. `in` on a composite checks
`member.value & composite.value == member.value`; iteration over a composite
walks set bits in definition order.

**Verify:**
```bash
python3.12 tests/run_compare.py
```
Print the repr of every combination of a three-member flag — eight lines, and
they cover the empty case, the single case and the elision rule.

```python
from enum import Flag, IntFlag, auto
class P(Flag):
    R = auto(); W = auto(); X = auto()
for i in range(8):
    print(repr(P(i)))  # <P: 0>, <P.R: 1>, <P.W: 2>, <P.R|W: 3>, ...
print(repr(P.R | P.W)) # <P.R|W: 3> — class once
```

---

## Stage 5 — where an enum stops being static

> **Stage 5 landed.** Methods and `@property` on enums compile; the rest is
> refused by name. `def describe(self)` on a `Color(Enum)` dispatches on the
> packed `TAG_ENUM` payload the same way instance methods dispatch on
> `TAG_OBJECT` (`member_implementations` over `ClassInfo.methods` already has
> the table; only the tag and the class-id extraction are new). `@property`
> and `enum.property` are the same — `decorators_before` now parses dotted
> names (`enum.property`) so the synthetic `enum` module's `property` is
> recognised, and `emit_property_load` / `GetAttr` take the `Enum` tag.
> `_missing_`, `_generate_next_value_`, `__new__`, functional
> `Enum("Color","RED GREEN")`, `boundary=`, and subclassing an enum with
> members are refused by name (`cannot extend`, `functional enum creation`,
> `defines '_missing_'` etc.). `tests/enum_methods.py` drives the two
> supported shapes (including the `enum.property` spelling and multi-enum
> dispatch); refusal shapes are `can_emit` / `check_enum_*` traps exercised
> via `cargo run`.

Everything above folds to constants. These do not, and each is a separate
decision about whether to support it or name it:

- **Methods on an enum.** `def describe(self)` in the class body is an ordinary
  method on an ordinary receiver, and works once Stage 1 gives the receiver a
  tag. Cheap; do it. The IR path already handles this — a method's `self` is a
  `Tag::Enum` parameter, and `CallMethod` dispatches on the enum id the same way
  it dispatches on a class id (`member_implementations` over `ClassInfo.methods`
  already has the table). No new dispatch is needed; the only new fact is the
  tag, which the Stage 1 work provides.

- **`@property` on an enum**, and `enum.property`, which shadows the builtin
  inside `enum.py` itself. `enum.property` is *not* the builtin `property` — it
  is an attribute of the synthetic `enum` module that marker imports above provide
  — so the decorator check must read `decorators_before` for `"property"` *and*
  `"enum.property"` / any alias of it. The property's getter is still an ordinary
  method; Stage 0's `class_const` logic must not claim a `@property`'s
  `STORE_NAME` as a constant.

- **`_missing_`** — a hook called when lookup by value fails. Genuinely dynamic:
  it turns `Color(99)` from a compile-time error into a call. Support or refuse,
  but do not silently keep raising. Refusal is `can_emit` refusing the
  `CallStatic` site where `Color(99)` lowers (the `Construct`-like site for
  enums) when the class defines `_missing_` — check `ClassInfo.methods`
  contains `"_missing_"` and refuse by name, rather than emitting the trap that
  ignores the hook.

- **`_generate_next_value_`**, custom `__new__`, functional creation
  (`Color = Enum("Color", "RED GREEN")`), and `@unique` / `@verify`.
  The functional form takes a *runtime string* and is the one that cannot be
  folded at all. It arrives as `CallStdlib` on `enum.Enum` with a string argument,
  which `check_member` can refuse with "functional enum creation is not supported"
  — distinct from the class-form `class Color(Enum): …` that Stage 1 folds.

**Verify:** one `tests/enums_*.py` per item, and a refusal test for each item not
implemented — `tests/unguarded_errors.py` is the harness for a program that
asserts on stderr and an exit code. A refused program must exit non-zero and
mention the refused name on stderr — the same contract `pyib_print_value`'s
traps uphold, and the same harness `tests/fuzz_int_overflow.py` uses.

---

## What cannot work

- **Compiling `enum.py` itself.** It is a metaclass, `__prepare__`, descriptors
  and `__set_name__`, and pyib's class layout is decided at compile time. This is
  the opposite of `tkinter`, where compiling the real Python layer was merely
  unattractive; here it is closed. **Design the module as a compiler feature from
  the start.** The synthetic `enum` module above is the whole of that design —
  it exists so `import enum` binds, not so `enum.py` is ever read.

- **Subclassing an enum that has members.** CPython forbids it too —
  `TypeError: <enum 'Sub'> cannot extend <enum 'Color'>` — so this is a refusal
  to transcribe rather than a limitation to apologise for. Detect at
  `collect_classes` time: if any base resolves (through MRO) to a class whose
  `EnumKind` is set, the subclass's `collect_classes` entry refuses with that
  message. This is the same place `collect_exception_classes` refuses members on
  exceptions.

- **`Enum("Color", "RED GREEN")` with a computed string.** Members would have to
  exist at runtime, which is the whole design turned inside out. Refuse by name
  (`check_member` on `enum.Enum`).

- **Pickling, `copy`, and `__reduce_ex__`.** They need the module system pyib
  does not have. A `__reduce_ex__` attribute load on a `Tag::Enum` receiver is
  refused in `can_emit` the same way `__cause__` is not a plain attribute —
  `attribute_of(Tag::Enum, "__reduce_ex__")` returns `None` and the subsequent
  `could_be_object` check refuses the member.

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
`runtime/sets.c` records. Build it as `tests/fuzz_enum_order.py` that emits
`class E(Enum): ...` with 50 members, aliases at random positions, and checks
`[m.name for m in E]`, `len(E)` and `list(E.__members__)` against CPython — the
same structure as `tests/fuzz_numpy_repr.py`'s model-vs-C check, but compiled
through pyib rather than linked.

And the rule that decides ties: **an error naming the member beats a subtly
different answer.** For enums the wrong answer is nearly always a `str()` that
should have been a `repr()`, or an alias counted twice.

### Running Stage 0 alone

Stage 0 needs no enum at all; verify it without pulling Stages 1–5 in:

```bash
# should fail before Stage 0, pass after
cat > /tmp/cvar.py <<'PY'
class C:
    RED = 1
print(C.RED)
print(C().RED)
c = C(); c.RED = 9; print(c.RED); print(C.RED)
PY
cargo run -- /tmp/cvar.py 2>&1 | head
python3.12 /tmp/cvar.py
```

If both prints match, `C.RED` is no longer `'RED' on a receiver inferred as
Class` — it is a folded constant, and the instance path is shadowing correctly.
That is the signal Stage 1 can start from.
