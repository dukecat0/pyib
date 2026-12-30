import io
import logging
import os
import subprocess
from subprocess import CalledProcessError
import tarfile
import tempfile
import zipfile


def test_subprocess():
    cp = subprocess.run(["echo", "hello", "world"], capture_output=True, text=True)
    print("sp_echo_rc:", cp.returncode)
    print("sp_echo_out:", cp.stdout.strip())
    print("sp_echo_err:", repr(cp.stderr))

    cp2 = subprocess.run(
        "echo out_line; echo err_line >&2; exit 3",
        shell=True,
        capture_output=True,
        text=True,
    )
    print("sp_sh_rc:", cp2.returncode)
    print("sp_sh_out:", cp2.stdout.strip())
    print("sp_sh_err:", cp2.stderr.strip())

    out_b = subprocess.check_output("printf 'abc\\n'", shell=True)
    print("sp_bytes:", out_b)

    with tempfile.TemporaryDirectory() as tmp:
        cp_cwd = subprocess.run("pwd", shell=True, cwd=tmp, capture_output=True, text=True)
        print("sp_cwd_match:", cp_cwd.stdout.strip() == os.path.abspath(tmp))

    cp_env = subprocess.run(
        "echo $PYIB_TEST_VAR",
        shell=True,
        env={"PATH": "/usr/bin:/bin", "PYIB_TEST_VAR": "from_env"},
        capture_output=True,
        text=True,
    )
    print("sp_env:", cp_env.stdout.strip())

    cp_in = subprocess.run(
        ["cat"],
        input="line1\nline2\n",
        capture_output=True,
        text=True,
    )
    print("sp_stdin:", repr(cp_in.stdout))

    rc_call = subprocess.call("exit 0", shell=True)
    print("sp_call:", rc_call)

    raised = False
    try:
        subprocess.run("exit 7", shell=True, check=True)
    except CalledProcessError as e:
        raised = "exit status 7" in str(e)
    print("sp_check_err:", raised)

    cp_merged = subprocess.run(
        "echo first; echo second >&2",
        shell=True,
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        text=True,
    )
    print("sp_merged_lines:", sorted(cp_merged.stdout.strip().splitlines()))


def test_logging():
    print("log_lvl_info:", logging.getLevelName(logging.INFO))
    print("log_lvl_warn:", logging.getLevelName("WARNING"))
    logging.addLevelName(25, "NOTICE")
    print("log_lvl_custom:", logging.getLevelName(25))

    buf = io.StringIO()
    handler = logging.StreamHandler(buf)
    handler.setFormatter(logging.Formatter("%(levelname)s:%(name)s:%(message)s"))
    logger = logging.getLogger("app")
    logger.setLevel(logging.INFO)
    logger.propagate = False
    logger.addHandler(handler)

    child = logging.getLogger("app.sub")
    logger.debug("hidden")
    logger.info("hello %s", "pyib")
    child.warning("careful %d", 42)
    child.error("boom")
    print("log_stream:")
    print(buf.getvalue(), end="")

    brace_buf = io.StringIO()
    bh = logging.StreamHandler(brace_buf)
    bh.setFormatter(logging.Formatter("{levelname}|{name}|{message}", style="{"))
    l2 = logging.getLogger("brace")
    l2.setLevel(logging.DEBUG)
    l2.propagate = False
    l2.addHandler(bh)
    l2.debug("ok")
    print("log_brace:", brace_buf.getvalue().strip())

    flt_buf = io.StringIO()
    fh_s = logging.StreamHandler(flt_buf)
    fh_s.setFormatter(logging.Formatter("%(name)s:%(message)s"))
    flt_root = logging.getLogger("svc")
    flt_root.setLevel(logging.INFO)
    flt_root.propagate = False
    flt_root.addHandler(fh_s)
    fh_s.addFilter(logging.Filter("svc.api"))
    logging.getLogger("svc.db").info("skip")
    logging.getLogger("svc.api").info("keep")
    print("log_filter:", flt_buf.getvalue().strip())

    with tempfile.TemporaryDirectory() as tmp:
        log_path = os.path.join(tmp, "out.log")
        fh = logging.FileHandler(log_path, "w")
        fh.setFormatter(logging.Formatter("%(levelname)s:%(message)s"))
        fl = logging.getLogger("filelog")
        fl.setLevel(logging.WARNING)
        fl.propagate = False
        fl.addHandler(fh)
        fl.info("ignored")
        fl.critical("saved")
        fh.close()
        with io.open(log_path, "r") as f:
            print("log_file:", f.read().strip())

    print("log_eff_level:", child.getEffectiveLevel() == logging.INFO)


