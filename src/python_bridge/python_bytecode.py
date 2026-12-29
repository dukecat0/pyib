"""Adapt CPython bytecode to pyib's internal 3.12 instruction dialect.

Embedded before the extraction script; it never executes user code. Unknown
instructions stay unknown so the native lowerer can refuse them explicitly.
Offsets on newer versions reserve room for expanded instructions, including
jump targets and the half-open ranges in exception tables.
"""
import dis
import sys
from types import SimpleNamespace

SUPPORTED_VERSIONS = {(3, 12), (3, 13), (3, 14), (3, 15)}
OFFSET_STRIDE = 32 if sys.version_info >= (3, 13) else 1


# The argrepr of a LOAD_FAST that came from LOAD_FAST_CHECK: CPython could
# not prove the local assigned on every path here, so lowering checks it and
# raises UnboundLocalError. LOAD_FAST's own argrepr is otherwise unused.
UNBOUND_CHECK = "$unbound-check"


def bytecode_offset(offset):
    return offset * OFFSET_STRIDE


def contains_slice(value):
    """A constant tuple with a slice somewhere inside it."""
    return isinstance(value, tuple) and any(
        isinstance(element, slice) or contains_slice(element) for element in value)


def builds_genexpr(raw, index):
    """`CALL 0` at `index` is 3.15's genexpr construction: the function a
    `<genexpr>` code object made, then its iterable, not yet iterated."""
    if index == 0 or raw[index - 1].opname == "GET_ITER":
        return False
    start = computed_callee_start(raw, index)
    if start is None:
        return False
    position = start - 1
    while position >= 0 and raw[position].opname == "SET_FUNCTION_ATTRIBUTE":
        position -= 1
    return (position >= 1 and raw[position].opname == "MAKE_FUNCTION"
            and raw[position - 1].opname == "LOAD_CONST"
            and getattr(raw[position - 1].argval, "co_name", None) == "<genexpr>")


def computed_callee_start(raw, index):
    """Where the straight-line callee expression below `raw[index]` begins.

    3.13 pushes NULL *after* a computed callee (`xs[0](...)`, `f(a)(b)`);
    3.12 pushed it before. Walking back to the shortest run of instructions
    that leaves exactly one value finds the expression's first instruction.
    Branches and jump targets inside the run make it ambiguous: None.
    """
    net = 0
    for position in range(index - 1, -1, -1):
        instruction = raw[position]
        if instruction.opcode in dis.hasjrel or instruction.opcode in dis.hasjabs:
            return None
        if position < index - 1 and raw[position + 1].is_jump_target:
            return None
        try:
            arg = instruction.arg if instruction.opcode >= dis.HAVE_ARGUMENT else None
            net += dis.stack_effect(instruction.opcode, arg, jump=False)
        except ValueError:
            return None
        if net == 1:
            return position
        if net > 1:
            return None
    return None


