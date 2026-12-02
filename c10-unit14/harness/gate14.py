#!/usr/bin/env python3
"""c10-unit14/harness/gate14.py — the course's harness, never TiffinBox's. Wraps the secrets gate v4 (S10.37 / S10.46 / S10.56 / R.615 /
R.624 / R.639): spring-security-complete/_builders/secrets10v4.py (md5-pinned) and its fixture c10-demo-values.txt (md5-pinned), as
c10-unit13's gate13.py does, and masks with check_unit10's mask4b (TOOLS-README 2026-12-02: "mask with CU10.mask4b, not SEC10V4.mask4"),
read from check_unit10.py at its pinned md5 (the function and its Basic-header pattern only). Unit 14 has NO demo value: no directory
password, LDIF line with a password or a hash, code, secret, cookie, session id, CSRF value or key is shown, ever. S10.46's LDIF
`userPassword:` shape is v4's; unit 14 adds two patterns of its own (W14: an LDIF userPassword with any value but a masked one; a
whole bcrypt hash), and the run's own directory passwords (each run's secrets/ldap/pw/*) are run values the scan refuses anywhere.
  gate14.py mask RUNROOT < in > out   Boot's generated-password line -> <generated-password> (S10.63) + cookies by name + any UUID but the
                                       all-zero one -> <code> + every per-run value under RUNROOT/*/secrets/ -> <secret> + a bare base32
                                       secret -> <totp-secret> + mask4b
  gate14.py scan RUNROOT FILE...      problems4(text, the run's own values, unit="14") + W14 over each file; exit 1 on a hit
  gate14.py plant RUNROOT             proves the gate can refuse: an LDIF userPassword with a clear value / a {bcrypt} hash / a {noop}
                                       value, a bcrypt hash alone, the run's own directory password alone, a real-shaped base32 secret,
                                       an otpauth URI with a value, a 6-digit code in context, a session cookie, a hidden _csrf field,
                                       Boot's generated-password line (unmasked) - each refused; unit 14's masked shapes pass; the mask
                                       controls hold"""
import hashlib, importlib.util, os, re, sys

HERE = os.path.dirname(os.path.abspath(__file__))
BUILDERS = os.environ.get("C10_BUILDERS") or os.path.normpath(os.path.join(HERE, "../../../../spring-security-complete/_builders"))
TOOLS = os.environ.get("C10_TOOLS") or os.path.expanduser("~/Desktop/PromptVidya-Automation")
PIN, FIXPIN, CUPIN = "611b9e48bc2421382bd436ee3d8ba4d0", "d448454018be05c71f83e4ce694ab832", "3b74c1d22232f82f774d8497f3498730"
src, fix, cu = os.path.join(BUILDERS, "secrets10v4.py"), os.path.join(BUILDERS, "c10-demo-values.txt"), os.path.join(TOOLS, "check_unit10.py")
for p, pin in ((src, PIN), (fix, FIXPIN), (cu, CUPIN)):
    if not os.path.exists(p) or hashlib.md5(open(p, "rb").read()).hexdigest() != pin:
        sys.exit(f"gate14: {p} is absent or not the pinned copy ({pin[:8]}…)")
spec = importlib.util.spec_from_file_location("secrets10v4", src); g = importlib.util.module_from_spec(spec); spec.loader.exec_module(g)
_cu = open(cu, encoding="utf-8").read()
_ns = {"re": re, "hashlib": hashlib, "load_secrets10v4": lambda: (g, None)}
exec(re.search(r"^_BASIC_HDR = .*$", _cu, re.M).group(0), _ns)
exec(re.search(r"^def mask4b\(t\):\n(?:    .*\n)+", _cu, re.M).group(0), _ns)
mask4b = _ns["mask4b"]

def run_values(root):
    vals = set()
    if root and os.path.isdir(root):
        for dp, dn, fn in os.walk(root):
            if "/secrets/" not in dp + "/": continue
            for f in fn:
                try: t = open(os.path.join(dp, f), encoding="utf-8", errors="replace").read()
                except OSError: continue
                s = t.strip()
                if len(s) >= 6 and "\n" not in s and " " not in s: vals.add(s)      # a whole-file value: a secret, a code, a token, a key
                for line in t.splitlines():
                    for v in re.findall(r"[A-Za-z0-9_-]{16,}", line):
                        if re.search(r"[0-9]", v): vals.add(v)
                    m = re.match(r'user = "[A-Za-z]+:(.+)"', line)
                    if m: vals.add(m.group(1))
                    m = re.match(r'X-CSRF-TOKEN: (.+)', line)
                    if m: vals.add(m.group(1))
    return sorted(vals, key=len, reverse=True)

B32 = re.compile(r"(?<![A-Za-z0-9])(?!ABCDEFGHIJKLMNOPQRSTUVWXYZ234567(?![A-Za-z0-9]))[A-Z2-7]{32}(?![A-Za-z0-9])")
def mask(text, root):
    t = re.sub(r"(Using generated security password: )(?!<)\S+", r"\1<generated-password>", text)
    t = re.sub(r"(\bremember-me=)[A-Za-z0-9+/_=-]+", r"\1<remember-me>", t)
    t = re.sub(r"(\b(?:JSESSIONID|SESSION)=)[A-Za-z0-9+/_=-]+", r"\1<session>", t)
    t = re.sub(r"(?<![0-9a-f-])(?!0{8}-0{4}-0{4}-0{4}-0{12})[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}(?![0-9a-f-])", "<code>", t)
    for v in run_values(root):
        t = re.sub(r"(?<![0-9])" + re.escape(v) + r"(?![0-9])", "<secret>", t) if v.isdigit() else t.replace(v, "<secret>")
    t = B32.sub("<totp-secret>", t)
    t = re.sub(r'("challenge"\s*:\s*")[A-Za-z0-9_-]+(")', r"\1<challenge>\2", t)
    t = re.sub(r'("X-CSRF-TOKEN"\s*:\s*")[A-Za-z0-9_-]+(")', r"\1<csrf>\2", t)
    sid = os.environ.get("CLAUDE_CODE_SESSION_ID", "")
    if sid: t = t.replace(sid, "<session-uuid>")
    return mask4b(t)

