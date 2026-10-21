import os
from pathlib import Path

# Process parameters
print(os.getpid() > 0)
print(os.getppid() > 0)
print(os.getgid() >= 0)
print(os.getegid() >= 0)
print(os.geteuid() >= 0)
print(os.getuid() >= 0)
print(os.ctermid() == "/dev/tty")
print("No such" in os.strerror(2))
print(len(os.getcwd()) > 0)
print(len(os.getcwdb()) > 0)
print(len(os.getcwd()) == len(os.getcwdb()))
print(os.F_OK == 0)
print(os.R_OK == 4)
print(os.W_OK == 2)
print(os.X_OK == 1)
print(os.cpu_count() > 0)
print(len(os.get_exec_path()) >= 0)
print(os.fsdecode(os.fsencode("a")) == "a")
print(os.fsdecode(os.fsencode("")) == "")
print(os.fspath("c") == "c")
print(os.fspath(Path("/tmp")) == "/tmp")
print(os.supports_bytes_environ == True)
print(os.defpath == "/bin:/usr/bin")
print(os.access("/tmp", os.F_OK))
print(os.access("/tmp", os.R_OK))

# Files and directories - use a private /tmp directory
base = "/tmp/pyib_os_extended_test"
if os.access(base, os.F_OK):
    # clean any previous run
    for name in os.listdir(base):
        p = base + "/" + name
        if os.access(p, os.F_OK):
            os.remove(p)
    if os.access(base, os.F_OK):
        os.rmdir(base)
os.mkdir(base)
print(os.access(base, os.F_OK))
print("pyib_os_extended_test" in os.listdir("/tmp"))
os.chmod(base, 0o755)
print(os.access(base, os.F_OK))

# create file via pathlib and via open
f = Path(base) / "file.txt"
wf = f.open("w")
wf.write("hi")
wf.close()
print("file.txt" in os.listdir(base))
print(os.access(base + "/file.txt", os.F_OK))
# rename / replace
os.rename(base + "/file.txt", base + "/file2.txt")
print("file.txt" not in os.listdir(base))
print("file2.txt" in os.listdir(base))
print(os.access(base + "/file2.txt", os.F_OK))
os.replace(base + "/file2.txt", base + "/file3.txt")
print("file3.txt" in os.listdir(base))
os.remove(base + "/file3.txt")
print("file3.txt" not in os.listdir(base))
# symlink / readlink / link
src = base + "/src.txt"
dst_link = base + "/link.txt"
dst_hard = base + "/hard.txt"
open(src, "w").write("data")
os.symlink(src, dst_link)
print(os.readlink(dst_link) == src)
print("link.txt" in os.listdir(base))
os.link(src, dst_hard)
print("hard.txt" in os.listdir(base))
print(os.access(dst_hard, os.F_OK))
os.remove(src)
os.remove(dst_link)
os.remove(dst_hard)
print(len(os.listdir(base)) == 0)
os.rmdir(base)
print(not os.access(base, os.F_OK))
# chdir
old = os.getcwd()
os.chdir("/tmp")
print("tmp" in os.getcwd())
os.chdir(old)
print(os.getcwd() == old)
# putenv / unsetenv are no-ops that return None and don't affect environ
print(os.putenv("PYIB_OS_EXTENDED_VAR", "x") is None)
print(os.unsetenv("PYIB_OS_EXTENDED_VAR") is None)
print(os.getenv("PYIB_OS_EXTENDED_VAR") is None)
# getenvb alias (bytes key)
print(os.getenvb(b"HOME") is not None)
print(os.getpriority(os.PRIO_PROCESS, 0) == os.getpriority(os.PRIO_PROCESS, 0))
print(os.PRIO_PROCESS == 0)
print(os.PRIO_PGRP == 1)
print(os.PRIO_USER == 2)
os.setpriority(os.PRIO_PROCESS, 0, 0)
print(os.getpriority(os.PRIO_PROCESS, 0) == os.getpriority(os.PRIO_PROCESS, 0))
print("ok")
