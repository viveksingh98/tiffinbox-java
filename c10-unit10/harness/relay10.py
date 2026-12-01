# c10-unit10/harness/relay10.py LISTEN_PORT TARGET_PORT RAWFILE [N] — the course's harness, never TiffinBox's (BLUE C10-S2's relay.py, unit
# 10's ports): a TCP relay on 127.0.0.1 that copies the client's bytes to the target and appends them to RAWFILE (600, under the run's
# secrets/ folder, deleted at exit): "what anyone on the path reads". One connection at a time; exits after N connections (default 1).
# Only the DEMO header is ever sent through it (receipts.sh); a check greps its bytes for the run's own credentials = 0.
import os, socket, sys, threading
lp, tp, raw = int(sys.argv[1]), int(sys.argv[2]), sys.argv[3]; n = int(sys.argv[4]) if len(sys.argv) > 4 else 1
fd = os.open(raw, os.O_WRONLY | os.O_CREAT | os.O_APPEND, 0o600)
s = socket.socket(); s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1); s.bind(("127.0.0.1", lp)); s.listen(1); s.settimeout(30)
def pipe(a, b, log):
    try:
        while (d := a.recv(65536)):
            if log: os.write(fd, d)
            b.sendall(d)
    except OSError: pass
    finally:
        try: b.shutdown(socket.SHUT_WR)
        except OSError: pass
for _ in range(n):
    c, _a = s.accept(); t = socket.create_connection(("127.0.0.1", tp))
    th = [threading.Thread(target=pipe, args=(c, t, True)), threading.Thread(target=pipe, args=(t, c, False))]
    [x.start() for x in th]; [x.join() for x in th]; c.close(); t.close()
