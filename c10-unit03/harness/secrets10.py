# THE SECRETS GATE (S10.6 / S10.25 / R.596) + S10.21's shape-keeping masks — Course 10, boundary B6 2026-11-30. Copied from gate draft v3
# (`_research/s1-blue-2026-11-30/drafts/secrets_gate_draft.py`, md5 d138e0f0aa044020398807e129e116c9; plants 18/18 refused, near misses 16/16,
# masks 10/10) with two edits only: this header replaces the draft's first line, and the self-test's verdict line reads 'secrets gate: OK'.
# check_unit10.py loads it only through load_secrets10(), which refuses any md5 but check_unit10.SECRETS10_MD5.
# v3 (BLUE C10-S1 2026-11-30, RED row 4): refuses and masks a session id and a CSRF value BY SHAPE — `SessionId=<32 hex>` (DEBUG
# BasicAuthenticationFilter), `HttpSession <32 hex>` (TRACE HttpSessionSecurityContextRepository), any upper-case 32-hex run (Tomcat's id
# wherever a logger prints it), a raw `_csrf` hidden field in either attribute order and a `_csrf=` form value — each with a plant and a near miss.
import base64, hashlib, os, re, secrets, sys

PATS = [
    ("basic-auth", re.compile(r"Authorization:\s*Basic\s+(?!<)[A-Za-z0-9+/]{4,}={0,2}", re.I)),
    ("session-cookie", re.compile(r"\b(?:JSESSIONID|SESSION)=(?!<)[A-Za-z0-9+/_=-]{8,}")),
    ("remember-me", re.compile(r"\bremember-me=(?!<)[A-Za-z0-9+/_=-]{8,}")),
    ("private-key", re.compile(r"-----BEGIN (?:[A-Z]+ )?PRIVATE KEY-----")),
    ("client-secret", re.compile(r"\bclient[_-]?secret\s*[=:]\s*(?!<)\S+", re.I)),
    ("jwt", re.compile(r"\beyJ[A-Za-z0-9_-]{4,}\.[A-Za-z0-9_-]{4,}\.[A-Za-z0-9_-]{4,}")),
    ("csrf-header", re.compile(r"\bX-(?:CSRF|XSRF)-TOKEN:\s*(?!<)\S+", re.I)),
    ("admin-password", re.compile(r"(?<![A-Za-z])(?:admin|bind|root|keycloak)[_-]?(?:password|pass|pwd)\s*[=:]\s*(?!<)\S+", re.I)),
    ("bcrypt-unmasked", re.compile(r"\$2[aby]\$\d\d\$(?!<)[./A-Za-z0-9]{53}")),
    ("session-id-shape", re.compile(r"(?:\bSessionId=|\bHttpSession\s+|\bsession(?:[ _-]?id)?[=:]\s*)(?!<)[0-9A-Fa-f]{32}\b", re.I)),
    ("hex32-upper", re.compile(r"(?<![0-9A-Za-z])[0-9A-F]{32}(?![0-9A-Za-z])")),
    ("csrf-field", re.compile(r"<input\b(?=[^>]*\bname=\"_csrf\")[^>]*\bvalue=\"(?!<)[A-Za-z0-9_=-]{20,}\"")),
    ("csrf-param", re.compile(r"(?<![A-Za-z0-9])_csrf=(?!<)[A-Za-z0-9_%=-]{20,}")),
]
ALLOW_ENV = {"PATH", "HOME", "LANG", "JAVA_HOME", "USER", "LOGNAME", "SHELL", "TMPDIR", "PWD", "OLDPWD", "TERM", "SHLVL", "_", "LC_ALL",
             "LC_CTYPE", "XPC_FLAGS", "XPC_SERVICE_NAME", "__CF_USER_TEXT_ENCODING", "SSH_AUTH_SOCK", "COMMAND_MODE", "TERM_PROGRAM",
             "TERM_PROGRAM_VERSION", "TERM_SESSION_ID", "COLORTERM", "LaunchInstanceID", "SECURITYSESSIONID", "MallocNanoZone"}

