"""Two-pass LC-3 assembler and disassembler, without external packages."""
from vm import sext

TRAPS = {"GETC": 0x20, "OUT": 0x21, "PUTS": 0x22,
         "IN": 0x23, "PUTSP": 0x24, "HALT": 0x25}
OPS = {"ADD", "AND", "NOT", "LD", "LDI", "LDR", "LEA", "ST", "STI",
       "STR", "JSR", "JSRR", "JMP", "RET", "RTI", "TRAP", "NOP"}
DIRECTIVES = {".ORIG", ".END", ".FILL", ".BLKW", ".STRINGZ"}


def is_operation(text):
    name = text.upper()
    return name in OPS or name in TRAPS or name in DIRECTIVES or (
        name.startswith("BR") and all(c in "NZP" for c in name[2:]))


def tokens(line):
    """Preserve quoted strings and semicolons inside them."""
    out = []
    current = ""
    quoted = False
    escaped = False
    for c in line:
        if quoted:
            current += c
            if escaped:
                escaped = False
            elif c == "\\":
                escaped = True
            elif c == '"':
                quoted = False
        elif c == ";":
            break
        elif c == '"':
            if current:
                raise ValueError("unexpected quote")
            quoted = True
            current = c
        elif c in " \t\r,":
            if current:
                out.append(current)
                current = ""
        else:
            current += c
    if quoted:
        raise ValueError("unterminated string")
    if current:
        out.append(current)
    return out


def number(text):
    value = text.lower()
    if value.startswith("#"):
        return int(value[1:], 10)
    if value.startswith("x"):
        return int(value[1:], 16)
    if value.startswith("b"):
        return int(value[1:], 2)
    return int(value, 0)


def expression(text, symbols):
    name = text.upper()
    if name in symbols:
        return symbols[name]
    # A single symbol +/- integer is enough for labels with word offsets.
    for index in range(1, len(text)):
        if text[index] in "+-" and text[:index].upper() in symbols:
            offset = number(text[index + 1:])
            if text[index] == "-":
                offset = -offset
            return symbols[text[:index].upper()] + offset
    return number(text)


def string_value(text):
    if len(text) < 2 or text[0] != '"' or text[-1] != '"':
        raise ValueError(".STRINGZ requires a quoted string")
    out = []
    index = 1
    while index < len(text) - 1:
        c = text[index]
        index += 1
        if c == "\\":
            if index >= len(text) - 1:
                raise ValueError("incomplete string escape")
            c = text[index]
            index += 1
            escapes = {"n": 10, "r": 13, "t": 9, "0": 0, "\\": 92, '"': 34}
            if c == "x":
                if index + 2 > len(text) - 1:
                    raise ValueError("incomplete hexadecimal escape")
                out.append(int(text[index:index + 2], 16))
                index += 2
            elif c in escapes:
                out.append(escapes[c])
            else:
                raise ValueError("unsupported string escape")
        else:
            if ord(c) > 255:
                raise ValueError("LC-3 strings require byte characters")
            out.append(ord(c))
    return out + [0]


def register(text):
    if len(text) != 2 or text[0].upper() != "R" or text[1] not in "01234567":
        raise ValueError("expected register R0 through R7")
    return int(text[1])


def signed(value, bits):
    if value < -(1 << (bits - 1)) or value >= (1 << (bits - 1)):
        raise ValueError("operand does not fit signed " + str(bits) + " bits")
    return value & ((1 << bits) - 1)


def relative(text, symbols, pc, bits):
    # A numeric operand is already a displacement; a symbol is an address.
    symbolic = text.upper() in symbols or any(
        text[:i].upper() in symbols for i in range(1, len(text)) if text[i] in "+-")
    value = expression(text, symbols)
    if symbolic:
        value = sext((value - pc - 1) & 65535, 16)
    return signed(value, bits)


def encode(op, args, pc, symbols):
    expected = 1
    if op in ["ADD", "AND", "LDR", "STR"]:
        expected = 3
    elif op in ["NOT", "LD", "LDI", "LEA", "ST", "STI"]:
        expected = 2
    elif op in TRAPS or op in ["RET", "RTI", "NOP"]:
        expected = 0
    if len(args) != expected:
        raise ValueError(op + " expects " + str(expected) + " operands")
    if op in TRAPS:
        return 0xF000 | TRAPS[op]
    if op == "RET":
        return 0xC1C0
    if op == "RTI":
        return 0x8000
    if op == "NOP":
        return 0
    if op.startswith("BR"):
        suffix = op[2:] or "NZP"
        if len(set(suffix)) != len(suffix):
            raise ValueError("duplicate branch condition")
        mask = (4 if "N" in suffix else 0) | (2 if "Z" in suffix else 0) | (1 if "P" in suffix else 0)
        return (mask << 9) | relative(args[0], symbols, pc, 9)
    if op in ["ADD", "AND"]:
        value = (0x1000 if op == "ADD" else 0x5000) | (register(args[0]) << 9) | (register(args[1]) << 6)
        if args[2].upper().startswith("R"):
            return value | register(args[2])
        return value | 0x20 | signed(expression(args[2], symbols), 5)
    if op == "NOT":
        return 0x903F | (register(args[0]) << 9) | (register(args[1]) << 6)
    if op in ["LD", "ST", "LDI", "STI", "LEA"]:
        opcode = {"LD": 2, "ST": 3, "LDI": 10, "STI": 11, "LEA": 14}[op]
        return (opcode << 12) | (register(args[0]) << 9) | relative(args[1], symbols, pc, 9)
    if op in ["LDR", "STR"]:
        return ((6 if op == "LDR" else 7) << 12) | (register(args[0]) << 9) | (register(args[1]) << 6) | signed(expression(args[2], symbols), 6)
    if op == "JSR":
        return 0x4800 | relative(args[0], symbols, pc, 11)
    if op in ["JSRR", "JMP"]:
        return (0x4000 if op == "JSRR" else 0xC000) | (register(args[0]) << 6)
    if op == "TRAP":
        value = expression(args[0], symbols)
        if value < 0 or value > 255:
            raise ValueError("trap vector outside x00 through xFF")
        return 0xF000 | value
    raise ValueError("unknown operation " + op)


