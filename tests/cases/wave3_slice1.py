import os
import select
import selectors
import socket
from socket import timeout as SocketTimeout
import tempfile


def test_socket_helpers():
    packed = socket.inet_aton("127.0.0.1")
    print("inet_aton:", list(packed))
    print("inet_ntoa:", socket.inet_ntoa(packed))
    print("htons_rt:", socket.ntohs(socket.htons(12345)))
    print("htonl_rt:", socket.ntohl(socket.htonl(0x12345678)))
    print("hostname_ok:", len(socket.gethostname()) > 0)
    infos = socket.getaddrinfo("127.0.0.1", 8080, socket.AF_INET, socket.SOCK_STREAM)
    print("gai_ok:", len(infos) >= 1 and infos[0][0] == socket.AF_INET and infos[0][4] == ("127.0.0.1", 8080))
    print("ghbn:", socket.gethostbyname("127.0.0.1"))


def test_tcp_loopback():
    srv = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
    srv.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    print("reuseaddr:", srv.getsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR) != 0)
    srv.bind(("127.0.0.1", 0))
    addr = srv.getsockname()
    port = addr[1]
    srv.listen(4)

    cli = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
    cli.connect(("127.0.0.1", port))
    accepted = srv.accept()
    conn = accepted[0]

    print("peer_ip:", cli.getpeername()[0], "peer_port_ok:", cli.getpeername()[1] == port)
    cli.sendall(b"hello tcp\n")
    rfile = conn.makefile("r")
    print("makefile_line:", repr(rfile.readline()))
    rfile.close()

    wfile = conn.makefile("w")
    wfile.write("reply line\n")
    wfile.flush()
    wfile.close()

    buf = bytearray(32)
    n = cli.recv_into(buf, 11)
    print("recv_into:", n, bytes(buf[:n]))

    cli.settimeout(0.05)
    timed_out = False
    try:
        cli.recv(16)
    except SocketTimeout:
        timed_out = True
    print("recv_timeout:", timed_out)

    cli.shutdown(socket.SHUT_RDWR)
    conn.close()
    cli.close()
    srv.close()


def test_udp_loopback():
    a = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    b = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    a.bind(("127.0.0.1", 0))
    b.bind(("127.0.0.1", 0))
    a_port = a.getsockname()[1]
    b_port = b.getsockname()[1]

    sent = b.sendto(b"ping udp", ("127.0.0.1", a_port))
    print("udp_sent:", sent)
    res = a.recvfrom(64)
    print("udp_recv:", res[0], "from_ok:", res[1] == ("127.0.0.1", b_port))

    a.close()
    b.close()


def test_unix_and_socketpair():
    pair = socket.socketpair()
    s1 = pair[0]
    s2 = pair[1]
    s1.sendall(b"pair_msg")
    print("pair_recv:", s2.recv(32))
    s1.close()
    s2.close()

    with tempfile.TemporaryDirectory() as tmp:
        path = os.path.join(tmp, "test.sock")
        srv = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
        srv.bind(path)
        srv.listen(1)
        cli = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
        cli.connect(path)
        conn = srv.accept()[0]
        cli.sendall(b"unix_ok")
        print("unix_recv:", conn.recv(32))
        conn.close()
        cli.close()
        srv.close()


def test_select_and_selectors():
    pair = socket.socketpair()
    a = pair[0]
    b = pair[1]

    # Initially neither is readable, both are writable.
    r0 = select.select([a, b], [a], [], 0.0)
    print("sel_init:", len(r0[0]), len(r0[1]), len(r0[2]))

    a.sendall(b"ready")
    r1 = select.select([a, b], [], [], 0.5)
    print("sel_after_send:", len(r1[0]), r1[0][0].fileno() == b.fileno())

    p = select.poll()
    p.register(b, select.POLLIN)
    evs = p.poll(500)
    print("poll_ready:", len(evs), evs[0][0] == b.fileno(), (evs[0][1] & select.POLLIN) != 0)
    p.unregister(b)

    ep = select.epoll()
    ep.register(b, select.EPOLLIN)
    eevs = ep.poll(0.5)
    print("epoll_ready:", len(eevs), eevs[0][0] == b.fileno(), (eevs[0][1] & select.EPOLLIN) != 0)
    ep.unregister(b)
    ep.close()

    sel = selectors.DefaultSelector()
    sel.register(b, selectors.EVENT_READ, "tag_b")
    ready = sel.select(timeout=0.5)
    print("selector_ready:", len(ready), ready[0][0].data, (ready[0][1] & selectors.EVENT_READ) != 0)
    print("selector_recv:", ready[0][0].fileobj.recv(16))
    sel.unregister(b)
    sel.close()

    ssel = selectors.SelectSelector()
    a.sendall(b"ssel")
    ssel.register(b, selectors.EVENT_READ, "tag_s")
    sready = ssel.select(timeout=0.5)
    print("select_selector_ready:", len(sready), sready[0][0].data, sready[0][0].fileobj.recv(16))
    ssel.close()

    a.close()
    b.close()


test_socket_helpers()
test_tcp_loopback()
test_udp_loopback()
test_unix_and_socketpair()
test_select_and_selectors()
