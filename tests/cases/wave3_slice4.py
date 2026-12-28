import email.message
import email.parser
import ftplib
import io
import posix
import smtplib
import socket


def test_email():
    msg = email.message.EmailMessage()
    msg["From"] = "alice@example.com"
    msg["To"] = "bob@example.com"
    msg["Subject"] = "Hello"
    msg.set_content("plain body text")
    print("em_from:", msg["from"])
    print("em_ct:", msg.get_content_type())
    print("em_charset:", msg.get_content_charset())
    print("em_body:", repr(msg.get_content()))

    raw = (
        "From: sender@example.com\n"
        "To: rcpt@example.com\n"
        "Subject: Folded line\n"
        "Content-Type: multipart/mixed; boundary=\"bnd42\"\n"
        "\n"
        "--bnd42\n"
        "Content-Type: text/plain; charset=\"utf-8\"\n"
        "\n"
        "part one\n"
        "--bnd42\n"
        "Content-Type: application/octet-stream\n"
        "Content-Transfer-Encoding: base64\n"
        "\n"
        "aGVsbG8=\n"
        "--bnd42--\n"
    )
    parser = email.parser.Parser()
    parsed = parser.parsestr(raw)
    print("ep_subj:", parsed["Subject"])
    print("ep_multi:", parsed.is_multipart(), parsed.get_boundary())
    parts = parsed.get_payload()
    print("ep_nparts:", len(parts))
    print("ep_p0:", repr(parts[0].get_payload()))
    print("ep_p1_dec:", parts[1].get_payload(decode=True))

    bp = email.parser.BytesParser()
    bmsg = bp.parsebytes(b"X-Test: ok\r\n\r\nhello bytes")
    print("ebp:", bmsg["x-test"], repr(bmsg.get_payload()))


def _recv_line(conn, buf_holder):
    buf = buf_holder[0]
    while True:
        i = 0
        n = len(buf)
        while i < n:
            if buf[i] == 10:
                line = buf[:i + 1]
                buf_holder[0] = buf[i + 1:]
                return line.decode("utf-8").strip()
            i += 1
        chunk = conn.recv(4096)
        if len(chunk) == 0:
            buf_holder[0] = bytes([])
            return buf.decode("utf-8").strip()
        joined = []
        for b in buf:
            joined.append(b)
        for b in chunk:
            joined.append(b)
        buf = bytes(joined)


def test_ftplib():
    print("ftp_parse227:", ftplib.parse227("227 Entering Passive Mode (127,0,0,1,4,1)"))

    ctrl = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
    ctrl.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    ctrl.bind(("127.0.0.1", 0))
    ctrl_port = ctrl.getsockname()[1]
    ctrl.listen(1)

    pid = posix.fork()
    if pid == 0:
        try:
            conn = ctrl.accept()[0]
            bh = [bytes([])]
            conn.sendall(b"220 pyib ftp ready\r\n")
            data_srv = None
            while True:
                line = _recv_line(conn, bh)
                if len(line) == 0:
                    break
                up = line.upper()
                if up.startswith("USER "):
                    conn.sendall(b"331 Password required\r\n")
                elif up.startswith("PASS "):
                    conn.sendall(b"230 Logged in\r\n")
                elif up == "PWD":
                    conn.sendall(b"257 \"/home/test\"\r\n")
                elif up == "TYPE I":
                    conn.sendall(b"200 Binary mode\r\n")
                elif up == "PASV":
                    data_srv = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
                    data_srv.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
                    data_srv.bind(("127.0.0.1", 0))
                    dp = data_srv.getsockname()[1]
                    data_srv.listen(1)
                    p1 = dp >> 8
                    p2 = dp & 0xFF
                    msg = "227 Entering Passive Mode (127,0,0,1," + str(p1) + "," + str(p2) + ")\r\n"
                    conn.sendall(msg.encode("utf-8"))
                elif up == "RETR HELLO.TXT":
                    conn.sendall(b"150 Opening binary connection\r\n")
                    dconn = data_srv.accept()[0]
                    dconn.sendall(b"ftp file data")
                    dconn.close()
                    data_srv.close()
                    data_srv = None
                    conn.sendall(b"226 Transfer complete\r\n")
                elif up == "QUIT":
                    conn.sendall(b"221 Goodbye\r\n")
                    break
                else:
                    conn.sendall(b"200 OK\r\n")
            conn.close()
            ctrl.close()
        except Exception:
            posix._exit(1)
        posix._exit(0)

    ctrl.close()
    ftp = ftplib.FTP()
    ftp.connect("127.0.0.1", ctrl_port, timeout=2.0)
    print("ftp_login:", ftp.login("user", "pw")[:3])
    print("ftp_pwd:", ftp.pwd())
    chunks = []
    def collect(d):
        chunks.append(d)
    rc = ftp.retrbinary("RETR hello.txt", collect)
    print("ftp_retr:", rc[:3], chunks[0])
    print("ftp_quit:", ftp.quit()[:3])
    st = posix.waitpid(pid, 0)
    print("ftp_srv_exit:", posix.WIFEXITED(st[1]) and posix.WEXITSTATUS(st[1]) == 0)


def test_smtplib():
    srv = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
    srv.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    srv.bind(("127.0.0.1", 0))
    port = srv.getsockname()[1]
    srv.listen(1)

    pid = posix.fork()
    if pid == 0:
        try:
            conn = srv.accept()[0]
            bh = [bytes([])]
            conn.sendall(b"220 pyib.local ESMTP ready\r\n")
            got_dot = False
            while True:
                line = _recv_line(conn, bh)
                if len(line) == 0:
                    break
                up = line.upper()
                if up.startswith("EHLO "):
                    conn.sendall(b"250-pyib.local\r\n250-SIZE 1024000\r\n250 8BITMIME\r\n")
                elif up.startswith("MAIL FROM:"):
                    conn.sendall(b"250 OK\r\n")
                elif up.startswith("RCPT TO:"):
                    conn.sendall(b"250 OK\r\n")
                elif up == "DATA":
                    conn.sendall(b"354 End data with <CR><LF>.<CR><LF>\r\n")
                    while True:
                        dline = _recv_line(conn, bh)
                        if dline == ".":
                            break
                        if dline == "..leading dot":
                            got_dot = True
                    if got_dot:
                        conn.sendall(b"250 Queued DOT_OK\r\n")
                    else:
                        conn.sendall(b"250 Queued NO_DOT\r\n")
                elif up == "QUIT":
                    conn.sendall(b"221 Bye\r\n")
                    break
                else:
                    conn.sendall(b"250 OK\r\n")
            conn.close()
            srv.close()
        except Exception:
            posix._exit(1)
        posix._exit(0)

    srv.close()
    smtp = smtplib.SMTP("127.0.0.1", port, timeout=2.0)
    ehlo = smtp.ehlo("client.local")
    print("smtp_ehlo:", ehlo[0], smtp.has_extn("size"), smtp.has_extn("8bitmime"))
    refused = smtp.sendmail("a@example.com", "b@example.com", "Subject: Hi\n\n.leading dot\n")
    print("smtp_refused:", len(refused))
    q = smtp.quit()
    print("smtp_quit:", q[0])
    st = posix.waitpid(pid, 0)
    print("smtp_srv_exit:", posix.WIFEXITED(st[1]) and posix.WEXITSTATUS(st[1]) == 0)


test_email()
test_ftplib()
test_smtplib()