def test_zipfile():
    with tempfile.TemporaryDirectory() as tmp:
        zpath = os.path.join(tmp, "test.zip")
        src_file = os.path.join(tmp, "src.txt")
        with io.open(src_file, "wb") as f:
            f.write(b"disk file content\n")

        with zipfile.ZipFile(zpath, "w", compression=zipfile.ZIP_DEFLATED) as zf:
            zf.writestr("a.txt", "hello zip " * 20)
            zf.writestr("dir/b.bin", bytes([0, 1, 2, 255]), compress_type=zipfile.ZIP_STORED)
            zf.write(src_file, "from_disk.txt")

        print("zip_is_zip:", zipfile.is_zipfile(zpath))
        print("zip_not_zip:", zipfile.is_zipfile(src_file))

        with zipfile.ZipFile(zpath, "a") as zf:
            zf.writestr("c.txt", "appended")

        with zipfile.ZipFile(zpath, "r") as zf:
            print("zip_names:", zf.namelist())
            print("zip_test:", zf.testzip())
            print("zip_a_ok:", zf.read("a.txt") == ("hello zip " * 20).encode("utf-8"))
            print("zip_b:", list(zf.read("dir/b.bin")))
            print("zip_disk:", zf.read("from_disk.txt"))
            print("zip_c:", zf.read("c.txt"))
            info_b = zf.getinfo("dir/b.bin")
            print("zip_b_meta:", info_b.compress_type, info_b.file_size, info_b.is_dir())
            ext_dir = os.path.join(tmp, "ext")
            zf.extractall(ext_dir)
            with io.open(os.path.join(ext_dir, "dir", "b.bin"), "rb") as f:
                print("zip_ext_b:", list(f.read()))
            with io.open(os.path.join(ext_dir, "c.txt"), "r") as f:
                print("zip_ext_c:", f.read())

        mem = io.BytesIO()
        with zipfile.ZipFile(mem, "w", compression=zipfile.ZIP_DEFLATED) as zf:
            zf.writestr("mem.txt", "in memory")
        raw_zip = mem.getvalue()
        with zipfile.ZipFile(io.BytesIO(raw_zip), "r") as zf:
            print("zip_mem:", zf.read("mem.txt"))


def test_tarfile():
    with tempfile.TemporaryDirectory() as tmp:
        src_dir = os.path.join(tmp, "src")
        sub_dir = os.path.join(src_dir, "sub")
        os.mkdir(src_dir)
        os.mkdir(sub_dir)
        with io.open(os.path.join(src_dir, "one.txt"), "wb") as f:
            f.write(b"first file\n")
        with io.open(os.path.join(sub_dir, "two.txt"), "wb") as f:
            f.write(b"second file content" * 10)

        tpath = os.path.join(tmp, "plain.tar")
        with tarfile.open(tpath, "w") as tf:
            tf.add(src_dir, arcname="pkg")

        print("tar_is_tar:", tarfile.is_tarfile(tpath))

        with tarfile.open(tpath, "r") as tf:
            print("tar_names:", tf.getnames())
            f1 = tf.extractfile("pkg/one.txt")
            print("tar_one:", f1.read())
            f1.close()
            f2 = tf.extractfile("pkg/sub/two.txt")
            print("tar_two_len:", len(f2.read()))
            f2.close()
            ext_dir = os.path.join(tmp, "ext_plain")
            tf.extractall(ext_dir)
            with io.open(os.path.join(ext_dir, "pkg", "one.txt"), "rb") as f:
                print("tar_ext_one:", f.read())

        gzpath = os.path.join(tmp, "comp.tar.gz")
        with tarfile.open(gzpath, "w:gz") as tf:
            payload = b"hello tar gz world\n" * 15
            info = tarfile.TarInfo("data/msg.txt")
            info.size = len(payload)
            tf.addfile(info, io.BytesIO(payload))

        print("targz_is_tar:", tarfile.is_tarfile(gzpath))
        with tarfile.open(gzpath, "r:gz") as tf:
            print("targz_names:", tf.getnames())
            m = tf.getmember("data/msg.txt")
            print("targz_isfile:", m.isfile(), m.isdir(), m.size)
            print("targz_read_ok:", tf.extractfile(m).read() == b"hello tar gz world\n" * 15)


test_subprocess()
test_logging()
test_zipfile()
test_tarfile()
