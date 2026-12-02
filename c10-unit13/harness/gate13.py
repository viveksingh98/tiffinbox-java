#!/usr/bin/env python3
"""c10-unit13/harness/gate13.py — the course's harness, never TiffinBox's. Wraps the secrets gate v4 (S10.37 / S10.46 / S10.56 / R.615 /
R.624 / R.639): spring-security-complete/_builders/secrets10v4.py (md5-pinned) and its fixture c10-demo-values.txt (md5-pinned), as
c10-unit11's gate11.py does, and masks with check_unit10's mask4b (TOOLS-README 2026-12-02: "mask with CU10.mask4b, not SEC10V4.mask4"),
read from check_unit10.py at its pinned md5 (the function and its Basic-header pattern only, executed over the pinned v4 - nothing else of
that file runs). Unit 13 has NO demo value: no credential id, user handle, challenge, public key, code, secret, cookie, session id, CSRF
value, password or key is shown, ever. v4 knows a WebAuthn credential id only after `credentialId=` / `rawId:`; a BARE one, a user
handle, a challenge in JSON (`"challenge":"…"`) or an `"id":"…"` member are not v4 shapes - this unit's own patterns (W13 below) refuse
them, each planted once (a v4 revision item, said in the FINISHED line).
  gate13.py mask RUNROOT < in > out   Boot's generated-password line -> <generated-password> (S10.63) + cookies by name + any UUID but the
                                       all-zero one -> <code> + every per-run value under RUNROOT/*/secrets/ (TOTP secrets, codes, keys,
                                       passwords, cookie jars) -> <secret> (a 6-digit code only where no digit borders it) + a bare base32
                                       secret -> <totp-secret> + mask4b
  gate13.py scan RUNROOT FILE...      problems4(text, the run's own values, unit="13") over each file; CLEAN or the hit names; exit 1 on a hit
  gate13.py plant RUNROOT             proves the gate can refuse (+ unit 13: a credential id after credentialId=, a BARE credential id, a
                                       challenge in JSON, a user handle in JSON, the run's own credential id with no context): a real-shaped base32 secret (secret=...), an otpauth URI with a value, a
                                       6-digit code in context, the run's own code with no context, the run's own TOTP secret alone, a session
                                       cookie, a hidden _csrf field, Boot's generated-password line (unmasked) - each refused; the masked shapes
                                       unit 12 prints pass; mask controls (a bare base32 secret -> <totp-secret>, Boot's line -> masked, the
                                       RFC 4648 alphabet constant kept)"""
import hashlib, importlib.util, os, re, sys

HERE = os.path.dirname(os.path.abspath(__file__))
BUILDERS = os.environ.get("C10_BUILDERS") or os.path.normpath(os.path.join(HERE, "../../../../spring-security-complete/_builders"))
TOOLS = os.environ.get("C10_TOOLS") or os.path.expanduser("~/Desktop/PromptVidya-Automation")
PIN, FIXPIN, CUPIN = "611b9e48bc2421382bd436ee3d8ba4d0", "d448454018be05c71f83e4ce694ab832", "3b74c1d22232f82f774d8497f3498730"
src, fix, cu = os.path.join(BUILDERS, "secrets10v4.py"), os.path.join(BUILDERS, "c10-demo-values.txt"), os.path.join(TOOLS, "check_unit10.py")
for p, pin in ((src, PIN), (fix, FIXPIN), (cu, CUPIN)):
    if not os.path.exists(p) or hashlib.md5(open(p, "rb").read()).hexdigest() != pin:
        sys.exit(f"gate13: {p} is absent or not the pinned copy ({pin[:8]}…)")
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

W13 = [("webauthn-challenge", re.compile(r'(?i)"?challenge"?\s*[=:]\s*"?(?!<)[A-Za-z0-9_-]{16,}')),
       ("webauthn-json-id", re.compile(r'"(?:id|rawId|userHandle|credentialId|publicKey)"\s*:\s*"(?!<)[A-Za-z0-9_-]{16,}={0,2}"')),
       ("webauthn-user-handle", re.compile(r'(?i)user[ _-]?handle\b\s*[=:]\s*(?!<)[A-Za-z0-9_-]{16,}')),
       ("bare-base64url-43", re.compile(r'(?<![A-Za-z0-9_/+=-])(?=[A-Za-z0-9_-]*[A-Z])(?=[A-Za-z0-9_-]*[a-z])(?=[A-Za-z0-9_-]*[0-9])[A-Za-z0-9_-]{43,}={0,2}(?![A-Za-z0-9_/+=-])'))]
