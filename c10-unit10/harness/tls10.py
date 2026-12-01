# c10-unit10/harness/tls10.py PORT CERT KEY PLAINFILE — the course's harness, never TiffinBox's (BLUE C10-S2's tlsserver.py): A TLS LISTENER
# ON THIS MAC, a Python stand-in on 127.0.0.1 with a self-signed certificate and key generated for the run (600, under the run's secrets/
# folder, deleted at exit). It decrypts one request, appends its bytes to PLAINFILE (600) and answers 401 with WWW-Authenticate. It stands
# for "the server at the other end of TLS" — it is NOT TiffinBox: TiffinBox's own TLS is unit 40's.
import os, socket, ssl, sys
port, cert, key, plain = int(sys.argv[1]), sys.argv[2], sys.argv[3], sys.argv[4]
ctx = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER); ctx.load_cert_chain(cert, key)
s = socket.socket(); s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1); s.bind(("127.0.0.1", port)); s.listen(1); s.settimeout(30)
c, _ = s.accept(); t = ctx.wrap_socket(c, server_side=True)
data = b""
while b"\r\n\r\n" not in data:
    d = t.recv(65536)
    if not d: break
    data += d
fd = os.open(plain, os.O_WRONLY | os.O_CREAT | os.O_APPEND, 0o600); os.write(fd, data); os.close(fd)
t.sendall(b'HTTP/1.1 401 Unauthorized\r\nWWW-Authenticate: Basic realm="tls-listener"\r\nContent-Length: 0\r\nConnection: close\r\n\r\n'); t.close()