W14 = [("ldif-userPassword", re.compile(r'(?m)^\s*userPassword::?[ \t]*(?![<"\s])\S')),
       ("bcrypt-hash", re.compile(r'\$2[aby]\$[0-9]{2}\$[./A-Za-z0-9]{53}'))]
def problems14(text, vals):
    out = list(g.problems4(text, vals, unit="14"))
    for name, rx in W14:
        if rx.search(text): out.append("unit14-" + name)
    return out

def scan(root, paths):
    vals = run_values(root); bad = 0
    for p in paths:
        pr = problems14(open(p, encoding="utf-8", errors="replace").read(), vals)
        bad |= bool(pr)
        print(f"  gate v4 (unit 14) {os.path.basename(p)}: {'CLEAN' if not pr else 'HIT ' + ' '.join(map(str, pr))}")
    print(f"  gate v4 over {len(paths)} file(s), the run's own values {len(vals)}: {'CLEAN' if not bad else 'REFUSED'}")
    return bad

def plant(root):
    import base64, secrets as s
    sec = base64.b32encode(s.token_bytes(20)).decode()
    code = "%06d" % s.randbelow(10**6)
    pw, pw2 = s.token_hex(16), s.token_hex(16)
    bc = "$2a$10$" + "".join(s.choice("./ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789") for _ in range(53))
    cases = [("an LDIF userPassword with a clear value", "userPassword: " + pw, None),
             ("an LDIF userPassword with a {bcrypt} hash", "userPassword: {bcrypt}" + bc, None),
             ("an LDIF userPassword with a {noop} value", "userPassword: {noop}" + pw, None),
             ("a bcrypt hash alone", "the store holds " + bc, None),
             ("the run's own directory password alone", "x " + pw2 + " y", [pw2]),
             ("a real-shaped base32 secret (secret=...)", "secret=" + sec, None),
             ("an otpauth URI with a value", f"otpauth://totp/TiffinBox:Asha?secret={sec}&issuer=TiffinBox", None),
             ("a 6-digit code in context", f"code={code}&_csrf=<csrf>", None),
             ("a session cookie", "Set-Cookie: JSESSIONID=" + s.token_hex(16).upper() + "; Path=/; HttpOnly", None),
             ("a hidden _csrf field", '<input type="hidden" name="_csrf" value="' + s.token_urlsafe(72) + '">', None),
             ("Boot's generated-password line, unmasked", "Using generated security password: " + str(__import__("uuid").uuid4()), None)]
    ok = True
    for name, line, vals in cases:
        hit = problems14(line, vals or run_values(root))
        print(f"  plant {name}: {'refused (' + ' '.join(map(str, hit)) + ')' if hit else 'PASSED - the gate cannot refuse it'}")
        ok = ok and bool(hit)
    zero = "-".join("0" * n for n in (8, 4, 4, 4, 12))
    near = ("userPassword stored as {bcrypt}$2a$10$<53> · the password as is (no {id} prefix) · {noop}<the password> · code: <6 digits> (6 characters) · "
            "Using generated security password: <generated-password> · JSESSIONID=<session> · GET /api/v1/billing-runs/" + zero + " · [FACTOR_PASSWORD,OWNER] · "
            "uid=Asha,ou=people,dc=tiffinbox,dc=local · ldap://127.0.0.1:<port>/dc=tiffinbox,dc=local · unboundid-ldapsdk-7.0.6.jar · eclipse-temurin@sha256:fcd7fd7b387f… · "
            + hashlib.md5(b"x").hexdigest() + ' · "userPassword: " + DIRECTORY_ASHA')
    nh = problems14(near, [])
    print(f"  near miss (unit 14's masked shapes, the all-zero UUID, a lower-case md5, the test's Java label): {'passed' if not nh else 'REFUSED ' + str(nh)}")
    m = mask(f"the file holds {sec}\nUsing generated security password: {__import__('uuid').uuid4()}\nString a = \"ABCDEFGHIJKLMNOPQRSTUVWXYZ234567\";", root)
    held = sec not in m and "holds <totp-secret>" in m and "password: <generated-password>" in m and "ABCDEFGHIJKLMNOPQRSTUVWXYZ234567" in m
    print(f"  mask control: a bare base32 secret -> <totp-secret>, Boot's line -> <generated-password>, the RFC 4648 alphabet kept: {'yes' if held else 'NO'}")
    b = mask("Authorization: Basic " + base64.b64encode(b"Asha:" + s.token_hex(16).encode()).decode(), root)
    print(f"  mask control (mask4b): a Basic header -> {'masked' if b.endswith('<masked>') else 'NOT MASKED'}")
    return 0 if ok and not nh and held and b.endswith("<masked>") else 1

if __name__ == "__main__":
    a = sys.argv[1:]
    if a[0] == "mask": sys.stdout.write(mask(sys.stdin.read(), a[1]))
    elif a[0] == "scan": sys.exit(scan(a[1], a[2:]))
    elif a[0] == "plant": sys.exit(plant(a[1]))