def problems13(text, vals):
    out = list(g.problems4(text, vals, unit="13"))
    for name, rx in W13:
        if rx.search(text): out.append("unit13-" + name)
    return out

def scan(root, paths):
    vals = run_values(root); bad = 0
    for p in paths:
        pr = problems13(open(p, encoding="utf-8", errors="replace").read(), vals)
        bad |= bool(pr)
        print(f"  gate v4 (unit 13) {os.path.basename(p)}: {'CLEAN' if not pr else 'HIT ' + ' '.join(map(str, pr))}")
    print(f"  gate v4 over {len(paths)} file(s), the run's own values {len(vals)}: {'CLEAN' if not bad else 'REFUSED'}")
    return bad

def plant(root):
    import base64, secrets as s
    sec = base64.b32encode(s.token_bytes(20)).decode()
    code = "%06d" % s.randbelow(10**6); code2 = "%06d" % s.randbelow(10**6)
    def b64id():
        while True:
            v = base64.urlsafe_b64encode(s.token_bytes(32)).decode().rstrip("=")
            if re.search(r"[A-Z]", v) and re.search(r"[a-z]", v) and re.search(r"[0-9]", v): return v
    cid, cid2 = b64id(), b64id()
    cases = [("a real-shaped base32 secret (secret=...)", "secret=" + sec, None),
             ("an otpauth URI with a value", f"otpauth://totp/TiffinBox:Asha?secret={sec}&issuer=TiffinBox", None),
             ("a 6-digit code in context", f"code={code}&_csrf=<csrf>", None),
             ("the run's own code with no context", f"x {code2} y", [code2]),
             ("the run's own TOTP secret alone", f"the file holds {sec}", [sec]),
             ("a session cookie", "Set-Cookie: JSESSIONID=" + s.token_hex(16).upper() + "; Path=/; HttpOnly", None),
             ("a hidden _csrf field", '<input type="hidden" name="_csrf" value="' + s.token_urlsafe(72) + '">', None),
             ("Boot's generated-password line, unmasked", "Using generated security password: " + str(__import__("uuid").uuid4()), None),
             ("a WebAuthn credential id after credentialId=", "credentialId=" + cid, None),
             ("a BARE WebAuthn credential id (43 base64url)", "the authenticator holds " + cid, None),
             ("a challenge in the options JSON", '{"challenge":"' + base64.urlsafe_b64encode(s.token_bytes(32)).decode().rstrip("=") + '"}', None),
             ("a user handle in JSON", '"user":{"name":"Asha","id":"' + base64.urlsafe_b64encode(s.token_bytes(32)).decode().rstrip("=") + '"}', None),
             ("the run's own credential id, no context", "x " + cid2 + " y", [cid2])]
    ok = True
    for name, line, vals in cases:
        hit = problems13(line, vals or run_values(root))
        print(f"  plant {name}: {'refused (' + ' '.join(map(str, hit)) + ')' if hit else 'PASSED - the gate cannot refuse it'}")
        ok = ok and bool(hit)
    zero = "-".join("0" * n for n in (8, 4, 4, 4, 12))
    near = ("id <credential> (43 base64 characters) · user handle <user-handle> (43 base64 characters) · \"challenge\":\"<challenge>\" · code: <6 digits> (6 characters) · Using generated security password: <generated-password> · "
            "JSESSIONID=<session> · GET /api/v1/billing-runs/" + zero + " · [FACTOR_WEBAUTHN,OWNER] · rpId localhost · signCount 2 · webauthn4j-core-0.31.10.RELEASE.jar · " + hashlib.md5(b"x").hexdigest()
            + " · org.springframework.security.web.webauthn.registration.PublicKeyCredentialCreationOptionsFilter")
    nh = problems13(near, [])
    print(f"  near miss (unit 13's masked shapes, the all-zero UUID, a lower-case md5): {'passed' if not nh else 'REFUSED ' + str(nh)}")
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
