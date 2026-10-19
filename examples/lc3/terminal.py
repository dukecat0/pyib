"""POSIX terminal adapter. Restore modes on normal exit, errors and Ctrl-C."""
import os
import select
import sys
import termios
import tty


class Terminal:
    def __init__(self, vm, stream=None):
        self.vm = vm
        self.stream = stream if stream is not None else sys.stdin
        self.fd = self.stream.fileno()
        self.saved = None
        self.printed = 0
        self.original_get_char = vm.get_char
        self.had_get_char = "get_char" in vm.__dict__

    def __enter__(self):
        if self.stream.isatty():
            self.saved = termios.tcgetattr(self.fd)
            try:
                tty.setcbreak(self.fd)
            except BaseException:
                termios.tcsetattr(self.fd, termios.TCSADRAIN, self.saved)
                raise
        self.vm.get_char = self.get_char
        return self

    def __exit__(self, kind, value, traceback):
        try:
            self.flush()
        finally:
            try:
                if self.saved is not None:
                    termios.tcsetattr(self.fd, termios.TCSADRAIN, self.saved)
            finally:
                if self.had_get_char:
                    self.vm.get_char = self.original_get_char
                else:
                    del self.vm.get_char

    def flush(self):
        text = self.vm.output[self.printed:]
        if text:
            sys.stdout.write(text)
            sys.stdout.flush()
            self.printed = len(self.vm.output)

    def poll(self, block=False):
        ready, _, _ = select.select([self.fd], [], [], None if block else 0)
        if ready:
            data = os.read(self.fd, 1)
            if not data:
                if block:
                    raise EOFError("LC-3 terminal input exhausted")
                return
            self.vm.feed_input(chr(data[0]))

    def get_char(self):
        if self.vm.input_pos >= len(self.vm.input_buffer):
            self.flush()
            self.poll(block=True)
        return self.original_get_char()

    def run(self, budget):
        if budget < 0:
            raise ValueError("negative instruction budget")
        for _ in range(budget):
            if not self.vm.running:
                return
            self.poll()
            self.vm.step()
            self.flush()
        if self.vm.running:
            raise RuntimeError("LC-3 instruction budget exhausted")
