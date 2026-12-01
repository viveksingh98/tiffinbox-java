#!/usr/bin/env python3
"""c10-unit10/harness/gate10.py — the course's harness, never TiffinBox's. Wraps the secrets gate v4 (S10.37 / S10.46 / R.615 / R.624):
spring-security-complete/_builders/secrets10v4.py (md5-pinned below) and its fixture c10-demo-values.txt (md5-pinned), loaded from the
builders' folder as c10-unit07's gate07.py does. Unit 10's demo values are the fixture's `U10 header` (an `Authorization: Basic …` line)
and `U10 decoded` (`demo:demo-…`): gate v4's SHOW10["10"] allows each ONLY as the exact pinned string with "demo value, never valid" on
its line. A run's own credential (Asha's / Ravi's generated passwords, decoded `Name:password` or base64) is never allowable.
  gate10.py fixture                    the fixture's path (exit 1 if either pin is wrong)
  gate10.py demo OUTDIR                writes OUTDIR/demo-header (the fixture's header line, a curl -H @file) and OUTDIR/asha-demo.cfg (a
                                       curl -K file: Asha with the demo password), both 600
  gate10.py mask RUNROOT < in > out    the demo literals held; every other Basic value -> <base64>; every per-run value under
                                       RUNROOT/*/secrets/ (passwords, their decoded and base64 forms, keys, tokens) -> <secret>; v4's masks
  gate10.py scan RUNROOT FILE...       problems4(text, the run's own values, unit="10") over each file; CLEAN or the hit names
  gate10.py plant RUNROOT              proves the gate can refuse (each case below) and can pass unit 10's labelled demo lines + its shapes
  gate10.py wire RAW RUNROOT           reads the plain relay's bytes: the header, its one decode (printed ONLY when it is the fixture's,
                                       labelled), the run's own credentials searched in memory (= 0) with a planted control (= 1)
  gate10.py tls RAW PLAIN RUNROOT      the TLS relay's bytes (counts only) and A TLS LISTENER ON THIS MAC's decrypted request (counts only)"""
import base64, hashlib, importlib.util, os, re, sys

HERE = os.path.dirname(os.path.abspath(__file__))
BUILDERS = os.environ.get("C10_BUILDERS") or os.path.normpath(os.path.join(HERE, "../../../../spring-security-complete/_builders"))
PIN, FIXPIN = "611b9e48bc2421382bd436ee3d8ba4d0", "d448454018be05c71f83e4ce694ab832"
src, fix = os.path.join(BUILDERS, "secrets10v4.py"), os.path.join(BUILDERS, "c10-demo-values.txt")
for p, pin in ((src, PIN), (fix, FIXPIN)):
    if not os.path.exists(p) or hashlib.md5(open(p, "rb").read()).hexdigest() != pin:
        sys.exit(f"gate10: {p} is absent or not the pinned copy ({pin[:8]}…)")
spec = importlib.util.spec_from_file_location("secrets10v4", src); g = importlib.util.module_from_spec(spec); spec.loader.exec_module(g)
L = g.DEMO_LABEL
ALLOWED10 = {m for (k, m) in g.SHOW10["10"]}
FX = dict(l.rstrip("\n").split(": ", 1) for l in open(fix, encoding="utf-8") if ": " in l)
DEMO_HEADER, DEMO_DECODED = FX["U10 header"], FX["U10 decoded"]
DEMO_B64 = DEMO_HEADER.split()[-1]
BASIC = re.compile(r"Authorization:\s*Basic\s+[A-Za-z0-9+/]{4,}={0,2}")
DECODED = g.PATS4[0][1]

def creds(root):
    """the run's own credentials, computed in memory from the users files: [(who, decoded, base64)] — never written anywhere"""
    out = []
    if root and os.path.isdir(root):
        for dp, dn, fn in os.walk(root):
            if not dp.endswith("/secrets/tiffinbox/users"): continue
            for f in sorted(fn):
                pw = open(os.path.join(dp, f), encoding="utf-8").read().splitlines()[0].strip()
                for name in (f.capitalize(), f):
                    d = f"{name}:{pw}"; out.append((name, d, base64.b64encode(d.encode()).decode()))
    return out

