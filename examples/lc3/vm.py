"""LC-3 user-program VM, with deterministic buffered console devices.

Words and addresses wrap to 16 bits. LEA preserves CC (UT Austin's 2023
ISA sheet). Host traps are optional; disabling them uses the trap vector table.
Supervisor state, prioritized interrupts and architectural exceptions are modeled.
Device readiness is deterministic; this is an instruction-level machine.
"""


def sext(value, bits):
    value = value & ((1 << bits) - 1)
    if value & (1 << (bits - 1)):
        return value - (1 << bits)
    return value


class LC3:
    def __init__(self):
        self.memory = [0] * 65536
        self.reg = [0] * 8
        self.pc = 0x3000
        self.cc = 2
        self.psr = 0x8002
        self.usp = 0xFDFF
        self.ssp = 0x3000
        self.reg[6] = self.usp
        self.pending_vectors = []
        self.pending_priorities = []
        self.display_delay = 0
        self.display_ready_at = 0
        self.running = True
        self.steps = 0
        self.input_buffer = ""
        self.input_pos = 0
        self.output = ""
        self.host_traps = True
        self.memory[0xFFFE] = 0x8000

    def load(self, origin, words):
        """Load without wrapping; preserve other segments, set entry PC."""
        if origin < 0 or origin > 65535 or len(words) > 65536 - origin:
            raise ValueError("LC-3 image exceeds memory")
        for word in words:
            if word < 0 or word > 65535:
                raise ValueError("LC-3 image word outside 16-bit range")
        for index in range(len(words)):
            self.memory[origin + index] = words[index]
        self.pc = origin
        self.running = True
        self.memory[0xFFFE] = 0x8000

    def feed_input(self, text):
        for char in text:
            if ord(char) > 255:
                raise ValueError("LC-3 console requires byte characters")
        self.input_buffer += text

    def get_char(self):
        if self.input_pos >= len(self.input_buffer):
            raise EOFError("LC-3 input exhausted")
        value = ord(self.input_buffer[self.input_pos])
        self.input_pos += 1
        return value

    def read(self, address):
        address = address & 65535
        if address == 0xFE00:
            status = self.memory[address] & 0x4000
            if self.input_pos < len(self.input_buffer):
                status = status | 0x8000
            return status
        if address == 0xFE02:
            # A poll with no pending key must not manufacture a character.
            if self.input_pos < len(self.input_buffer):
                self.memory[address] = self.get_char()
            return self.memory[address]
        if address == 0xFE04:
            if self.steps >= self.display_ready_at:
                return 0x8000
            return 0
        return self.memory[address]

    def write(self, address, value):
        address = address & 65535
        value = value & 65535
        if address == 0xFE00:
            self.memory[address] = value & 0x4000
            return
        self.memory[address] = value
        if address == 0xFE06:
            self.output += chr(value & 255)
            self.display_ready_at = self.steps + self.display_delay
        elif address == 0xFFFE:
            self.running = (value & 0x8000) != 0

    def set_psr(self, value):
        """Set PSR and switch R6 banks when privilege changes."""
        value = value & 0xFFFF
        if (self.psr & 0x8000) != (value & 0x8000):
            if value & 0x8000:
                self.ssp = self.reg[6]
                self.reg[6] = self.usp
            else:
                self.usp = self.reg[6]
                self.reg[6] = self.ssp
        self.psr = value
        self.cc = value & 7

    def enter_event(self, vector, priority):
        saved_psr = (self.psr & 0xFFF8) | self.cc
        self.set_psr((saved_psr & 0x78FF) | (priority << 8))
        self.reg[6] = (self.reg[6] - 1) & 65535
        self.memory[self.reg[6]] = saved_psr
        self.reg[6] = (self.reg[6] - 1) & 65535
        self.memory[self.reg[6]] = self.pc
        self.pc = self.memory[0x100 + vector]

    def request_interrupt(self, vector, priority):
        if vector < 0x80 or vector > 255 or priority < 1 or priority > 7:
            raise ValueError("LC-3 invalid interrupt request")
        self.pending_vectors.append(vector)
        self.pending_priorities.append(priority)

    def poll_interrupt(self):
        priority = (self.psr >> 8) & 7
        best = -1
        best_priority = priority
        for index in range(len(self.pending_vectors)):
            if self.pending_priorities[index] > best_priority:
                best = index
                best_priority = self.pending_priorities[index]
        keyboard = (self.read(0xFE00) & 0xC000) == 0xC000
        if keyboard and best_priority < 4:
            self.enter_event(0x80, 4)
        elif best >= 0:
            vector = self.pending_vectors.pop(best)
            self.pending_priorities.pop(best)
            self.enter_event(vector, best_priority)

    def rti(self):
        if self.psr & 0x8000:
            self.enter_event(0, (self.psr >> 8) & 7)
            return
        self.pc = self.memory[self.reg[6]]
        self.reg[6] = (self.reg[6] + 1) & 65535
        restored = self.memory[self.reg[6]]
        self.reg[6] = (self.reg[6] + 1) & 65535
        self.set_psr(restored)

    def set_reg(self, index, value):
        value = value & 65535
        self.reg[index] = value
        if value == 0:
            self.cc = 2
        elif value & 0x8000:
            self.cc = 4
        else:
            self.cc = 1

        self.psr = (self.psr & 0xFFF8) | self.cc

    def put_string(self, packed):
        address = self.reg[0]
        for count in range(65536):
            word = self.read(address)
            if word == 0:
                return
            self.output += chr(word & 255)
            if packed and (word >> 8) != 0:
                self.output += chr(word >> 8)
            address = (address + 1) & 65535
        raise ValueError("LC-3 unterminated output string")

    def trap(self, vector):
        self.reg[7] = self.pc
        if self.host_traps and vector >= 0x20 and vector <= 0x25:
            if vector == 0x20:
                self.reg[0] = self.get_char()
            elif vector == 0x21:
                self.output += chr(self.reg[0] & 255)
            elif vector == 0x22:
                self.put_string(False)
            elif vector == 0x23:
                self.output += "Enter a character: "
                self.reg[0] = self.get_char()
                self.output += chr(self.reg[0])
            elif vector == 0x24:
                self.put_string(True)
            else:
                self.write(0xFFFE, self.memory[0xFFFE] & 0x7FFF)
        else:
            self.pc = self.read(vector)

    def step(self):
        if not self.running:
            return
        self.poll_interrupt()
        instruction = self.read(self.pc)
        self.pc = (self.pc + 1) & 65535
        self.steps += 1
        opcode = instruction >> 12
        dr = (instruction >> 9) & 7
        sr1 = (instruction >> 6) & 7
        offset9 = sext(instruction, 9)
        if opcode == 0:
            if dr & self.cc:
                self.pc = (self.pc + offset9) & 65535
        elif opcode == 1 or opcode == 5:
            rhs = self.reg[instruction & 7]
            if instruction & 0x20:
                rhs = sext(instruction, 5)
            value = self.reg[sr1] + rhs
            if opcode == 5:
                value = self.reg[sr1] & rhs
            self.set_reg(dr, value)
        elif opcode == 2:
            self.set_reg(dr, self.read(self.pc + offset9))
        elif opcode == 3:
            self.write(self.pc + offset9, self.reg[dr])
        elif opcode == 4:
            # Capture BaseR before overwriting R7: JSRR R7 is legal.
            target = self.reg[sr1]
            if instruction & 0x800:
                target = (self.pc + sext(instruction, 11)) & 65535
            self.reg[7] = self.pc
            self.pc = target
        elif opcode == 6:
            self.set_reg(dr, self.read(self.reg[sr1] + sext(instruction, 6)))
        elif opcode == 7:
            self.write(self.reg[sr1] + sext(instruction, 6), self.reg[dr])
        elif opcode == 8:
            self.rti()
        elif opcode == 9:
            self.set_reg(dr, ~self.reg[sr1])
        elif opcode == 10:
            self.set_reg(dr, self.read(self.read(self.pc + offset9)))
        elif opcode == 11:
            self.write(self.read(self.pc + offset9), self.reg[dr])
        elif opcode == 12:
            self.pc = self.reg[sr1]
        elif opcode == 13:
            self.enter_event(1, (self.psr >> 8) & 7)
        elif opcode == 14:
            self.reg[dr] = (self.pc + offset9) & 65535
        else:
            self.trap(instruction & 255)

    def run(self, max_steps=1000000):
        """Budget applies to this call; exhausted execution can be resumed."""
        if max_steps < 0:
            raise ValueError("LC-3 negative instruction budget")
        count = 0
        while self.running and count < max_steps:
            self.step()
            count += 1
        if self.running:
            raise RuntimeError("LC-3 instruction budget exhausted")
        return count
