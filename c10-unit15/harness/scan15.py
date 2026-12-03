"""U15 re-probe 2026-12-03 secrets scan: gate v4 (problems4, unit 15) + this run's generated values over every filed file; plants must hit.
Differs from the 12-02 scan.py in ONE measured way: SAML signature / certificate / digest values are collected with ANY namespace prefix
(Keycloak 26.8.2 writes `dsig:`; the 12-02 pattern `(?:ds:)?SignatureValue` matched none of them). Also a SHAPE pass: any base64 run of
>= 200 characters in a filed file is reported (a signature or certificate body pasted raw), with planted controls.
Usage: python3 -I -B scan15.py SECRETS10V4_PATH SCRATCH_SECRETS_DIR FILED_DIR [FILED_DIR ...]. Prints counts and kinds, never a value."""
import sys, os, re, json, importlib.util, html, base64

v4path, SEC, dirs = sys.argv[1], sys.argv[2], sys.argv[3:]
spec = importlib.util.spec_from_file_location("secrets10v4", v4path)
g = importlib.util.module_from_spec(spec); sys.path.insert(0, os.path.dirname(v4path)); spec.loader.exec_module(g)

vals = set()
SIGRE = re.compile(r"<(?:[A-Za-z0-9]+:)?(?:SignatureValue|X509Certificate|DigestValue)>([^<]+)<")
for dp, _, fs in os.walk(SEC):
    for f in fs:
        p = os.path.join(dp, f)
        t = open(p, errors="replace").read()
        if f == "token.json":
            try: d = json.loads(t); vals.update(v for k, v in d.items() if k.endswith("token") and isinstance(v, str))
            except Exception: pass
            continue
        if f == "after.html":
            m = re.search(r'name="SAMLResponse"\s+value="([^"]+)"', t)
            if m: vals.add(html.unescape(m.group(1)))
            continue
        if f.endswith(".xml"):
            for m in SIGRE.finditer(t): vals.add(re.sub(r"\s", "", m.group(1)))
            for m in re.finditer(r'\b(?:ID|SessionIndex)="([^"]+)"', t):
                if not m.group(1).startswith("http"): vals.add(m.group(1))
            continue
        if f.endswith(".pem"):   # continuation 3: a PEM key/cert body — every body line is a run value (40-char windows catch a partial paste)
            vals.update(l.strip() for l in t.splitlines() if l.strip() and "-----" not in l)
            continue
        if f.endswith(".env"):
            for line in t.splitlines():
                if "=" in line: vals.add(line.split("=", 1)[1].strip())
            continue
        if f == "bearer.hdr": vals.add(t.strip().split(" ")[-1]); continue
        if f == "jar.txt":
            for line in t.splitlines():
                parts = line.split("\t")
                if len(parts) >= 7: vals.add(parts[6])
            continue
        s = t.strip()
        if len(s) >= 6 and "\n" not in s and len(s) < 200: vals.add(s)
vals = {v for v in vals if len(v) >= 6 and v != "c10admin" and not v.startswith(("http://127.0.0.1", "https://127.0.0.1"))}  # loopback URLs are addresses, not secrets (12-03 C3: the IdP SSO URL over-collected)
print(f"run values collected: {len(vals)} (never printed); signature/cert/digest values among them: "
      f"{sum(1 for v in vals if len(v) in (44, 344, 904))}")

B64 = re.compile(r"[A-Za-z0-9+/]{200,}={0,2}|-----BEGIN [A-Z ]*(?:PRIVATE KEY|CERTIFICATE)-----")
def present(v, text):
    # a value is present if it appears whole OR (values >= 40 chars) any 40-char window of it appears — a PARTIAL paste of a signature
    # or certificate is a leak too (measured 2026-12-03: a 120-char slice of a 344-char dsig value passed the whole-value test)
    if v in text: return True
    if len(v) < 40: return False
    return any(v[i:i+40] in text for i in range(0, len(v) - 39, 20))
def scan_text(text, unit="15"):
    return [v for v in vals if present(v, text)], g.problems4(text, list(vals), unit=unit), len(B64.findall(text))

total = bad = 0
for d in dirs:
    for dp, _, fs in os.walk(d):
        for f in fs:
            p = os.path.join(dp, f)
            try: text = open(p, errors="replace").read()
            except Exception: continue
            total += 1
            hits, probs, b64 = scan_text(text)
            if hits or probs or b64:
                bad += 1
                print(f"HIT {os.path.relpath(p, os.path.dirname(d))}: run values {len(hits)}; v4 {sorted({str(x).split(':')[0][:40] for x in probs})}; base64>=200 runs {b64}")
print(f"files scanned: {total}; files with a hit: {bad}")

some = sorted(vals, key=len)[len(vals) // 2] if vals else "x"
sig = next((v for v in vals if len(v) == 344), "")
plants = {
    "run value (a generated password/token/cookie)": "line with " + some + " inside",
    "this run's SAML signature value": "SignatureValue " + sig,
    "a certificate-shaped base64 body (no run value)": "cert: " + base64.b64encode(os.urandom(300)).decode(),
    "Boot's generated password line": "Using generated security password: 3f2b8c1e-9a4d-4e2b-8f6a-1c2d3e4f5a6b",
    "base32 totp secret": "totp secret: JBSWY3DPEHPK3PXPJBSWY3DPEHPK3PXP",
    "a PEM private-key header (shape)": "-----BEGIN PRIVATE KEY-----",
    "one line of this run's SP key (a .pem run value)": "key line " + next((v for v in vals if len(v) == 64), "none-collected"),
}
for name, text in plants.items():
    hits, probs, b64 = scan_text(text, "12" if "totp" in name else "15")
    print(f"PLANT {name}: {'HIT' if (hits or probs or b64) else 'MISSED'}")
