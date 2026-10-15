"""Interactive LC-3 debugger; commands are also usable from tests/scripts."""
from assembler import disassemble, number


class Debugger:
    def __init__(self, vm, symbols=None):
        self.vm = vm
        self.symbols = symbols or {}
        self.breakpoints = set()
        self.stopped_at_breakpoint = False
        self.quit = False

    def address(self, text):
        if text.upper() in self.symbols:
            return self.symbols[text.upper()]
        value = number(text)
        if value < 0 or value > 65535:
            raise ValueError("address outside memory")
        return value

    def registers(self):
        fields = ["R" + str(i) + "=x" + format(v, "04X") for i, v in enumerate(self.vm.reg)]
        psr = (self.vm.psr & 0xFFF8) | self.vm.cc
        return " ".join(fields) + "\nPC=x" + format(self.vm.pc, "04X") + " PSR=x" + format(psr, "04X") + " steps=" + str(self.vm.steps)

    def location(self):
        return "x" + format(self.vm.pc, "04X") + ": " + disassemble(self.vm.memory[self.vm.pc], self.vm.pc)

    def resume(self, budget):
        if budget < 0:
            raise ValueError("negative instruction budget")
        # Continuing from a breakpoint executes that instruction once. A later
        # visit to the same address still stops, including a one-instruction loop.
        skip = self.stopped_at_breakpoint and self.vm.pc in self.breakpoints
        self.stopped_at_breakpoint = False
        for _ in range(budget):
            if not self.vm.running:
                return "halted"
            if self.vm.pc in self.breakpoints and not skip:
                self.stopped_at_breakpoint = True
                return "breakpoint: " + self.location()
            skip = False
            self.vm.step()
        return "budget exhausted: " + self.location() if self.vm.running else "halted"

    def execute(self, command):
        parts = command.split()
        if not parts:
            return ""
        op = parts[0].lower()
        args = parts[1:]
        if op in ["h", "help"]:
            return "step [N]; continue [N]; regs; mem ADDRESS [N]; disasm ADDRESS [N]; break ADDRESS; delete ADDRESS; breaks; set REGISTER VALUE; input TEXT; output; quit"
        if op in ["q", "quit"]:
            self.quit = True
            return ""
        if op in ["r", "regs"]:
            return self.registers()
        if op in ["s", "step"]:
            count = number(args[0]) if args else 1
            if count < 0:
                raise ValueError("negative step count")
            for _ in range(count):
                self.vm.step()
            self.stopped_at_breakpoint = False
            return self.location() if self.vm.running else "halted"
        if op in ["c", "continue"]:
            return self.resume(number(args[0]) if args else 1000000)
        if op in ["b", "break", "delete"]:
            if len(args) != 1:
                raise ValueError(op + " requires an address or symbol")
            address = self.address(args[0])
            if op == "delete":
                self.breakpoints.discard(address)
            else:
                self.breakpoints.add(address)
            return "x" + format(address, "04X")
        if op == "breaks":
            return " ".join("x" + format(a, "04X") for a in sorted(self.breakpoints))
        if op in ["m", "mem", "d", "disasm"]:
            if not args or len(args) > 2:
                raise ValueError(op + " requires an address and optional count")
            address = self.address(args[0])
            count = number(args[1]) if len(args) == 2 else 8
            if count < 0 or count > 65536:
                raise ValueError("count outside memory size")
            rows = []
            for i in range(count):
                at = (address + i) & 65535
                row = "x" + format(at, "04X") + ": x" + format(self.vm.memory[at], "04X")
                if op in ["d", "disasm"]:
                    row += "  " + disassemble(self.vm.memory[at], at)
                rows.append(row)
            return "\n".join(rows)
        if op == "set":
            if len(args) != 2:
                raise ValueError("set requires a register and value")
            target = args[0].upper()
            value = self.address(args[1])
            if target == "PC":
                self.vm.pc = value
            elif target == "PSR":
                self.vm.set_psr(value)
            elif len(target) == 2 and target[0] == "R" and target[1] in "01234567":
                self.vm.reg[int(target[1])] = value
            else:
                raise ValueError("unknown register")
            self.stopped_at_breakpoint = False
            return self.registers()
        if op == "input":
            self.vm.feed_input(command.partition(" ")[2])
            return ""
        if op == "output":
            return self.vm.output
        raise ValueError("unknown debugger command; use help")

    def interact(self):
        print(self.location())
        while not self.quit:
            try:
                result = self.execute(input("lc3> "))
                if result:
                    print(result)
            except EOFError:
                return
            except (ValueError, RuntimeError) as error:
                print("error:", error)
