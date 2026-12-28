import io
import os
import posix
import quopri
import glob
import tempfile
import shutil
import configparser
import tomllib
from tomllib import TOMLDecodeError

# --- quopri ---
qp_src = b"Hello = World! Caf\xc3\xa9\ntrailing space "
qp_enc = quopri.encodestring(qp_src)
print("qp_rt:", quopri.decodestring(qp_enc) == qp_src)
print("qp_hdr:", quopri.encodestring(b"a b", header=True), quopri.decodestring(b"a_b", header=True))
print("qp_soft:", quopri.decodestring(b"abc=\ndef"))

# --- tempfile + shutil + glob ---
with tempfile.TemporaryDirectory(prefix="pyib_w2s5_") as tmpdir:
    print("tmp_exists:", os.path.exists(tmpdir))
    sub = os.path.join(tmpdir, "sub")
    os.mkdir(sub)
    p1 = os.path.join(tmpdir, "alpha.txt")
    p2 = os.path.join(tmpdir, "beta.py")
    p3 = os.path.join(sub, "gamma.py")
    with io.open(p1, "w") as f:
        f.write("hello")
    with io.open(p2, "w") as f:
        f.write("x = 1")
    with io.open(p3, "w") as f:
        f.write("y = 2")

    # shutil copy / copytree / move / which
    copied = os.path.join(tmpdir, "alpha_copy.txt")
    shutil.copyfile(p1, copied)
    with io.open(copied, "r") as f:
        print("shutil_copy:", f.read())
    sub2 = os.path.join(tmpdir, "sub2")
    shutil.copytree(sub, sub2)
    print("shutil_tree:", sorted(os.listdir(sub2)))
    moved = os.path.join(sub2, "gamma_moved.py")
    shutil.move(os.path.join(sub2, "gamma.py"), moved)
    print("shutil_move:", sorted(os.listdir(sub2)))
    print("shutil_which:", shutil.which("sh") is not None, shutil.which("definitely_no_such_cmd_pyib") is None)

    # glob
    py_flat = sorted(os.path.basename(p) for p in glob.glob(os.path.join(tmpdir, "*.py")))
    py_rec = sorted(os.path.basename(p) for p in glob.glob(os.path.join(tmpdir, "**", "*.py"), recursive=True))
    print("glob_flat:", py_flat)
    print("glob_rec:", py_rec)
    print("glob_esc:", glob.escape("a*b?c[d]"))
    print("glob_magic:", glob.has_magic("a*.py"), glob.has_magic("plain.py"))

    # NamedTemporaryFile
    with tempfile.NamedTemporaryFile(mode="w+", dir=tmpdir, delete=True) as tf:
        tf.write("tempdata")
        tf.flush()
        tf.seek(0)
        print("ntf:", tf.read())
        ntf_name = tf.name
    print("ntf_deleted:", not os.path.exists(ntf_name))

    # mkstemp
    fd, spath = tempfile.mkstemp(prefix="mk_", suffix=".bin", dir=tmpdir)
    posix.write(fd, b"ok")
    posix.close(fd)
    print("mkstemp:", os.path.exists(spath), spath.endswith(".bin"))
    os.remove(spath)

print("tmp_cleaned:", not os.path.exists(tmpdir))

# --- configparser ---
cfg = configparser.ConfigParser()
cfg.read_string("""
[DEFAULT]
timeout = 30

[server]
host = localhost
port = 8080
debug = yes
rate = 1.5
""")
print("cfg_secs:", cfg.sections())
print("cfg_vals:", cfg.get("server", "host"), cfg.getint("server", "port"), cfg.getboolean("server", "debug"), cfg.getfloat("server", "rate"))
print("cfg_default:", cfg.getint("server", "timeout"), cfg.get("server", "missing", fallback="none"))
print("cfg_proxy:", cfg["server"]["host"], "port" in cfg["server"])
buf = io.StringIO()
cfg.write(buf)
cfg2 = configparser.ConfigParser()
cfg2.read_string(buf.getvalue())
print("cfg_rt:", cfg2.get("server", "host") == "localhost", cfg2.getint("server", "port") == 8080)

# --- tomllib ---
doc = tomllib.loads("""
# Sample config
title = "pyib"
answer = 42
big = 1_000_000
hex_v = 0xFF
oct_v = 0o77
bin_v = 0b1010
pi = 3.14
flag = true
nums = [1, 2, 3]
inline = { x = 10, y = 20 }
born = 2024-02-29
when = 2024-02-29T12:30:00Z

[project]
name = "pyib"
a.b = 'literal'

[[items]]
name = "one"

[[items]]
name = "two"
""")
print("toml_top:", doc["title"], doc["answer"], doc["big"], doc["hex_v"], doc["oct_v"], doc["bin_v"], doc["pi"], doc["flag"])
print("toml_col:", doc["nums"], doc["inline"]["x"], doc["inline"]["y"])
print("toml_dt:", str(doc["born"]), doc["when"].year, doc["when"].minute)
print("toml_tbl:", doc["project"]["name"], doc["project"]["a"]["b"])
print("toml_arrtbl:", [it["name"] for it in doc["items"]])

try:
    tomllib.loads("bad = [1, 2")
    print("toml_err: FAIL")
except TOMLDecodeError:
    print("toml_err: OK")
