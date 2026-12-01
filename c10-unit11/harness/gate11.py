#!/usr/bin/env python3
"""c10-unit11/harness/gate11.py — the course's harness, never TiffinBox's. Wraps the secrets gate v4 (S10.37 / S10.46 / R.615 / R.624):
spring-security-complete/_builders/secrets10v4.py (md5-pinned below) and its fixture c10-demo-values.txt (md5-pinned), loaded from the
builders' folder as c10-unit07's gate07.py does. Unit 09 has NO demo value: no cookie, session id, CSRF value or key is shown, ever.
  gate11.py mask RUNROOT < in > out   v4's masks (mask4) + a remember-me cookie value -> <remember-me> + ANY UUID but the all-zero
                                       one -> <code> + every per-run value found under RUNROOT/*/secrets/ (codes, keys, passwords,
                                       cookie jars) -> <secret>
  gate11.py scan RUNROOT FILE...      problems4(text, the run's own values, unit="11") over each file; CLEAN or the hit names; exit 1 on any hit
  gate11.py plant RUNROOT             proves the gate can refuse: a one-time code in context (token / code), the run's own code with no
                                       context, a remember-me cookie, a session cookie, a hidden _csrf field, the run's own key, an
                                       environment value - each refused; the masked shapes unit 11 prints pass; a mask control (a real
                                       code -> <code>, the all-zero UUID kept)"""
import hashlib, importlib.util, os, re, sys

HERE = os.path.dirname(os.path.abspath(__file__))
BUILDERS = os.environ.get("C10_BUILDERS") or os.path.normpath(os.path.join(HERE, "../../../../spring-security-complete/_builders"))
PIN, FIXPIN = "611b9e48bc2421382bd436ee3d8ba4d0", "d448454018be05c71f83e4ce694ab832"
src, fix = os.path.join(BUILDERS, "secrets10v4.py"), os.path.join(BUILDERS, "c10-demo-values.txt")
for p, pin in ((src, PIN), (fix, FIXPIN)):
    if not os.path.exists(p) or hashlib.md5(open(p, "rb").read()).hexdigest() != pin:
        sys.exit(f"gate11: {p} is absent or not the pinned copy ({pin[:8]}…)")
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
    t = re.sub(r"(?<![0-9a-f-])(?!0{8}-0{4}-0{4}-0{4}-0{12})[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}(?![0-9a-f-])", "<code>", t)
    for v in run_values(root): t = t.replace(v, "<secret>")
    sid = os.environ.get("CLAUDE_CODE_SESSION_ID", "")
    if sid: t = t.replace(sid, "<session-uuid>")
    return g.mask4(t)

def scan(root, paths):
    vals = run_values(root); bad = 0
    for p in paths:
        pr = g.problems4(open(p, encoding="utf-8", errors="replace").read(), vals, unit="11")
        bad |= bool(pr)
        print(f"  gate v4 (unit 11) {os.path.basename(p)}: {'CLEAN' if not pr else 'HIT ' + ' '.join(pr)}")
    print(f"  gate v4 over {len(paths)} file(s), the run's own values {len(vals)}: {'CLEAN' if not bad else 'REFUSED'}")
    return bad

def plant(root):
    import base64, secrets as s
    rv = "c10u11plant" + s.token_hex(8)
    sig = s.token_hex(32)
    cookie = base64.b64encode(f"Asha:1765432100000:SHA256:{sig}".encode()).decode().rstrip("=")
    os.environ["C10U11_GATE_PLANT"] = "envplant" + s.token_hex(8)
    import uuid as U
    code = str(U.uuid4()); code2 = str(U.uuid4())
    cases = [("a one-time code in context", f"the code in the outbox: {code}", None),
             ("a one-time code as the token form field", f"token={code}&_csrf=<csrf>", None),
             ("the run's own code with no context", f"x {code2}", [code2]),
             ("a remember-me cookie as Set-Cookie", f"Set-Cookie: remember-me={cookie}; Max-Age=1209600; Path=/; HttpOnly", None),
             ("a session cookie", "Set-Cookie: JSESSIONID=" + s.token_hex(16).upper() + "; Path=/; HttpOnly", None),
             ("a hidden _csrf field", '<input name="_csrf" type="hidden" value="' + s.token_urlsafe(72) + '" />', None),
             ("the run's own remember-me key", "key " + rv, [rv]),
             ("an environment value", "echo " + os.environ["C10U11_GATE_PLANT"], None)]
    ok = True
    for name, line, vals in cases:
        hit = g.problems4(line, vals or run_values(root), unit="11")
        print(f"  plant {name}: {'refused (' + ' '.join(hit) + ')' if hit else 'PASSED - the gate cannot refuse it'}")
        ok = ok and bool(hit)
    del os.environ["C10U11_GATE_PLANT"]
    zero = "-".join("0" * n for n in (8, 4, 4, 4, 12))   # the all-zero id (Course 9's billing-run example), built so no source line holds a UUID
    near = ("GET /api/v1/billing-runs/" + zero + "\nthe code: <code> · 36 characters, UUID shape · token=<code> · "
            "JSESSIONID=<session> · _csrf hidden, 96 chars · [CUSTOMER,FACTOR_OTT] · " + hashlib.md5(b"x").hexdigest())
    nh = g.problems4(near, [], unit="11")
    print(f"  near miss (unit 11's masked shapes, the all-zero UUID, a lower-case md5): {'passed' if not nh else 'REFUSED ' + str(nh)}")
    m = mask(f"the outbox held {code}\nGET /api/v1/billing-runs/{zero}", root)
    held = code not in m and "held <code>" in m and zero in m
    print(f"  mask control: a real code -> <code>, the all-zero UUID kept: {'yes' if held else 'NO'}")
    return 0 if ok and not nh and held else 1

if __name__ == "__main__":
    a = sys.argv[1:]
    if a[0] == "mask": sys.stdout.write(mask(sys.stdin.read(), a[1]))
    elif a[0] == "scan": sys.exit(scan(a[1], a[2:]))
    elif a[0] == "plant": sys.exit(plant(a[1]))
