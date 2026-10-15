# Kept in pyib's Python subset; the harness runs these under all backends.
from vm import LC3, sext


def run_cases():
    assert sext(31, 5) == -1
    assert sext(16, 5) == -16
    assert sext(15, 5) == 15
    assert sext(32, 5) == 0
    vm = LC3()
    # ADD immediate/register, AND immediate/register, NOT and CC.
    vm.load(0x3000, [0x103F, 0x1221, 0x1401, 0x5630, 0x5801, 0x9A3F, 0xF025])
    vm.step()
    assert vm.reg[0] == 65535 and vm.cc == 4
    vm.step()
    assert vm.reg[1] == 0 and vm.cc == 2
    vm.step()
    assert vm.reg[2] == 65535 and vm.cc == 4
    vm.step()
    assert vm.reg[3] == 65520
    vm.step()
    assert vm.reg[4] == 0 and vm.cc == 2
    vm.step()
    assert vm.reg[5] == 0 and vm.cc == 2
    vm.step()
    assert not vm.running and vm.reg[7] == 0x3007
    steps = vm.steps
    vm.step()
    assert vm.steps == steps

    # Each possible branch mask against each condition code, signed offset.
    for cc in [1, 2, 4]:
        for mask in range(8):
            vm.cc = cc
            vm.load(0x3000, [(mask << 9) | 0x1FE])
            vm.step()
            expected = 0x3001
            if mask & cc:
                expected = 0x2FFF
            assert vm.pc == expected

    # Negative PC-relative offset and wrap at the end of address space.
    vm.load(0xFFFF, [0x103F])
    vm.reg[0] = 1
    vm.step()
    assert vm.pc == 0 and vm.reg[0] == 0 and vm.cc == 2
    vm.memory[0] = 0x21FE  # LD R0, #-2 -> xFFFF
    vm.step()
    assert vm.reg[0] == 0x103F
    vm.memory[0] = 0xE3FE  # LEA R1, #-2; preserves CC
    vm.pc = 0
    vm.cc = 4
    vm.step()
    assert vm.reg[1] == 65535 and vm.cc == 4

    vm = LC3()
    # ST, LD, STI, LDI, STR and LDR, including negative base offsets.
    vm.load(0x3000, [0x3007, 0x2206, 0xB006, 0xA405, 0x707F, 0x667F, 0xF025,
                     0, 0, 0x4000])
    vm.reg[0] = 0xBEEF
    vm.reg[1] = 0x4100
    vm.step()
    assert vm.memory[0x3008] == 0xBEEF and vm.cc == 2
    vm.step()
    assert vm.reg[1] == 0xBEEF and vm.cc == 4
    vm.step()
    assert vm.memory[0x4000] == 0xBEEF
    vm.step()
    assert vm.reg[2] == 0xBEEF
    vm.reg[1] = 0x4100
    vm.step()
    assert vm.memory[0x40FF] == 0xBEEF
    vm.step()
    assert vm.reg[3] == 0xBEEF

    # JSR/RET, negative JSR, and JSRR R7 aliasing.
    vm.load(0x3000, [0x4801, 0xF025, 0xC1C0])
    vm.step()
    assert vm.pc == 0x3002 and vm.reg[7] == 0x3001
    vm.step()
    assert vm.pc == 0x3001
    vm.load(0x3000, [0x4FFE])
    vm.step()
    assert vm.pc == 0x2FFF and vm.reg[7] == 0x3001
    vm.load(0x3000, [0x41C0])
    vm.reg[7] = 0x4567
    vm.step()
    assert vm.pc == 0x4567 and vm.reg[7] == 0x3001

    # GETC, OUT, IN, PUTS, PUTSP and HALT.
    vm = LC3()
    vm.feed_input("az")
    vm.load(0x3000, [0xF020, 0xF021, 0xF023, 0xF025])
    assert vm.run(4) == 4
    assert vm.output == "aEnter a character: z"
    assert vm.reg[0] == 122 and vm.reg[7] == 0x3004
    assert vm.read(0xFFFE) == 0
    vm = LC3()
    vm.load(0x3000, [0xE002, 0xF022, 0xF025, 72, 105, 0])
    vm.run(3)
    assert vm.output == "Hi"
    vm.load(0x3000, [0xE002, 0xF024, 0xF025, 0x4241, 0x43, 0])
    vm.run(3)
    assert vm.output == "HiABC"

    # Raw vector dispatch for custom traps, also for standard vectors if disabled.
    vm = LC3()
    vm.load(0x3000, [0xF030])
    vm.memory[0x30] = 0x4000
    vm.step()
    assert vm.pc == 0x4000 and vm.reg[7] == 0x3001
    vm.host_traps = False
    vm.load(0x3000, [0xF025])
    vm.memory[0x25] = 0x4100
    vm.step()
    assert vm.pc == 0x4100 and vm.running

    # Buffered keyboard polling, display and machine control.
    vm = LC3()
    assert vm.read(0xFE00) == 0
    vm.feed_input("XY")
    assert vm.read(0xFE00) == 0x8000
    assert vm.read(0xFE00) == 0x8000
    assert vm.read(0xFE02) == 88
    assert vm.read(0xFE02) == 89
    assert vm.read(0xFE00) == 0
    assert vm.read(0xFE02) == 89
    assert vm.read(0xFE04) == 0x8000
    vm.write(0xFE06, 0x141)
    assert vm.output == "A"
    vm.write(0x10010, -1)
    assert vm.memory[0x10] == 65535
    vm.write(0xFFFE, 0)
    assert not vm.running

    # Bounded runs resume; bad images fail before modifying memory.
    vm = LC3()
    vm.load(0x3000, [0x0FFF])
    caught = False
    try:
        vm.run(5)
    except RuntimeError:
        caught = True
    assert caught and vm.steps == 5 and vm.running
    caught = False
    try:
        vm.run(-1)
    except ValueError:
        caught = True
    assert caught
    vm.memory[0x3000] = 0xF025
    assert vm.run(1) == 1
    for origin in [-1, 65536, 65535]:
        caught = False
        try:
            vm.load(origin, [0, 0])
        except ValueError:
            caught = True
        assert caught
    caught = False
    try:
        vm.load(0, [1, 65536])
    except ValueError:
        caught = True
    assert caught and vm.memory[0] == 0
    # Privilege violation and illegal opcode enter architectural vectors.
    for instruction in [0x8000, 0xD000]:
        vm = LC3()
        vm.load(0x3000, [instruction])
        vector = 0
        if instruction == 0xD000:
            vector = 1
        vm.memory[0x100 + vector] = 0x4000
        vm.step()
        assert vm.pc == 0x4000 and vm.psr == 2
        assert vm.reg[6] == 0x2FFE and vm.usp == 0xFDFF
        assert vm.memory[0x2FFE] == 0x3001 and vm.memory[0x2FFF] == 0x8002
        vm.memory[0x4000] = 0x8000
        vm.step()
        assert vm.pc == 0x3001 and vm.psr == 0x8002
        assert vm.reg[6] == 0xFDFF and vm.ssp == 0x3000
    # Keyboard interrupt entry preserves PC, PSR and CC; handler consumes data.
    vm = LC3()
    vm.load(0x3000, [0xF025])
    vm.memory[0x180] = 0x4000
    vm.memory[0x4000] = 0x6040  # LDR R0, R1, #0 (KBDR)
    vm.memory[0x4001] = 0x8000
    vm.reg[1] = 0xFE02
    vm.write(0xFE00, 0x4000)
    vm.feed_input("K")
    vm.step()
    assert vm.pc == 0x4001 and vm.reg[0] == 75
    assert (vm.psr & 0x8700) == 0x0400
    vm.step()
    assert vm.pc == 0x3000 and vm.psr == 0x8002
    vm.step()
    assert not vm.running
    # Higher priority interrupts nest; masked requests stay pending.
    vm = LC3()
    vm.load(0x3000, [0xF025])
    vm.memory[0x181] = 0x4000
    vm.memory[0x182] = 0x4100
    vm.memory[0x4000] = 0
    vm.memory[0x4001] = 0x8000
    vm.memory[0x4100] = 0
    vm.memory[0x4101] = 0x8000
    vm.request_interrupt(0x81, 3)
    vm.step()
    assert vm.pc == 0x4001 and vm.reg[6] == 0x2FFE
    vm.request_interrupt(0x82, 6)
    vm.step()
    assert vm.pc == 0x4101 and vm.reg[6] == 0x2FFC
    vm.step()
    assert vm.pc == 0x4001 and ((vm.psr >> 8) & 7) == 3
    vm.step()
    assert vm.pc == 0x3000 and vm.reg[6] == 0xFDFF
    # Requests at or below PSR priority wait until the mask is lowered.
    vm = LC3()
    vm.load(0x3000, [0, 0xF025])
    vm.memory[0x181] = 0x4000
    vm.memory[0x4000] = 0
    vm.set_psr(0x8502)
    vm.request_interrupt(0x81, 3)
    vm.step()
    assert vm.pc == 0x3001 and len(vm.pending_vectors) == 1
    vm.set_psr(0x8002)
    vm.step()
    assert vm.pc == 0x4001 and len(vm.pending_vectors) == 0
    caught = False
    try:
        vm.request_interrupt(0x7F, 4)
    except ValueError:
        caught = True
    assert caught
    vm.display_delay = 2
    vm.write(0xFE06, 65)
    assert vm.read(0xFE04) == 0
    vm.steps += 2
    assert vm.read(0xFE04) == 0x8000
    vm = LC3()
    vm.load(0x3000, [0xF020])
    caught = False
    try:
        vm.step()
    except EOFError:
        caught = True
    assert caught
    caught = False
    try:
        vm.feed_input("\u0100")
    except ValueError:
        caught = True
    assert caught
    # Differential arithmetic oracle: do not use VM helpers to compute results.
    seed = 12345
    vm = LC3()
    for case in range(128):
        seed = (seed * 25173 + 13849) % 65536
        lhs = seed
        seed = (seed * 25173 + 13849) % 65536
        rhs = seed
        for opcode in [1, 5]:
            for immediate in [0, 1]:
                vm.reg[1] = lhs
                vm.reg[2] = rhs
                operand = rhs
                instruction = (opcode << 12) | (1 << 6) | 2
                if immediate:
                    raw = rhs % 32
                    operand = raw
                    if raw >= 16:
                        operand = raw - 32
                    instruction = (opcode << 12) | (1 << 6) | 32 | raw
                expected = (lhs + operand) % 65536
                if opcode == 5:
                    expected = lhs & operand
                vm.memory[0x3000] = instruction
                vm.pc = 0x3000
                vm.step()
                assert vm.reg[0] == expected
                expected_cc = 1
                if expected == 0:
                    expected_cc = 2
                elif expected >= 32768:
                    expected_cc = 4
                assert vm.cc == expected_cc
    print("LC-3 instruction, device and error checks passed")


run_cases()