def problems(text, run_values=()):
    out = [name for name, rx in PATS if rx.search(text)]
    out += ["run-value" for v in run_values if v and v in text]
    # the real-secret check: any value of the gate-runner's own environment outside the allow set, 8+ chars, compared in memory
    for k, v in os.environ.items():
        if k not in ALLOW_ENV and len(v) >= 8 and not v.startswith("/") and v in text:   # a path value is a path, not a secret (v1 refused PATH by HOMEBREW_PREFIX)
            out.append("env:" + k)            # reported by NAME only, never the value
    return out

# S10.21: shape-keeping masks
MASKS = [
    (re.compile(r"(\$2[aby]\$\d\d\$)[./A-Za-z0-9]{53}"), r"\1<53>"),
    (re.compile(r"(\beyJ[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+\.)[A-Za-z0-9_-]+"), r"\1<sig>"),
    (re.compile(r"((?:JSESSIONID|SESSION)=)[A-Za-z0-9+/_=-]+"), r"\1<session>"),
    (re.compile(r"(\bSessionId=|\bHttpSession\s+)[0-9A-Fa-f]{32}\b"), r"\1<session>"),
    (re.compile(r"(?<![0-9A-Za-z])[0-9A-F]{32}(?![0-9A-Za-z])"), r"<session>"),
    (re.compile(r"(<input\b(?=[^>]*\bname=\"_csrf\")[^>]*\bvalue=\")[A-Za-z0-9_=-]{20,}"), r"\1<csrf>"),
    (re.compile(r"((?<![A-Za-z0-9])_csrf=)[A-Za-z0-9_%=-]{20,}"), r"\1<csrf>"),
    (re.compile(r"(X-(?:CSRF|XSRF)-TOKEN: )[A-Za-z0-9_=-]+"), r"\1<csrf>"),
    (re.compile(r"(\bstate=)[A-Za-z0-9_%=-]+"), r"\1<state>"),
    (re.compile(r"(\bnonce=)[A-Za-z0-9_%=-]+"), r"\1<nonce>"),
    (re.compile(r"(\btotp(?:Code)?[=:]\s*)\d{6}\b"), r"\1<totp>"),
]
def mask(t):
    for rx, rep in MASKS:
        t = rx.sub(rep, t)
    return t