def run_values(root):
    vals = set()
    if root and os.path.isdir(root):
        for dp, dn, fn in os.walk(root):
            if "/secrets/" not in dp + "/" or (dp + "/").endswith("/secrets/demo/"): continue   # the fixture's demo values are not run values
            for f in fn:
                if f.endswith(".bin"): continue    # the relay / listener byte files: what they hold is searched, never a source of run values
                try: t = open(os.path.join(dp, f), encoding="utf-8", errors="replace").read()
                except OSError: continue
                for line in t.splitlines():
                    for v in re.findall(r"[A-Za-z0-9_-]{16,}", line):
                        if re.search(r"[0-9]", v): vals.add(v)
                    m = re.match(r'user = "[A-Za-z]+:(.+)"', line)
                    if m: vals.add(m.group(1))
    for _w, d, b in creds(root): vals.add(d); vals.add(b)
    vals.discard(DEMO_B64); vals.discard(DEMO_DECODED.split(":", 1)[1])
    return sorted(vals, key=len, reverse=True)

def mask(text, root):
    keep = {}
    def hold(m):
        if hashlib.md5(m.group(0).encode()).hexdigest() in ALLOWED10:
            k = f"\x00{len(keep)}\x00"; keep[k] = m.group(0); return k
        return m.group(0)
    t = BASIC.sub(hold, text); t = DECODED.sub(hold, t)
    for v in run_values(root): t = t.replace(v, "<secret>")
    t = re.sub(r"(Authorization:\s*Basic\s+)[A-Za-z0-9+/]{4,}={0,2}", r"\1<base64>", t)
    sid = os.environ.get("CLAUDE_CODE_SESSION_ID", "")
    if sid: t = t.replace(sid, "<session-uuid>")
    t = g.mask4(t)
    for k, v in keep.items(): t = t.replace(k, v)
    return t

def scan(root, paths):
    vals = run_values(root); bad = 0
    for p in paths:
        pr = g.problems4(open(p, encoding="utf-8", errors="replace").read(), vals, unit="10")
        bad |= bool(pr)
        print(f"  gate v4 (unit 10) {os.path.basename(p)}: {'CLEAN' if not pr else 'HIT ' + ' '.join(pr)}")
    print(f"  gate v4 over {len(paths)} file(s), the run's own values {len(vals)}: {'CLEAN' if not bad else 'REFUSED'}")
    return bad

def demo(outdir):
    os.umask(0o077)
    open(os.path.join(outdir, "demo-header"), "w").write(DEMO_HEADER + "\n")
    open(os.path.join(outdir, "asha-demo.cfg"), "w").write('user = "Asha:' + DEMO_DECODED.split(":", 1)[1] + '"\n')

def hits(blob, root):
    """how many of the run's own credential forms (decoded and base64, both name spellings) occur in blob (bytes)"""
    cs = creds(root); forms = [x for _w, d, b in cs for x in (d, b)]
    return sum(blob.count(f.encode()) for f in forms), len(forms)

def wire(raw, root):
    b = open(raw, "rb").read(); t = b.decode("latin-1")
    hdr = re.findall(r"^(Authorization: Basic ([A-Za-z0-9+/=]+))\r$", t, re.M)
    print(f"  the relay's bytes (client to server, plain HTTP on 127.0.0.1): {len(b)} · 'Authorization: Basic' lines {len(re.findall(r'^Authorization: Basic ', t, re.M))}"
          f" · the value {len(hdr[0][1]) if hdr else 0} base64 characters")
    if hdr and hdr[0][0] == DEMO_HEADER:
        dec = base64.b64decode(hdr[0][1]).decode()
        print(f"  the header as it crossed the wire: {hdr[0][0]} ({L})")
        print(f"  its one decode (base64): {dec} ({L})")
        name, pw = dec.split(":", 1)
        print(f"  the decode = the fixture's demo pair: {'yes' if dec == DEMO_DECODED else 'no'} · split at the first colon: the name '{name}', a password of {len(pw)} characters")
    else:
        print("  the header is NOT the fixture's demo header — nothing printed")
    n, k = hits(b, root)
    print(f"  this run's own credentials in the relay's bytes (Asha's and Ravi's, decoded and base64, computed in memory): {n} hits of {k} forms")
    cs = creds(root)
    ctl = hits(b + ("\r\nAuthorization: Basic " + cs[0][2] + "\r\n").encode(), root)[0] if cs else -1
    print(f"  control: the same search over the bytes with Asha's real header added in memory: {ctl} hit(s)")

