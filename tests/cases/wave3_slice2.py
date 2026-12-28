import io
import os
import posix
import socket
import ssl
import subprocess
import tempfile


def generate_self_signed_cert(tmp):
    cert = os.path.join(tmp, "cert.pem")
    key = os.path.join(tmp, "key.pem")
    cfg = os.path.join(tmp, "san.cnf")
    with io.open(cfg, "w") as f:
        f.write(
            "[req]\n"
            "distinguished_name = dn\n"
            "x509_extensions = v3\n"
            "prompt = no\n"
            "[dn]\n"
            "CN = localhost\n"
            "[v3]\n"
            "subjectAltName = DNS:localhost,IP:127.0.0.1\n"
        )
    res = subprocess.run(
        [
            "openssl",
            "req",
            "-x509",
            "-newkey",
            "rsa:2048",
            "-keyout",
            key,
            "-out",
            cert,
            "-days",
            "1",
            "-nodes",
            "-config",
            cfg,
        ],
        capture_output=True,
        text=True,
    )
    if res.returncode != 0:
        raise RuntimeError("openssl req failed: " + res.stderr)
    return (cert, key)


def main():
    print("ssl_has_sni:", ssl.HAS_SNI)
    print("ssl_has_alpn:", ssl.HAS_ALPN)
    print("ssl_has_tls12:", ssl.HAS_TLSv1_2)
    print("ssl_has_tls13:", ssl.HAS_TLSv1_3)
    print("ssl_ver_nonempty:", len(ssl.OPENSSL_VERSION) > 0)

    with tempfile.TemporaryDirectory() as tmp:
        pair = generate_self_signed_cert(tmp)
        certfile = pair[0]
        keyfile = pair[1]

        srv_sock = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
        srv_sock.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
        srv_sock.bind(("127.0.0.1", 0))
        port = srv_sock.getsockname()[1]
        srv_sock.listen(1)

        pid = posix.fork()
        if pid == 0:
            try:
                sctx = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
                sctx.load_cert_chain(certfile=certfile, keyfile=keyfile)
                sctx.set_alpn_protocols(["pyib-test", "http/1.1"])
                conn = srv_sock.accept()[0]
                ss = sctx.wrap_socket(conn, server_side=True)
                req = ss.recv(1024)
                ss.sendall(b"TLS_ECHO:" + req)
                ss.close()
                srv_sock.close()
            except Exception:
                posix._exit(1)
            posix._exit(0)

        srv_sock.close()

        cctx = ssl.create_default_context(cafile=certfile)
        cctx.set_alpn_protocols(["pyib-test"])
        print("ctx_verify:", cctx.verify_mode == ssl.CERT_REQUIRED)
        print("ctx_check_host:", cctx.check_hostname)

        raw = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
        raw.connect(("127.0.0.1", port))
        ss = cctx.wrap_socket(raw, server_hostname="localhost")
        print("tls_version_ok:", ss.version() in ("TLSv1.3", "TLSv1.2"))
        cipher = ss.cipher()
        print("cipher_ok:", len(cipher[0]) > 0 and cipher[2] >= 128)
        print("alpn:", ss.selected_alpn_protocol())
        cert_info = ss.getpeercert(False)
        print("peercert_ver:", cert_info["version"])
        cert_der = ss.getpeercert(True)
        print("peercert_der_ok:", len(cert_der) > 200)

        ss.sendall(b"hello secure world")
        reply = ss.recv(1024)
        print("tls_reply:", reply)
        ss.close()

        st = posix.waitpid(pid, 0)
        print("server_exit:", posix.WIFEXITED(st[1]) and posix.WEXITSTATUS(st[1]) == 0)


main()