if __name__ == "__main__":
    own = "c10s1-" + secrets.token_hex(12)
    os.environ["C10_GATE_PLANT"] = own                       # a scratch variable exported for this test only
    run_token = secrets.token_hex(16)
    plants = ["Authorization: Basic dXNlcjpwYXNz", "Cookie: JSESSIONID=" + secrets.token_hex(16).upper(), "-----BEGIN PRIVATE KEY-----",
              "client_secret=abc", "eyJhbGciOiJSUzI1NiJ9.eyJzdWIiOiJBc2hhIn0.c2lnbmF0dXJl", "the run's token " + run_token,
              "Cookie: SESSION=" + base64.b64encode(secrets.token_bytes(24)).decode(), "remember-me=" + base64.b64encode(secrets.token_bytes(24)).decode(),
              "X-CSRF-TOKEN: " + secrets.token_urlsafe(48), "X-XSRF-TOKEN: " + secrets.token_urlsafe(36), "KEYCLOAK_ADMIN_PASSWORD=hunter2hunter2",
              "a captured line holding " + own,
              # v3 shapes (RED C10-S1 row 4): each one passed v2
              "o.s.s.w.a.www.BasicAuthenticationFilter : Set SecurityContextHolder to UsernamePasswordAuthenticationToken [... SessionId=" + secrets.token_hex(16).upper() + "], Granted Authorities=[OWNER]]",
              "Did not find SecurityContext in HttpSession " + secrets.token_hex(16).upper() + " using the SPRING_SECURITY_CONTEXT session attribute",
              "Created HttpSession " + secrets.token_hex(16).upper() + " for request",
              '<input name="_csrf" type="hidden" value="' + secrets.token_urlsafe(72) + '" />',
              '<input type="hidden" value="' + secrets.token_urlsafe(72) + '" name="_csrf"/>',
              "name=Bina&_csrf=" + secrets.token_urlsafe(72)]
    near = ['WWW-Authenticate: Basic realm="Realm"', "JSESSIONID=<masked>", "the word Authorization", "{bcrypt}<masked>",
            "SESSION=<session>", "X-CSRF-TOKEN: <csrf>", "PATH=" + os.environ.get("PATH", "/usr/bin"), "HOME=" + os.environ.get("HOME", "/"),
            # v3 near misses: the masked forms, a lower-case md5 (every capture hash), a 31- and a 33-character run, the field's name alone
            "SessionId=<session>], Granted Authorities=[OWNER]", "Did not find SecurityContext in HttpSession <session> using the SPRING_SECURITY_CONTEXT",
            "the seven 466c20ed7e0d5439cb052f32ce09de1b", "id " + "A" * 31, "id " + "B" * 33, '<input name="_csrf" type="hidden" value="<csrf>" />',
            "_csrf=<csrf>", 'fields `_csrf` (masked), `username`, `password`']
    ok = True
    for p in plants:
        pr = problems(p, [run_token])
        if not pr: ok = False
        print(f"  plant {'REFUSED' if pr else 'PASSED (BAD)'} {pr} :: {mask(p)[:22]}… (printed masked: a print of a plant is itself a capture)")
    for n in near:
        pr = problems(n, [run_token])
        if pr: ok = False
        print(f"  near miss {'passed' if not pr else 'REFUSED (BAD) ' + str(pr)} :: {n[:40] if not n.startswith(('PATH','HOME')) else n[:5] + '<allow-listed value>'}")
    print("the planted environment value's hit, by name:", [x for x in problems("x " + own) if x.startswith("env:")])
    # S10.21 on two runs' captures
    for label, gen in (("bcrypt", lambda: "{bcrypt}$2a$10$" + "".join(secrets.choice("./ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789") for _ in range(53))),
                       ("jwt sig", lambda: "eyJhbGciOiJSUzI1NiJ9.eyJzdWIiOiJBc2hhIn0." + secrets.token_urlsafe(32)),
                       ("session", lambda: "Set-Cookie: JSESSIONID=" + secrets.token_hex(16).upper() + "; Path=/; HttpOnly"),
                       ("csrf", lambda: '<input type="hidden" name="_csrf" value="' + secrets.token_urlsafe(72) + '"/>'),
                       ("SessionId", lambda: "[RemoteIpAddress=127.0.0.1, SessionId=" + secrets.token_hex(16).upper() + "]"),
                       ("HttpSession", lambda: "Did not find SecurityContext in HttpSession " + secrets.token_hex(16).upper() + " using"),
                       ("csrf field, name first", lambda: '<input name="_csrf" type="hidden" value="' + secrets.token_urlsafe(72) + '" />'),
                       ("state", lambda: "Location: /authorize?state=" + secrets.token_urlsafe(24)),
                       ("nonce", lambda: "&nonce=" + secrets.token_urlsafe(24)),
                       ("totp", lambda: "totp=%06d" % secrets.randbelow(10**6))):
        a, b = gen(), gen()
        hm = hashlib.md5(mask(a).encode()).hexdigest() == hashlib.md5(mask(b).encode()).hexdigest()
        hu = hashlib.md5(a.encode()).hexdigest() != hashlib.md5(b.encode()).hexdigest()
        print(f"  S10.21 {label}: masked equal {hm} · unmasked differ {hu} · masked form {mask(a)[:70]}")
        ok = ok and hm and hu
    print("secrets gate:", "OK" if ok else "FAIL"); sys.exit(0 if ok else 1)