def tls(raw, plain, root):
    b = open(raw, "rb").read(); p = open(plain, "rb").read()
    rec = b[0] if b else -1
    print(f"  the relay's bytes (client to a TLS listener on this Mac): first byte 0x{rec:02x} (a TLS handshake record = 0x16) · 'Authorization' {b.count(b'Authorization')}"
          f" · the demo base64 value {b.count(DEMO_B64.encode())} · 'Basic' {b.count(b'Basic')} · the fixture's decode {b.count(DEMO_DECODED.encode())}")
    print(f"  a TLS listener on this Mac, after decryption: 'Authorization: Basic' lines {p.count(b'Authorization: Basic ')} · the same demo value {p.count(DEMO_B64.encode())}"
          f" · = the fixture's header: {'yes' if (DEMO_HEADER + chr(13)).encode() in p else 'no'}")
    n1, k = hits(b, root); n2, _ = hits(p, root)
    print(f"  this run's own credentials (computed in memory, {k} forms): in the TLS relay's bytes {n1} · at the TLS listener on this Mac {n2}")

def plant(root):
    import secrets as s
    pw = s.token_hex(16); real_dec = f"Asha:{pw}"; real_hdr = "Authorization: Basic " + base64.b64encode(real_dec.encode()).decode()
    off = DEMO_HEADER[:-2] + ("A" if DEMO_HEADER[-2] != "A" else "B") + DEMO_HEADER[-1]
    rv = "c10u10plant" + s.token_hex(8)
    key = "-----BEGIN " + "PRIVATE KEY-----"
    os.environ["C10U10_GATE_PLANT"] = "envplant" + s.token_hex(8)
    cases = [("a run's real header labelled as a demo value", f"{real_hdr} ({L})", "10", None),
             ("a run's real decode labelled as a demo value", f"decode: {real_dec} ({L})", "10", None),
             ("the demo header with no label on its line", f"{DEMO_HEADER}\n({L})", "10", None),
             ("the demo header one character off, labelled", f"{off} ({L})", "10", None),
             ("the demo header labelled, on unit 07", f"{DEMO_HEADER} ({L})", "07", None),
             ("the demo decode labelled, on unit 09", f"decode: {DEMO_DECODED} ({L})", "09", None),
             ("a private key's first line", key, "10", None),
             ("the run's own value", "password " + rv, "10", [rv]),
             ("an environment value", "echo " + os.environ["C10U10_GATE_PLANT"], "10", None)]
    ok = True
    for name, line, unit, vals in cases:
        hit = g.problems4(line, vals or run_values(root), unit=unit)
        print(f"  plant {name}: {'refused (' + ' '.join(hit) + ')' if hit else 'PASSED - the gate cannot refuse it'}")
        ok = ok and bool(hit)
    del os.environ["C10U10_GATE_PLANT"]
    near = (f"  the header as it crossed the wire: {DEMO_HEADER} ({L})\n  its one decode (base64): {DEMO_DECODED} ({L})\n"
            f"Authorization: Basic <base64> · WWW-Authenticate: Basic realm=\"Realm\", charset=\"UTF-8\" · first byte 0x16 · {hashlib.md5(b'x').hexdigest()}")
    nh = g.problems4(near, [], unit="10")
    print(f"  near miss (unit 10's two labelled demo lines, the masked shapes, a lower-case md5): {'passed' if not nh else 'REFUSED ' + str(nh)}")
    m = mask(f"x {DEMO_HEADER} ({L})\ny {real_hdr}\nz {DEMO_DECODED} ({L})", root)
    held = DEMO_HEADER in m and DEMO_DECODED in m and real_hdr not in m and "Authorization: Basic <base64>" in m
    print(f"  mask control: the pinned demo header and decode kept, a run's real header masked to <base64>: {'yes' if held else 'NO'}")
    return 0 if ok and not nh and held else 1

if __name__ == "__main__":
    a = sys.argv[1:]
    if a[0] == "mask": sys.stdout.write(mask(sys.stdin.read(), a[1]))
    elif a[0] == "scan": sys.exit(scan(a[1], a[2:]))
    elif a[0] == "plant": sys.exit(plant(a[1]))
    elif a[0] == "fixture": print(fix)
    elif a[0] == "demo": demo(a[1])
    elif a[0] == "wire": wire(a[1], a[2])
    elif a[0] == "tls": tls(a[1], a[2], a[3])