def assemble(text):
    symbols = {}
    records = []
    origin = -1
    pc = 0
    ended = False
    for line_number, line in enumerate(text.splitlines(), 1):
        try:
            parts = tokens(line)
            if not parts:
                continue
            if ended:
                raise ValueError("content after .END")
            label = ""
            if parts[0].endswith(":") or not is_operation(parts[0]):
                label = parts.pop(0).rstrip(":").upper()
                if not label or not label[0].isalpha() or not all(c.isalnum() or c == "_" for c in label):
                    raise ValueError("invalid label")
                if label in symbols or is_operation(label):
                    raise ValueError("duplicate or reserved label " + label)
                if origin < 0:
                    raise ValueError("label before .ORIG")
                symbols[label] = pc
            if not parts:
                continue
            op = parts[0].upper()
            args = parts[1:]
            if not is_operation(op):
                raise ValueError("unknown operation " + op)
            if op == ".ORIG":
                if origin >= 0 or len(args) != 1:
                    raise ValueError("exactly one .ORIG is required")
                origin = number(args[0])
                if origin < 0 or origin > 65535:
                    raise ValueError("origin outside memory")
                pc = origin
                continue
            if origin < 0:
                raise ValueError("missing .ORIG")
            if op == ".END":
                if args:
                    raise ValueError(".END takes no operands")
                ended = True
                continue
            size = 1
            if op in [".FILL", ".BLKW", ".STRINGZ"] and len(args) != 1:
                raise ValueError(op + " requires one operand")
            if op == ".BLKW":
                size = number(args[0])
                if size < 0:
                    raise ValueError("negative .BLKW")
            elif op == ".STRINGZ":
                size = len(string_value(args[0]))
            if pc + size > 65536:
                raise ValueError("image exceeds memory")
            records.append((line_number, pc, op, args))
            pc += size
        except ValueError as error:
            raise ValueError("line " + str(line_number) + ": " + str(error)) from error
    if origin < 0 or not ended:
        raise ValueError("assembly requires .ORIG and .END")
    words = []
    for line_number, pc, op, args in records:
        try:
            if op == ".STRINGZ":
                words.extend(string_value(args[0]))
            elif op == ".BLKW":
                words.extend([0] * number(args[0]))
            elif op == ".FILL":
                value = expression(args[0], symbols)
                if value < -32768 or value > 65535:
                    raise ValueError(".FILL outside 16-bit range")
                words.append(value & 65535)
            else:
                words.append(encode(op, args, pc, symbols))
        except ValueError as error:
            raise ValueError("line " + str(line_number) + ": " + str(error)) from error
    return origin, words, symbols


def disassemble(word, address=0):
    """Emit assembly that round-trips, preserving noncanonical encodings as data."""
    word &= 65535
    op = word >> 12
    dr = "R" + str((word >> 9) & 7)
    sr = "R" + str((word >> 6) & 7)
    text = ".FILL x" + format(word, "04X")
    if op == 0:
        mask = (word >> 9) & 7
        if mask:
            suffix = ("N" if mask & 4 else "") + ("Z" if mask & 2 else "") + ("P" if mask & 1 else "")
            text = "BR" + suffix + " #" + str(sext(word, 9))
        elif word == 0:
            text = "NOP"
    elif op in [1, 5]:
        if word & 32:
            rhs = "#" + str(sext(word, 5))
        else:
            rhs = "R" + str(word & 7)
        text = ("ADD" if op == 1 else "AND") + " " + dr + ", " + sr + ", " + rhs
    elif op in [2, 3, 10, 11, 14]:
        name = {2: "LD", 3: "ST", 10: "LDI", 11: "STI", 14: "LEA"}[op]
        text = name + " " + dr + ", #" + str(sext(word, 9))
    elif op == 4:
        text = "JSR #" + str(sext(word, 11)) if word & 0x800 else "JSRR " + sr
    elif op in [6, 7]:
        text = ("LDR" if op == 6 else "STR") + " " + dr + ", " + sr + ", #" + str(sext(word, 6))
    elif op == 8:
        text = "RTI"
    elif op == 9:
        text = "NOT " + dr + ", " + sr
    elif op == 12:
        text = "RET" if word == 0xC1C0 else "JMP " + sr
    elif op == 15:
        text = "TRAP x" + format(word & 255, "02X")
    parts = tokens(text)
    if parts[0] != ".FILL" and encode(parts[0], parts[1:], address, {}) != word:
        return ".FILL x" + format(word, "04X")
    return text


def object_bytes(origin, words):
    return b"".join(int(word).to_bytes(2, "big") for word in [origin] + words)
