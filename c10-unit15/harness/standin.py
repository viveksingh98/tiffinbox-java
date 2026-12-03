"""Course 10 unit 15: LOOPBACK stand-in repositories for the exercise and the no-pin runs (never a real repository; the Shibboleth hosts are
never contacted). One port, 127.0.0.1:21548: /shib/... plays the publisher's repository, /central/... plays Central (Maven's mirror for
everything else points there). A made-up coordinate, org.opensaml:opensaml-standin, versions 1.0 and 2.0, built byte-reproducibly.
  python3 -I standin.py make ROOT WORD      writes ROOT/org/opensaml/opensaml-standin/{1.0,2.0}/ (jar, pom, .sha1); WORD goes inside the jar
                                            ("right" = the bytes the exercise's pins name; any other word = different bytes)
  python3 -I standin.py serve LOG SHIB CENTRAL SECONDS   serve SHIB under /shib/ and CENTRAL under /central/ (a folder, or NONE = 404 for all)
Every request is logged as "METHOD path status" (paths relative to the stand-in)."""
import hashlib, io, os, sys, threading, zipfile, http.server

PORT = 21548


def make(root, word):
    for v in ("1.0", "2.0"):
        d = os.path.join(root, "org/opensaml/opensaml-standin", v)
        os.makedirs(d, exist_ok=True)
        buf = io.BytesIO()
        with zipfile.ZipFile(buf, "w", zipfile.ZIP_STORED) as z:
            zi = zipfile.ZipInfo("standin.txt", date_time=(2026, 12, 3, 0, 0, 0))
            z.writestr(zi, f"stand-in {v} {word}\n")
        pom = ("<project xmlns=\"http://maven.apache.org/POM/4.0.0\"><modelVersion>4.0.0</modelVersion><groupId>org.opensaml</groupId>"
               f"<artifactId>opensaml-standin</artifactId><version>{v}</version></project>\n").encode()
        for name, data in ((f"opensaml-standin-{v}.jar", buf.getvalue()), (f"opensaml-standin-{v}.pom", pom)):
            open(os.path.join(d, name), "wb").write(data)
            open(os.path.join(d, name + ".sha1"), "w").write(hashlib.sha1(data).hexdigest())


def serve(log, shib, central, secs):
    roots = {"/shib/": shib, "/central/": central}

    class H(http.server.BaseHTTPRequestHandler):
        def _any(self, body):
            path = self.path.split("?")[0]
            pre = next((p for p in roots if path.startswith(p)), None)
            root = roots.get(pre)
            f = None
            if root and root != "NONE":
                f = os.path.realpath(os.path.join(root, path[len(pre):]))
            ok = f is not None and f.startswith(os.path.realpath(root) + os.sep) and os.path.isfile(f)
            code = 200 if ok else 404
            with open(log, "a") as lf:
                lf.write(f"{self.command} {path} {code}\n")
            data = open(f, "rb").read() if ok else b""
            self.send_response(code)
            self.send_header("Content-Length", str(len(data)))
            self.end_headers()
            if body and data:
                self.wfile.write(data)

        def do_GET(self): self._any(True)
        def do_HEAD(self): self._any(False)
        def log_message(self, *a): pass

    s = http.server.ThreadingHTTPServer(("127.0.0.1", PORT), H)
    threading.Thread(target=s.serve_forever, daemon=True).start()
    print("stand-in up", flush=True)
    threading.Event().wait(float(secs))


if __name__ == "__main__":
    if sys.argv[1] == "make":
        make(sys.argv[2], sys.argv[3])
    elif sys.argv[1] == "serve":
        serve(*sys.argv[2:6])
    else:
        print(__doc__); sys.exit(2)
