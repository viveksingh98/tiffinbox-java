#!/usr/bin/env python3
"""c10-unit09/harness/gate09.py — the course's harness, never TiffinBox's. Wraps the secrets gate v4 (S10.37 / S10.46 / R.615 / R.624):
spring-security-complete/_builders/secrets10v4.py (md5-pinned below) and its fixture c10-demo-values.txt (md5-pinned), loaded from the
builders' folder as c10-unit07's gate07.py does. Unit 09 has NO demo value: no cookie, session id, CSRF value or key is shown, ever.
  gate09.py mask RUNROOT < in > out   v4's masks (mask4) + a remember-me cookie value -> <remember-me> + every per-run value found
                                       under RUNROOT/*/secrets/ (keys, passwords, cookie jars) -> <secret>
  gate09.py scan RUNROOT FILE...      problems4(text, the run's own values, unit="09") over each file; CLEAN or the hit names; exit 1 on any hit
  gate09.py plant RUNROOT             proves the gate can refuse: a remember-me cookie (Set-Cookie and Cookie), its decoded signature, a
                                       session cookie, a hidden _csrf field, the run's own key, an environment value - each refused; the
                                       masked shapes unit 09 prints pass; a mask control (a real cookie value -> <remember-me>)"""
import hashlib, importlib.util, os, re, sys

HERE = os.path.dirname(os.path.abspath(__file__))
BUILDERS = os.environ.get("C10_BUILDERS") or os.path.normpath(os.path.join(HERE, "../../../../spring-security-complete/_builders"))
PIN, FIXPIN = "611b9e48bc2421382bd436ee3d8ba4d0", "d448454018be05c71f83e4ce694ab832"
src, fix = os.path.join(BUILDERS, "secrets10v4.py"), os.path.join(BUILDERS, "c10-demo-values.txt")
for p, pin in ((src, PIN), (fix, FIXPIN)):
    if not os.path.exists(p) or hashlib.md5(open(p, "rb").read()).hexdigest() != pin:
        sys.exit(f"gate09: {p} is absent or not the pinned copy ({pin[:8]}…)")
spec = importlib.util.spec_from_file_location("secrets10v4", src); g = importlib.util.module_from_spec(spec); spec.loader.exec_module(g)

def run_values(root):
    vals = set()
    if root and os.path.isdir(root):
        for dp, dn, fn in os.walk(root):
            if "/secrets/" not in dp + "/": continue
            for f in fn:
                try: t = open(os.path.join(dp, f), encoding="utf-8", errors="replace").read()
                except OSError: continue
                for line in t.splitlines():
                    for v in re.findall(r"[A-Za-z0-9_-]{16,}", line):
                        if re.search(r"[0-9]", v): vals.add(v)
                    m = re.match(r'user = "[A-Za-z]+:(.+)"', line)
                    if m: vals.add(m.group(1))
                    m = re.match(r'POSTGRES_PASSWORD=(.+)', line)
                    if m: vals.add(m.group(1))
    return sorted(vals, key=len, reverse=True)

def mask(text, root):
    # the cookies by name first (so a cookie reads <remember-me> / <session>, not <secret>), then the run's own values, then v4's masks
    t = re.sub(r"(\bremember-me=)[A-Za-z0-9+/_=-]+", r"\1<remember-me>", text)
    t = re.sub(r"(\b(?:JSESSIONID|SESSION)=)[A-Za-z0-9+/_=-]+", r"\1<session>", t)
    for v in run_values(root): t = t.replace(v, "<secret>")
    sid = os.environ.get("CLAUDE_CODE_SESSION_ID", "")
    if sid: t = t.replace(sid, "<session-uuid>")
    return g.mask4(t)

def scan(root, paths):
    vals = run_values(root); bad = 0
    for p in paths:
        pr = g.problems4(open(p, encoding="utf-8", errors="replace").read(), vals, unit="09")
        bad |= bool(pr)
        print(f"  gate v4 (unit 09) {os.path.basename(p)}: {'CLEAN' if not pr else 'HIT ' + ' '.join(pr)}")
    print(f"  gate v4 over {len(paths)} file(s), the run's own values {len(vals)}: {'CLEAN' if not bad else 'REFUSED'}")
    return bad

def plant(root):
    import base64, secrets as s
    rv = "c10u09plant" + s.token_hex(8)
    sig = s.token_hex(32)
    cookie = base64.b64encode(f"Asha:1765432100000:SHA256:{sig}".encode()).decode().rstrip("=")
    os.environ["C10U09_GATE_PLANT"] = "envplant" + s.token_hex(8)
    cases = [("a remember-me cookie as Set-Cookie", f"Set-Cookie: remember-me={cookie}; Max-Age=1209600; Path=/; HttpOnly", None),
             ("a remember-me cookie as Cookie", f"Cookie: remember-me={cookie}", None),
             ("the decoded cookie, its signature in full", f"decoded: Asha:1765432100000:SHA256:{sig}", None),
             ("a session cookie", "Set-Cookie: JSESSIONID=" + s.token_hex(16).upper() + "; Path=/; HttpOnly", None),
             ("a hidden _csrf field", '<input name="_csrf" type="hidden" value="' + s.token_urlsafe(72) + '" />', None),
             ("the run's own remember-me key", "key " + rv, [rv]),
             ("an environment value", "echo " + os.environ["C10U09_GATE_PLANT"], None)]
    ok = True
    for name, line, vals in cases:
        hit = g.problems4(line, vals or run_values(root), unit="09")
        print(f"  plant {name}: {'refused (' + ' '.join(hit) + ')' if hit else 'PASSED - the gate cannot refuse it'}")
        ok = ok and bool(hit)
    del os.environ["C10U09_GATE_PLANT"]
    near = ("Set-Cookie: remember-me=<remember-me>; Max-Age=1209600; Expires=<date>; Path=/; HttpOnly · Set-Cookie: remember-me=; Max-Age=0; "
            "Expires=<date>; Path=/ · JSESSIONID=<session> · decoded Asha:<exp>:SHA256:<sig> · _csrf hidden, 96 chars · " + hashlib.md5(b"x").hexdigest())
    nh = g.problems4(near, [], unit="09")
    print(f"  near miss (unit 09's masked shapes, a lower-case md5): {'passed' if not nh else 'REFUSED ' + str(nh)}")
    m = mask(f"Set-Cookie: remember-me={cookie}; Path=/ · Asha:1765432100000:SHA256:{sig}", root)
    held = cookie not in m and sig not in m and "remember-me=<remember-me>" in m and ":SHA256:<sig>" in m
    print(f"  mask control: a real cookie value -> <remember-me>, a decoded signature -> <sig>: {'yes' if held else 'NO'}")
    return 0 if ok and not nh and held else 1

if __name__ == "__main__":
    a = sys.argv[1:]
    if a[0] == "mask": sys.stdout.write(mask(sys.stdin.read(), a[1]))
    elif a[0] == "scan": sys.exit(scan(a[1], a[2:]))
    elif a[0] == "plant": sys.exit(plant(a[1]))
