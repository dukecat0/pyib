import http
import http.client
import http.server
import io
import ipaddress
import os
import posix
import tempfile
import urllib.request
from urllib.request import HTTPError


class DemoHandler(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path == "/hello":
            body = b"hello http"
            self.send_response(200)
            self.send_header("Content-Type", "text/plain")
            self.send_header("Content-Length", str(len(body)))
            self.send_header("X-Custom", "pyib")
            self.end_headers()
            self.wfile.write(body)
        elif self.path == "/redir":
            self.send_response(302)
            self.send_header("Location", "/hello")
            self.send_header("Content-Length", "0")
            self.end_headers()
        elif self.path == "/chunked":
            self.send_response(200)
            self.send_header("Transfer-Encoding", "chunked")
            self.end_headers()
            self.wfile.write(b"5\r\nhello\r\n6\r\n world\r\n0\r\n\r\n")
        else:
            self.send_error(404, "Not Found")

    def do_POST(self):
        length = int(self.headers.get("Content-Length", "0"))
        data = self.rfile.read(length)
        reply = b"ECHO:" + data
        self.send_response(200)
        self.send_header("Content-Length", str(len(reply)))
        self.end_headers()
        self.wfile.write(reply)

    def log_message(self, format, *args):
        return None


def test_ipaddress():
    v4 = ipaddress.ip_address("127.0.0.1")
    print("v4_str:", str(v4))
    print("v4_packed:", list(v4.packed))
    print("v4_flags:", v4.is_loopback, v4.is_private, v4.is_multicast, v4.is_global)
    print("v4_add:", str(v4 + 1))

    net4 = ipaddress.ip_network("192.168.1.0/24")
    print("net4:", str(net4), str(net4.network_address), str(net4.broadcast_address), net4.num_addresses)
    print("net4_in:", ipaddress.ip_address("192.168.1.42") in net4, ipaddress.ip_address("10.0.0.1") in net4)
    print("net4_sub:", [str(s) for s in net4.subnets(1)])

    v6 = ipaddress.ip_address("2001:0db8:0000:0000:0000:0000:0000:0001")
    print("v6_str:", str(v6))
    print("v6_exp:", v6.exploded)
    print("v6_loop:", ipaddress.ip_address("::1").is_loopback)

    net6 = ipaddress.ip_network("2001:db8::/32")
    print("net6_in:", v6 in net6, ipaddress.ip_address("::1") in net6)


def test_http_and_urllib():
    srv = http.server.HTTPServer(("127.0.0.1", 0), DemoHandler)
    port = srv.server_port

    pid = posix.fork()
    if pid == 0:
        try:
            # Handle exactly 5 sequential requests.
            i = 0
            while i < 5:
                srv.handle_request()
                i += 1
            srv.server_close()
        except Exception:
            posix._exit(1)
        posix._exit(0)

    srv.server_close()

    # 1) http.client GET
    conn = http.client.HTTPConnection("127.0.0.1", port, timeout=2.0)
    conn.request("GET", "/hello")
    resp = conn.getresponse()
    print("hc_get:", resp.status, resp.getheader("x-custom"), resp.read())
    resp.close()
    conn.close()

    # 2) http.client POST
    conn2 = http.client.HTTPConnection("127.0.0.1", port, timeout=2.0)
    conn2.request("POST", "/echo", body=b"payload123", headers={"Content-Type": "text/plain"})
    resp2 = conn2.getresponse()
    print("hc_post:", resp2.status, resp2.read())
    resp2.close()
    conn2.close()

    # 3) http.client chunked
    conn3 = http.client.HTTPConnection("127.0.0.1", port, timeout=2.0)
    conn3.request("GET", "/chunked")
    resp3 = conn3.getresponse()
    print("hc_chunked:", resp3.status, resp3.read())
    resp3.close()
    conn3.close()

    # 4) urllib.request redirect (/redir -> /hello) => 2 requests
    base = "http://127.0.0.1:" + str(port)
    with urllib.request.urlopen(base + "/redir", timeout=2.0) as uresp:
        print("ur_redir:", uresp.status, uresp.geturl() == base + "/hello", uresp.read())

    # 5) Wait, that was 5 requests total! Check server exit cleanly.
    st = posix.waitpid(pid, 0)
    print("http_srv_exit:", posix.WIFEXITED(st[1]) and posix.WEXITSTATUS(st[1]) == 0)

    # 6) file:// URL
    with tempfile.TemporaryDirectory() as tmp:
        fpath = os.path.join(tmp, "note.txt")
        with io.open(fpath, "wb") as f:
            f.write(b"from file url")
        with urllib.request.urlopen("file://" + fpath) as fresp:
            print("ur_file:", fresp.status, fresp.read())

    # 7) HTTPError on 404 (separate 1-request server)
    srv2 = http.server.HTTPServer(("127.0.0.1", 0), DemoHandler)
    port2 = srv2.server_port
    pid2 = posix.fork()
    if pid2 == 0:
        try:
            srv2.handle_request()
            srv2.server_close()
        except Exception:
            posix._exit(1)
        posix._exit(0)
    srv2.server_close()
    got_404 = False
    try:
        urllib.request.urlopen("http://127.0.0.1:" + str(port2) + "/missing", timeout=2.0)
    except HTTPError as e:
        got_404 = "404" in str(e)
    print("ur_404:", got_404)
    st2 = posix.waitpid(pid2, 0)
    print("http_srv2_exit:", posix.WIFEXITED(st2[1]) and posix.WEXITSTATUS(st2[1]) == 0)


test_ipaddress()
test_http_and_urllib()
