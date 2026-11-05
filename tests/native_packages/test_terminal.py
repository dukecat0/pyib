"""Native terminal operations under pipes and a real pseudo-terminal."""
import errno
import os
from pathlib import Path
import select
import subprocess
import sys
import unittest

from test_packages import PYIB, ROOT, temporary_directory


@unittest.skipUnless(PYIB.exists() and sys.platform != "win32", "requires a Linux/macOS pyib build")
class Terminal(unittest.TestCase):
    def setUp(self):
        self.tmp = temporary_directory()
        self.addCleanup(self.tmp.cleanup)
        self.root = Path(self.tmp.name)
        self.env = dict(os.environ, PYIB_PYTHON=sys.executable, PYIB_STRICT="1", PYIB_FRONTEND="bytecode")

    def commands(self, script):
        for mode in ("archive", "bitcode"):
            env = dict(self.env)
            env.pop("PYIB_NO_BITCODE", None)
            env.pop("PYIB_JIT_BITCODE", None)
            if mode == "archive":
                env["PYIB_NO_BITCODE"] = "1"
            else:
                env["PYIB_JIT_BITCODE"] = "1"
            binary = self.root / ("terminal-" + mode)
            built = subprocess.run([str(PYIB), str(script), str(binary)], env=env,
                                   capture_output=True, timeout=60)
            self.assertEqual(built.returncode, 0, built.stderr)
            yield [str(binary)], dict(env, PATH="/nonexistent", PYIB_PYTHON="/nonexistent")
            if not os.environ.get("PYIB_SANITIZE"):
                yield [str(PYIB), "--jit", str(script)], env

    def test_pipe_output_matches_python(self):
        script = ROOT / "tests/cases/terminal_streams.py"
        expected = subprocess.run([sys.executable, str(script)], capture_output=True, timeout=10)
        for command, env in self.commands(script):
            with self.subTest(command=command, bitcode=env.get("PYIB_JIT_BITCODE")):
                actual = subprocess.run(command, env=env, capture_output=True, timeout=60)
                self.assertEqual((actual.returncode, actual.stdout, actual.stderr),
                                 (expected.returncode, expected.stdout, expected.stderr))

    def test_isatty_observes_the_actual_terminal(self):
        script = self.root / "tty.py"
        script.write_text('import sys\nprint(sys.stdout.isatty(), sys.stderr.isatty())\n')
        for command, env in self.commands(script):
            with self.subTest(command=command):
                master, slave = os.openpty()
                try:
                    proc = subprocess.Popen(command, env=env, stdout=slave, stderr=slave)
                    # macOS can discard unread PTY output when the last slave
                    # descriptor closes. Keep our copy alive until the bounded
                    # fixture exits and its output has been drained.
                    try:
                        self.assertEqual(proc.wait(timeout=60), 0)
                        data = b""
                        while select.select([master], [], [], 0)[0]:
                            try:
                                chunk = os.read(master, 4096)
                            except OSError as error:
                                if error.errno == errno.EIO:
                                    break
                                raise
                            if not chunk:
                                break
                            data += chunk
                        self.assertEqual(data.replace(b"\r\n", b"\n"), b"True True\n")
                    finally:
                        if proc.poll() is None:
                            proc.kill()
                            proc.wait()
                finally:
                    os.close(master)
                    if slave is not None:
                        os.close(slave)

    def test_flush_makes_output_available_before_exit(self):
        script = self.root / "flush.py"
        script.write_text('import sys\nsys.stdout.write("ready")\nsys.stdout.flush()\nprint(input())\n')
        for command, env in self.commands(script):
            with self.subTest(command=command):
                proc = subprocess.Popen(command, env=env, stdin=subprocess.PIPE,
                                        stdout=subprocess.PIPE, stderr=subprocess.PIPE)
                try:
                    readable, _, _ = select.select([proc.stdout], [], [], 30)
                    self.assertTrue(readable, "flush did not expose output while waiting for input")
                    self.assertEqual(os.read(proc.stdout.fileno(), 5), b"ready")
                    out, err = proc.communicate(b"done\n", timeout=10)
                    self.assertEqual((proc.returncode, out, err), (0, b"done\n", b""))
                finally:
                    if proc.poll() is None:
                        proc.kill()
                        proc.communicate()
                    for stream in (proc.stdin, proc.stdout, proc.stderr):
                        stream.close()


if __name__ == "__main__":
    unittest.main()
