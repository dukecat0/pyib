"""Host tooling checks: assembly, OS, debugger and terminal lifecycle."""
import contextlib
import io
import os
from pathlib import Path
import pty
import termios

from assembler import assemble, disassemble, encode, number, object_bytes, tokens
from debugger import Debugger
from terminal import Terminal
from vm import LC3


def check_tools(root):
    # Every possible 16-bit word must survive disassembly/reassembly, including
    # reserved bits and opcodes, which the disassembler renders as .FILL data.
    for word in range(65536):
        parts = tokens(disassemble(word, 0x3000))
        rebuilt = number(parts[1]) if parts[0] == ".FILL" else encode(parts[0], parts[1:], 0x3000, {})
        assert rebuilt == word, (word, parts)
    hello = (root / "examples/lc3/hello.asm").read_text()
    origin, words, symbols = assemble(hello)
    assert origin == 0x3000 and words[:3] == [0xE002, 0xF022, 0xF025]
    vm = LC3()
    vm.load(origin, words)
    vm.run(100)
    assert vm.output == "Hello, LC-3!\n"
    assert object_bytes(0x3000, [0xF025]) == bytes.fromhex("3000 f025")
    # Labels, comments inside strings, escapes, forward refs, signed offsets.
    origin, words, syms = assemble('.ORIG x3000\n BR DONE\n MSG .STRINGZ "a;b\\n\\xFF" ; comment\n PTR .FILL MSG+1\n DONE ADD R0,R0,#-16\n .END')
    assert syms["MSG"] == 0x3001 and words[0] == 0x0E07
    assert words[1:6] == [97, 59, 98, 10, 255] and words[6] == 0
    assert words[-2] == 0x3002 and words[-1] == 0x1030
    for bad in [
        "ADD R0,R0,#1", ".ORIG x3000\n.END\n.FILL #1",
        ".ORIG x3000\nA .FILL #0\nA .FILL #1\n.END",
        ".ORIG x3000\nADD R8,R0,#1\n.END",
        ".ORIG x3000\nADD R0,R0,#16\n.END",
        ".ORIG x3000\nBR #256\n.END",
        ".ORIG xFFFF\n.BLKW #2\n.END",
        '.ORIG x3000\n.STRINGZ "bad\n.END',
        ".ORIG x3000\n.BLKW #-1\n.END",
        ".ORIG x3000\n.FILL MISSING\n.END",
        ".ORIG x3000\n.FILL #65536\n.END",
    ]:
        try:
            assemble(bad)
        except ValueError:
            pass
        else:
            raise AssertionError("bad assembly accepted: " + bad)
    # Every bundled OS service executes as guest instructions.
    os_origin, os_words, _ = assemble((root / "examples/lc3/os.asm").read_text())
    programs = [
        (hello, "", "Hello, LC-3!\n"),
        ('.ORIG x3000\nGETC\nOUT\nIN\nHALT\n.END', "QZ", "QEnter a character: Z"),
        ('.ORIG x3000\nLEA R0, MSG\nPUTSP\nHALT\nMSG .FILL x4241\n.FILL xFF43\n.FILL x0044\n.FILL #0\n.END', "", "ABC\xffD"),
    ]
    for text, data, output in programs:
        vm = LC3()
        vm.load(os_origin, os_words)
        origin, words, _ = assemble(text)
        vm.load(origin, words)
        vm.host_traps = False
        vm.display_delay = 3
        vm.feed_input(data)
        vm.run(10000)
        assert vm.output == output, repr(vm.output)
    vm = LC3()
    vm.load(os_origin, os_words)
    vm.load(0x3000, [0xF025])
    vm.host_traps = False
    vm.write(0xFE00, 0x4000)
    vm.feed_input("K")
    vm.run(100)
    assert vm.output == "K" and vm.psr & 0x8000
    # Symbol breakpoints and resuming a one-instruction loop.
    vm = LC3()
    origin, words, symbols = assemble('.ORIG x3000\nLOOP ADD R0,R0,#1\nBR LOOP\n.END')
    vm.load(origin, words)
    dbg = Debugger(vm, symbols)
    dbg.execute("break LOOP")
    assert "breakpoint" in dbg.execute("continue 10") and vm.steps == 0
    assert "breakpoint" in dbg.execute("continue 10") and vm.reg[0] == 1
    assert "R0=x0001" in dbg.execute("regs")
    assert "ADD R0" in dbg.execute("disasm LOOP 1")
    dbg.execute("set R0 x1234")
    assert vm.reg[0] == 0x1234
    dbg.execute("delete LOOP")
    assert "budget exhausted" in dbg.execute("continue 2")
    dbg.execute("input AB")
    assert vm.get_char() == 65
    dbg.execute("quit")
    assert dbg.quit
    # Raw byte reads do not lose bytes buffered by a TextIOWrapper.
    read_fd, write_fd = os.pipe()
    stream = os.fdopen(read_fd, "r")
    try:
        os.write(write_fd, b"AB")
        vm = LC3()
        vm.load(0x3000, [0xF020, 0xF021, 0xF020, 0xF021, 0xF025])
        capture = io.StringIO()
        with contextlib.redirect_stdout(capture), Terminal(vm, stream) as terminal:
            terminal.run(10)
        assert capture.getvalue() == "AB" and "get_char" not in vm.__dict__
    finally:
        stream.close()
        os.close(write_fd)
    # Terminal state and method overrides survive both failures and Ctrl-C.
    master, slave = pty.openpty()
    stream = os.fdopen(slave, "r")
    try:
        before = termios.tcgetattr(slave)
        for error in [RuntimeError, KeyboardInterrupt]:
            vm = LC3()
            try:
                with Terminal(vm, stream):
                    raise error("test")
            except error:
                pass
            restored = termios.tcgetattr(slave)
            # Darwin sets the kernel-maintained PENDIN bit after a mode change,
            # even if tcsetattr is called again with the exact saved attributes.
            restored[3] &= ~getattr(termios, "PENDIN", 0)
            expected = before[:]
            expected[3] &= ~getattr(termios, "PENDIN", 0)
            assert restored == expected
            assert "get_char" not in vm.__dict__
    finally:
        stream.close()
        os.close(master)
    print("Assembly round-trip (65,536 words), OS, debugger and terminal checks passed")