def normalized_instructions(code, convert):
    raw = list(dis.get_instructions(code))
    if sys.version_info < (3, 13):
        # 3.12 checks a load that may follow a `del` or an unassigned path
        # with LOAD_FAST_CHECK; lowering reads it as a LOAD_FAST marked with
        # UNBOUND_CHECK, as it does the same instruction on later versions.
        result = []
        for instruction in raw:
            item = convert(instruction)
            if item["opname"] == "LOAD_FAST_CHECK":
                item["opname"] = "LOAD_FAST"
                item["argrepr"] = UNBOUND_CHECK
            result.append(item)
        return result

    result = []
    suppressed = set()
    if sys.version_info[:2] == (3, 13):
        # Some 3.13 releases emit redundant GET_ITERs in comprehensions.
        # Keep the first conversion (and its original exception coverage).
        for position, instruction in enumerate(raw):
            if instruction.opname != "GET_ITER":
                continue
            if position and raw[position - 1].opname == "GET_ITER":
                suppressed.add(instruction.offset)
            following = position + 1
            while following < len(raw) and raw[following].opname == "LOAD_FAST_AND_CLEAR":
                following += 1
            tail = raw[following:following + 4]
            if following > position + 1 and len(tail) == 4 and (
                    tail[0].opname == "SWAP" and tail[1].opname in {"BUILD_LIST", "BUILD_MAP", "BUILD_SET"}
                    and tail[2].opname == "SWAP" and tail[3].opname == "GET_ITER"):
                suppressed.add(tail[3].offset)
    index = 0
    while index < len(raw):
        instruction = raw[index]
        item = convert(instruction)
        item["offset"] = bytecode_offset(instruction.offset)
        op = instruction.opname
        if op in {"LOAD_GLOBAL", "LOAD_ATTR", "LOAD_SUPER_ATTR"}:
            # Analyses also scan these display names for stdlib capabilities.
            item["argrepr"] = instruction.argval

        def emit(name, arg=None, value=None, representation=""):
            result.append(dict(opname=name, arg=arg, argval=value,
                               argrepr=representation, offset=item["offset"]))
            item["offset"] += 1

        if instruction.offset in suppressed:
            emit("NOP")
        elif op in {"LOAD_NAME", "LOAD_GLOBAL", "LOAD_FAST"} and [i.opname for i in raw[index + 1:index + 5]] == [
                "COPY", "LOAD_COMMON_CONSTANT", "IS_OP", "POP_JUMP_IF_FALSE"]:
            # 3.14 guards and inlines any/all over generator expressions. Use
            # its generic call branch, preserving shadowed builtin behavior.
            target = raw[index + 4].argval
            emit("PUSH_NULL")
            item["opname"] = op
            item["arg"] = (instruction.arg & ~1) if op == "LOAD_GLOBAL" else instruction.arg
            result.append(item.copy())
            item["offset"] += 1
            emit("JUMP_FORWARD", value=bytecode_offset(target))
            suppressed.update(i.offset for i in raw[index + 1:] if i.offset <= target)
        elif op == "LOAD_SMALL_INT":
            emit("LOAD_CONST", value=instruction.arg, representation=str(instruction.arg))
        elif op == "LOAD_CONST" and isinstance(instruction.argval, slice):
            value = instruction.argval
            if value.step is None and index + 1 < len(raw) and raw[index + 1].opname == "STORE_SUBSCR":
                for bound in (value.start, value.stop):
                    emit("LOAD_CONST", value=bound, representation=repr(bound))
                item["offset"] = bytecode_offset(raw[index + 1].offset)
                emit("STORE_SLICE")
                index += 2
                continue
            bounds = (value.start, value.stop) if value.step is None else (value.start, value.stop, value.step)
            for bound in bounds:
                emit("LOAD_CONST", value=bound, representation=repr(bound))
            emit("BUILD_SLICE", len(bounds), len(bounds))
        elif op == "LOAD_CONST" and contains_slice(instruction.argval):
            # 3.14 folds a constant index tuple such as `a[:, 1]` into one
            # constant; 3.12 built it with BUILD_SLICE and BUILD_TUPLE.
            def emit_constant(value):
                if isinstance(value, slice):
                    bounds = (value.start, value.stop) if value.step is None else (
                        value.start, value.stop, value.step)
                    for bound in bounds:
                        emit_constant(bound)
                    emit("BUILD_SLICE", len(bounds), len(bounds))
                elif contains_slice(value):
                    for element in value:
                        emit_constant(element)
                    emit("BUILD_TUPLE", len(value), len(value))
                else:
                    entry = convert(SimpleNamespace(opname="LOAD_CONST", arg=None, argval=value,
                                                    argrepr=repr(value), offset=instruction.offset))
                    entry["offset"] = item["offset"]
                    result.append(entry)
                    item["offset"] += 1
            emit_constant(instruction.argval)
        elif op in {"LOAD_FAST_LOAD_FAST", "LOAD_FAST_BORROW_LOAD_FAST_BORROW",
                  "STORE_FAST_LOAD_FAST", "STORE_FAST_STORE_FAST"}:
            first, second = instruction.argval
            names = ("STORE_FAST", "STORE_FAST") if op == "STORE_FAST_STORE_FAST" else (
                "STORE_FAST" if op == "STORE_FAST_LOAD_FAST" else "LOAD_FAST", "LOAD_FAST")
            for name, arg, value in zip(names, (instruction.arg >> 4, instruction.arg & 15), (first, second)):
                if name == "LOAD_FAST" and value in code.co_cellvars + code.co_freevars:
                    name = "LOAD_CLOSURE"
                emit(name, arg, value, value)
        elif op in {"LOAD_FAST_BORROW", "LOAD_FAST_CHECK"}:
            # From 3.13 LOAD_CLOSURE is assembled as a fast load of a cell.
            if instruction.argval in code.co_cellvars + code.co_freevars:
                item["opname"] = "LOAD_CLOSURE"
            else:
                item["opname"] = "LOAD_FAST"
                if op == "LOAD_FAST_CHECK":
                    item["argrepr"] = UNBOUND_CHECK
            result.append(item)
        elif op == "LOAD_FAST" and instruction.argval in code.co_cellvars + code.co_freevars:
            item["opname"] = "LOAD_CLOSURE"
            result.append(item)
        elif op == "MAKE_FUNCTION":
            flags = 0
            while index + 1 < len(raw) and raw[index + 1].opname == "SET_FUNCTION_ATTRIBUTE":
                index += 1
                flags |= raw[index].arg
            # EraseAnnotations removes the annotate function as well as the
            # older annotations tuple. Any remaining new flag is refused.
            if flags & ~15:
                raise ValueError("unsupported function attributes: %d" % flags)
            item.update(arg=flags, argval=flags)
            result.append(item)
        elif op == "CALL_KW" and result and result[-1]["opname"] == "LOAD_CONST":
            result[-1]["opname"] = "KW_NAMES"
            item["opname"] = "CALL"
            result.append(item)
        elif (op == "PUSH_NULL" and index > 0
              and raw[index - 1].opname in {"GET_AWAITABLE", "GET_ANEXT"}
              and dis.stack_effect(dis.opmap["END_SEND"]) == -2):
            # 3.15 pushes NULL after GET_AWAITABLE/GET_ANEXT so SEND and
            # END_SEND share GET_ITER's two-slot layout. Place a None slot
            # underneath the awaitable to match GET_ITER's normalization.
            emit("LOAD_CONST", value=None, representation="None")
            emit("SWAP", 2, 2)
        elif op == "PUSH_NULL" and sys.version_info >= (3, 14) and index + 1 < len(raw) and raw[index + 1].opname == "CALL_FUNCTION_EX":
            emit("NOP")
        elif op == "PUSH_NULL" and result and result[-1]["opname"] == "LOAD_ATTR":
            result[-1]["arg"] |= 1
            emit("NOP")
        elif (op == "PUSH_NULL" and len(result) >= 4 and result[-1]["opname"] == "LOAD_SUPER_ATTR"
              and result[-4]["opname"] == "LOAD_GLOBAL" and result[-4]["argval"] == "super"):
            # 3.13 `super().f(*args)` pushes NULL after the attribute; 3.12
            # folded it into the `super` load, below the callable.
            result[-4]["arg"] |= 1
            emit("NOP")
        elif op == "PUSH_NULL" and result and result[-1]["opname"] in {"LOAD_NAME", "LOAD_FAST", "LOAD_BUILD_CLASS"}:
            # 3.13 moved NULL above the callable. Simple loads can be reordered
            # without evaluating anything twice; computed callees retain their
            # marker and are dispatched through their resulting value.
            previous = result.pop()
            item["offset"], previous["offset"] = previous["offset"], item["offset"]
            result.extend((item, previous))
        elif op == "PUSH_NULL" and (start := computed_callee_start(raw, index)) is not None:
            # Move the marker in front of the callee expression, rotating the
            # offsets so they stay sorted and a jump to the expression's start
            # still lands on its first instruction.
            first = bytecode_offset(raw[start].offset)
            split = next(i for i, entry in enumerate(result) if entry["offset"] >= first)
            moved = [item] + result[split:]
            offsets = [entry["offset"] for entry in result[split:]] + [item["offset"]]
            for entry, offset in zip(moved, offsets):
                entry["offset"] = offset
            result[split:] = moved
        elif op == "BINARY_OP" and instruction.argrepr == "[]":
            item["opname"] = "BINARY_SUBSCR"
            result.append(item)
        elif op == "COMPARE_OP":
            item["argrepr"] = instruction.argval
            result.append(item)
        elif op == "TO_BOOL":
            emit("UNARY_NOT")
            emit("UNARY_NOT")
        elif op == "CONVERT_VALUE":
            emit("FORMAT_VALUE", instruction.arg, instruction.arg)
        elif op in {"FORMAT_SIMPLE", "FORMAT_WITH_SPEC"}:
            emit("FORMAT_VALUE", 4 if op == "FORMAT_WITH_SPEC" else 0)
        elif op == "END_FOR":
            # Newer FOR_ITER leaves only the iterator on exhaustion. Its
            # following POP_TOP/POP_ITER does the cleanup that our END_FOR did.
            emit("NOP")
        elif op == "POP_ITER":
            emit("END_FOR")
            if dis.stack_effect(dis.opmap["GET_ITER"]) == 1:
                emit("POP_TOP")
        elif (op == "GET_ITER" and code.co_name == "<genexpr>" and index + 1 < len(raw)
              and raw[index + 1].opname == "RETURN_GENERATOR"):
            # 3.15 takes a genexpr's iterator inside it, before the generator
            # exists; the call site below takes it instead, eagerly, as 3.12
            # did. Only the extra iterator slot stays.
            if dis.stack_effect(dis.opmap["GET_ITER"]) == 1:
                emit("LOAD_CONST", value=None, representation="None")
                emit("SWAP", 2, 2)
            else:
                emit("NOP")
        elif op == "CALL" and instruction.arg == 0 and builds_genexpr(raw, index):
            emit("GET_ITER")
            result.append(item)
        elif op == "GET_ITER" and dis.stack_effect(dis.opmap["GET_ITER"]) == 1:
            # Early 3.15 builds keep an iterator function pointer beside the
            # iterator. Preserve that slot as None so depths, swaps and handler
            # unwinds remain faithful without exposing a C pointer to the IR.
            emit("LOAD_CONST", value=None, representation="None")
            emit("SWAP", 2, 2)
            emit("GET_ITER")
        elif op == "END_SEND" and dis.stack_effect(dis.opmap["END_SEND"]) == -2:
            # 3.15's yield-from iterator has the GET_ITER slot above under it
            # too; END_SEND drops both. Keep the value, drop the extra slot.
            emit("END_SEND")
            emit("SWAP", 2, 2)
            emit("POP_TOP")
        elif op == "NOT_TAKEN":
            emit("NOP")
        elif op == "COPY" and instruction.arg == 1 and [i.opname for i in raw[index:index + 6]] == [
                "COPY", "LOAD_SPECIAL", "SWAP", "SWAP", "LOAD_SPECIAL", "CALL"]:
            # The 3.14 context-manager prologue retains both __exit__/__aexit__
            # and its receiver. BEFORE_WITH/BEFORE_ASYNC_WITH plus a copy gives
            # the lowerer those slots.
            args = [i.arg for i in raw[index:index + 6]]
            if args == [1, 1, 2, 3, 0, 0]:
                emit("BEFORE_WITH")
            elif args == [1, 3, 2, 3, 2, 0]:
                emit("BEFORE_ASYNC_WITH")
            else:
                raise ValueError("unsupported context-manager prologue")
            emit("COPY", 1, 1)
            for following in raw[index + 1:index + 6]:
                result.append(dict(opname="NOP", arg=None, argval=None,
                                   argrepr="", offset=bytecode_offset(following.offset)))
            index += 5
        elif op == "WITH_EXCEPT_START" and sys.version_info >= (3, 14):
            # The prologue above keeps two slots under the handler where 3.12
            # kept one, so the manager sits five deep rather than four.
            item.update(arg=5, argval=5)
            result.append(item)
        elif op == "LOAD_COMMON_CONSTANT" and instruction.argrepr == "AssertionError":
            emit("LOAD_ASSERTION_ERROR")
        elif op == "LOAD_COMMON_CONSTANT" and (
                instruction.argval is None or type(instruction.argval) in {bool, int, float, str}
                ) and instruction.argrepr == repr(instruction.argval):
            # 3.15 moved None, '', True, False and -1 out of co_consts.
            # dis resolves their actual values; numeric opargs index a
            # version-specific table and must never be treated as literals.
            # Older dis versions expose callable constants as table indices;
            # their display name distinguishes them from literal integers.
            emit("LOAD_CONST", value=instruction.argval, representation=repr(instruction.argval))
        elif op == "CALL_FUNCTION_EX" and sys.version_info >= (3, 14):
            # 3.14 always puts a kwargs slot on top (None when absent).
            if raw[index - 1].opname == "PUSH_NULL":
                item.update(arg=0, argval=0)
            elif result and result[-1]["opname"] == "LOAD_CONST" and result[-1]["argval"] is None:
                result[-1]["opname"] = "NOP"
                item.update(arg=0, argval=0)
            else:
                item.update(arg=1, argval=1)
            result.append(item)
        else:
            if op in {"FOR_ITER", "SEND"} or "JUMP" in op:
                item["argval"] = bytecode_offset(instruction.argval)
            result.append(item)
        index += 1
    return result
