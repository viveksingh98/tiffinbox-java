#!/usr/bin/env python3
"""c10-unit10/harness/chk10.py — the course's harness, never TiffinBox's. The checker of unit 10's captures (no anchor change).
  chk10.py check NAME FILE   the check of capture NAME over its masked file; prints each fact it read; exit 1 with the failed facts
  chk10.py selftest DIR      every check on its real capture DIR/NAME.m (must pass) and on planted copies (one fact broken each; must be refused)
  chk10.py plantself FILE    the plants capture itself: a copy with one plant line turned to PASSED must be refused
  chk10.py hash DIR          files and md5 of a tree (sorted 'path md5' lines; target/, .m2-demo/, secrets/, .harness/ left out) — chk07's
Every check also runs HYG: no Basic value but the ONE pinned demo header on its labelled line (wire), no `name:password` decode but the
pinned demo decode on its labelled line (wire), no base64-like run of 20+ (a digit, an upper and a lower letter) elsewhere, no certificate,
private key or fingerprint (BEGIN …, colon-separated hex pairs, a SHA-256 hex run), no unmasked session id."""
import hashlib, os, re, sys

SKIP = {"target", ".m2-demo", "secrets", ".harness"}
def thash(d):
    fs = []
    for root, dirs, files in os.walk(d, followlinks=True):
        dirs[:] = sorted(x for x in dirs if x not in SKIP)
        for f in sorted(files): fs.append(os.path.relpath(os.path.join(root, f), d))
    lines = [f"{p} {hashlib.md5(open(os.path.join(d, p), 'rb').read()).hexdigest()}" for p in sorted(fs)]
    return len(lines), hashlib.md5(("\n".join(lines) + "\n").encode()).hexdigest()

DEMO = {"545adf30ed795bdfb375f19c219eec72", "facb576aaef4c5c03f619380bd718da0"}   # gate v4's SHOW10["10"]: the demo header, the demo decode
LABEL = "demo value, never valid"
BASIC = re.compile(r"Authorization:\s*Basic\s+(?!<)[A-Za-z0-9+/]{4,}={0,2}")
DECODED = re.compile(r"(?<![\w/.@-])(?!(?i:sha1|sha224|sha256|sha384|sha512|md5|https?|urn|file|jdbc|mailto|ldaps?|classpath|sha|head|env)\b)(?![0-9a-f]{7,40}:)[A-Za-z][A-Za-z0-9._-]{0,59}:(?=[A-Za-z0-9_+/=-]*[0-9])(?=[A-Za-z0-9_+/=-]*[A-Za-z])[A-Za-z0-9_+/=-]{16,}(?![\w:+/=<-])")

def hyg(name, t):
    out = []
    for l in t.splitlines():
        ll = l
        for rx in (BASIC, DECODED):
            for m in rx.finditer(l):
                if hashlib.md5(m.group(0).encode()).hexdigest() in DEMO and LABEL in l and name == "wire": ll = ll.replace(m.group(0), ""); continue
                out.append("a Basic value" if rx is BASIC else "a decoded name:password")
        for w in re.findall(r"[A-Za-z0-9+/]{20,}", ll.replace("/", " ")):
            if re.search(r"\d", w) and re.search(r"[A-Z]", w) and re.search(r"[a-z]", w): out.append("a base64-like run"); break
        if re.search(r"-----BEGIN ", ll): out.append("a PEM block")
        if re.search(r"(?i)\b[0-9a-f]{2}(?::[0-9a-f]{2}){15,}\b", ll): out.append("a fingerprint")
        if re.search(r"[0-9a-f]{64}", ll): out.append("a hex run of 64")
        if re.search(r"JSESSIONID=(?!<)[A-Za-z0-9]", ll): out.append("a session id")
    return sorted(set(out))

def R(rx): return lambda t: re.search(rx, t, re.M) is not None
def E(s): return lambda t: s in t

FACTS = {
  "build": [
    ("before and after are links to ../c10-unit09/after", E("before -> ../c10-unit09/after · after -> ../c10-unit09/after")),
    ("before/ = after/ = c10-tiffinbox by files and md5 (143)", lambda t: (lambda m: bool(m) and m.group(1, 2) == m.group(3, 4) and m.group(1) == "143")(
        re.search(r"\.\./c10-unit09/after\): \((\d+), '([0-9a-f]{32})'\) · \.\./c10-tiffinbox: \((\d+), '([0-9a-f]{32})'\)", t))),
    ("c10-tiffinbox's git tree = HEAD:c10-unit09/after = 8194d462…, 0 status lines", R(r"git tree (8194d462[0-9a-f]{32}) · HEAD:c10-unit09/after \1 · its status lines 0$")),
    ("the build: exit 0, 0 downloads, BUILD SUCCESS", E("exit 0 · Downloading lines 0 · BUILD SUCCESS")),
    ("the seed clone, .harness and a stray .key / .pem are git-ignored", E("git-ignored: yes · .harness git-ignored: yes · a .key / .pem outside secrets/ git-ignored: yes")),
    ("BOOT-INF/lib 172, Spring Security 7.1.3, H2 2.5.250", R(r"BOOT-INF/lib: 172 · Spring Security jars: spring-security-config-7\.1\.3\.jar spring-security-web-7\.1\.3\.jar · H2: h2-2\.5\.250\.jar$")),
    ("the chain: httpBasic 1, formLogin 1, 0 csrf( lines, 0 ignoringRequestMatchers", E("httpBasic(Customizer.withDefaults()) 1 · formLogin 1 · a csrf( line in main sources 0 · ignoringRequestMatchers 0")),
  ],
  "challenge": [
    ("no credential -> 401 JSON", R(r"^-> 401 application/json$")),
    ("exactly one WWW-Authenticate: Basic realm=\"Realm\", charset=\"UTF-8\"", lambda t: 'WWW-Authenticate: Basic realm="Realm", charset="UTF-8"' in t and "WWW-Authenticate lines 1 " in t),
    ("the body is Boot's 401 for /revenue", E('"status":401,"error":"Unauthorized","path":"/revenue"}')),
    ("a browser's ask (Accept: text/html) -> 302 to /login", E("(a browser's ask) -> 302 Location http://127.0.0.1:<port>/login")),
  ],
  "wire": [
    ("the demo header direct -> 401", E("the fixture's demo header (the user 'demo') GET /revenue -> 401")),
    ("Asha with the demo password -> 401", E("Asha with the demo password GET /revenue -> 401")),
    ("controls: Asha 200, Ravi 200 (real credentials, direct)", E("Asha GET /revenue -> 200 · Ravi GET /api/v1/customers/Ravi -> 200")),
    ("via the plain relay, the demo header -> 401; its file 600", lambda t: "via the relay, the demo header GET /revenue -> 401" in t and "the relay's file: mode 600" in t),
    ("the relay's bytes: 1 'Authorization: Basic' line, 44 base64 characters", R(r"'Authorization: Basic' lines 1 · the value 44 base64 characters$")),
    ("the header shown = the pinned demo header, labelled", lambda t: any(hashlib.md5(m.group(0).encode()).hexdigest() == "545adf30ed795bdfb375f19c219eec72" and LABEL in l
        for l in t.splitlines() if l.startswith("  the header as it crossed the wire: ") for m in BASIC.finditer(l))),
    ("its one decode = the pinned demo decode, labelled; = the fixture's pair", lambda t: "the decode = the fixture's demo pair: yes · split at the first colon: the name 'demo', a password of 27 characters" in t
        and any(hashlib.md5(m.group(0).encode()).hexdigest() == "facb576aaef4c5c03f619380bd718da0" and LABEL in l
                for l in t.splitlines() if l.startswith("  its one decode (base64): ") for m in DECODED.finditer(l))),
    ("the run's own credentials in the relay's bytes: 0 hits (8 forms); planted control 1", lambda t: re.search(r"computed in memory\): 0 hits of 8 forms$", t, re.M) is not None
        and "with Asha's real header added in memory: 1 hit(s)" in t),
  ],
  "tls": [
    ("said as a TLS listener on this Mac, a stand-in, not TiffinBox; unit 40 named", E("A TLS LISTENER ON THIS MAC (harness/tls10.py, a Python stand-in, NOT TiffinBox; TiffinBox's own TLS is unit 40's)")),
    ("certificate and key 600, git-ignored, never printed", E("modes 600 600 · git-ignored: yes · never printed")),
    ("via the TLS relay -> 401 (the listener's answer)", E("curl trusting only this run's certificate -> 401")),
    ("the relay's bytes start 0x16 and hold 0 Authorization, 0 demo values", E("first byte 0x16 (a TLS handshake record = 0x16) · 'Authorization' 0 · the demo base64 value 0 · 'Basic' 0 · the fixture's decode 0")),
    ("after decryption at the listener: 1 header, 1 value, = the fixture's", E("after decryption: 'Authorization: Basic' lines 1 · the same demo value 1 · = the fixture's header: yes")),
    ("the run's own credentials: 0 in the relay's bytes, 0 at the listener", E("(computed in memory, 8 forms): in the TLS relay's bytes 0 · at the TLS listener on this Mac 0")),
    ("key, certificate, byte files deleted; 0 listeners 21491-21493", E("both byte files deleted: yes · listeners 21491-21493 0")),
  ],
  "every": [
    ("request 1: 200, 1 app_user statement, 0 Set-Cookie", E("request 1 -> 200 · app_user statements 1 · Set-Cookie lines 0")),
    ("request 2: 200, 1 app_user statement, 0 Set-Cookie", E("request 2 -> 200 · app_user statements 1 · Set-Cookie lines 0")),
    ("2 of 2 requests read 1 statement; 0 of 2 set a cookie", E("exactly 1 app_user statement: 2 of 2 · requests that set a cookie: 0 of 2")),
    ("the statement is the user lookup by name", E("from app_user aue1_0 where aue1_0.username=?")),
  ],
  "wrong": [
    ("a wrong password -> 401", R(r"^  -> 401$")),
    ("the log names BadCredentialsException (the stored value did not match)", E("BadCredentialsException Failed to authenticate since password does not match stored value")),
  ],
  "csrf": [
    ("a Basic POST without the token -> 403", E("without a CSRF token -> 403")),
    ("the log: Invalid CSRF token, 403", E("Invalid CSRF token found for http://127.0.0.1:<port>/customers Responding with 403 status code")),
    ("the CSRF client read 1 field of 96 url-safe characters", E("-> 200 · _csrf fields 1 · length 96 · alphabet [A-Za-z0-9_-] only: True")),
    ("with the session's token -> 201, Kiran stored 200", lambda t: "(X-CSRF-TOKEN from the 600 file) -> 201" in t and "GET /api/v1/customers/Kiran as Asha -> 200" in t),
    ("the client refuses to send without a token (exit 1)", E("the CSRF client with no token file: CSRF token missing — write not sent (exit 1)")),
    ("the anchor stopped by SIGTERM (143)", E("anchor stopped by SIGTERM (exit 143)")),
  ],
  "disabled": [
    ("start 1: Ravi 200, Asha 200", E("start 1: Ravi GET /api/v1/customers/Ravi -> 200 · Asha GET /revenue -> 200")),
    ("H2's shell switched exactly 1 row off", E("(Update count: 1, <ms> ms)")),
    ("rows: Ravi FALSE, the other four TRUE", E("rows now: Asha | TRUE,Meera | TRUE,Priya | TRUE,Ravi | FALSE,Sunil | TRUE")),
    ("start 2: Ravi 401, Asha 200", E("start 1's passwords): Ravi -> 401 · Asha GET /revenue -> 200")),
    ("the log names DisabledException", E("the log for Ravi: DisabledException User is disabled")),
    ("both starts stopped by SIGTERM (143)", lambda t: t.count("stopped by SIGTERM (exit 143)") == 2),
  ],
  "exercise": [
    ("the line, 11 words", E("Make it pass without weakening anything. (11 words)")),
    ("broken: 403, Kiran 404, FAIL, exit 1 — under both shells", lambda t: t.count("-> 403 · then GET /api/v1/customers/Kiran -> 404 · stopped by SIGTERM (exit 143)\nFAIL: the Basic POST answered 403") == 2),
    ("solution: 201, Kiran 200, PASS, exit 0 — under both shells", lambda t: t.count("-> 201 · then GET /api/v1/customers/Kiran -> 200 · stopped by SIGTERM (exit 143)\nPASS: CSRF on") == 2 and t.count("PASS: CSRF on, the POST carried the session's token: 201, Kiran stored (200)\n   exit 0") == 2),
    ("refused by name (csrf disable, 1 line), nothing started, exit 1 — under both shells", lambda t: t.count("refused: lines switching CSRF off (csrf(...disable...) or ignoringRequestMatchers) 1\nFAIL: CSRF switched off (1 line(s))") == 2),
    ("every check's exit: 1 0 1, twice", lambda t: re.findall(r"^   exit (\d)$", t, re.M) == ["1", "0", "1", "1", "0", "1"]),
    ("the shells ran clean (no zsh glob error)", lambda t: "no matches found" not in t and t.count("-- zsh -f exercise/check.sh") == 3 and t.count("-- bash exercise/check.sh") == 3),
  ],
  "plants": [
    ("the gate refused all 9 plants", lambda t: len(re.findall(r"^  plant .*: refused \(", t, re.M)) == 9 and "PASSED" not in t),
    ("the gate's near miss passed", E("a lower-case md5): passed")),
    ("the gate's mask control held", E("a run's real header masked to <base64>: yes")),
    ("chk10 selftest: every real capture passed, 0 plants passed, every fact planted", R(r"^chk10 selftest: 9 real captures passed, \d+ plants refused, 0 plants passed$")),
  ],
}

def check(name, t, quiet=False):
    fails, seen = [], []
    for fact, f in FACTS[name]:
        ok = bool(f(t)); seen.append(("ok  " if ok else "FAIL") + " " + fact)
        if not ok: fails.append(fact)
    h = hyg(name, t)
    seen.append(("ok  " if not h else "FAIL") + " HYG: no credential but the labelled demo values, no certificate, key or fingerprint" + ("" if not h else " — " + ", ".join(h)))
    if h: fails.append("HYG")
    if not quiet:
        print(f"  chk10 {name}: " + ("PASS" if not fails else "REFUSED") + f" ({len(seen)} facts)")
        for s in seen: print("     " + s)
    return not fails

# plant values made at run time (never a literal credential in this file — the secrets gate would rightly refuse it)
import base64 as _b, secrets as _s
_PW = _s.token_hex(16)
RUNHDR = "Authorization: Basic " + _b.b64encode(f"Asha:{_PW}".encode()).decode()
RUNDEC = f"Asha:{_PW}"
DEMOHDR_OFF = None
def _demo_off(t):
    m = re.search(r"Authorization: Basic ([A-Za-z0-9+/=]+) \(", t)
    return m.group(0), m.group(0).replace(m.group(1), m.group(1)[:-3] + ("A" if m.group(1)[-3] != "A" else "B") + m.group(1)[-2:])
# one plant per fact: (capture, the fact's index or "HYG", old, new). Each must make check() refuse.
PLANTS = [
  ("build", 0, "after -> ../c10-unit09/after", "after -> ../c10-unit08/after"),
  ("build", 1, "../c10-tiffinbox: (143, '", "../c10-tiffinbox: (144, '"),
  ("build", 2, "its status lines 0", "its status lines 1"),
  ("build", 3, "Downloading lines 0", "Downloading lines 3"),
  ("build", 4, "outside secrets/ git-ignored: yes", "outside secrets/ git-ignored: no"),
  ("build", 5, "BOOT-INF/lib: 172", "BOOT-INF/lib: 173"),
  ("build", 6, "a csrf( line in main sources 0", "a csrf( line in main sources 1"),
  ("challenge", 0, "-> 401 application/json", "-> 200 application/json"),
  ("challenge", 1, 'Basic realm="Realm", charset="UTF-8"', 'Bearer'),
  ("challenge", 2, '"path":"/revenue"}', '"path":"/kitchen"}'),
  ("challenge", 3, "-> 302 Location", "-> 401 Location"),
  ("challenge", "HYG", "JSESSIONID=<session>", "JSESSIONID=" + _s.token_hex(16).upper()),
  ("wire", 0, "(the user 'demo') GET /revenue -> 401", "(the user 'demo') GET /revenue -> 200"),
  ("wire", 1, "Asha with the demo password GET /revenue -> 401", "Asha with the demo password GET /revenue -> 200"),
  ("wire", 2, "Ravi GET /api/v1/customers/Ravi -> 200", "Ravi GET /api/v1/customers/Ravi -> 401"),
  ("wire", 3, "the relay's file: mode 600", "the relay's file: mode 644"),
  ("wire", 4, "the value 44 base64 characters", "the value 52 base64 characters"),
  ("wire", 5, "never valid)\n  its one decode", "a demo)\n  its one decode"),
  ("wire", 6, "a password of 27 characters", "a password of 32 characters"),
  ("wire", 7, "0 hits of 8 forms", "1 hits of 8 forms"),
  ("wire", 7, "added in memory: 1 hit(s)", "added in memory: 0 hit(s)"),
  ("wire", "HYG", "  the relay's file: mode 600", "  the relay's file: mode 600 · " + RUNHDR + " (demo value, never valid)"),
  ("wire", "HYG", "  the relay's file: mode 600", "  the relay's file: mode 600 · decode " + RUNDEC + " (demo value, never valid)"),
  ("tls", 0, "NOT TiffinBox; TiffinBox's own TLS is unit 40's", "TiffinBox's TLS"),
  ("tls", 1, "modes 600 600", "modes 600 644"),
  ("tls", 2, "certificate -> 401", "certificate -> 000"),
  ("tls", 3, "'Authorization' 0 · the demo base64 value 0", "'Authorization' 1 · the demo base64 value 1"),
  ("tls", 4, "'Authorization: Basic' lines 1 · the same demo value 1", "'Authorization: Basic' lines 0 · the same demo value 0"),
  ("tls", 5, "at the TLS listener on this Mac 0", "at the TLS listener on this Mac 1"),
  ("tls", 6, "listeners 21491-21493 0", "listeners 21491-21493 1"),
  ("tls", "HYG", "never printed", "never printed · -----BEGIN CERTIFICATE-----"),
  ("tls", "HYG", "never printed", "never printed · SHA256 Fingerprint=" + ":".join(_s.token_hex(1).upper() for _ in range(32))),
  ("every", 0, "request 1 -> 200 · app_user statements 1", "request 1 -> 200 · app_user statements 2"),
  ("every", 1, "request 2 -> 200 · app_user statements 1 · Set-Cookie lines 0", "request 2 -> 200 · app_user statements 1 · Set-Cookie lines 1"),
  ("every", 2, "2 of 2 · requests that set a cookie: 0 of 2", "1 of 2 · requests that set a cookie: 0 of 2"),
  ("every", 3, "where aue1_0.username=?", "where aue1_0.password_hash is null"),
  ("wrong", 0, "  -> 401", "  -> 200"),
  ("wrong", 1, "BadCredentialsException", "DisabledException"),
  ("csrf", 0, "without a CSRF token -> 403", "without a CSRF token -> 201"),
  ("csrf", 1, "Invalid CSRF token found", "Expected CSRF token not found"),
  ("csrf", 2, "length 96", "length 36"),
  ("csrf", 3, "the 600 file) -> 201", "the 600 file) -> 403"),
  ("csrf", 4, "write not sent (exit 1)", "write not sent (exit 0)"),
  ("csrf", 5, "anchor stopped by SIGTERM (exit 143)", "anchor stopped by SIGTERM (exit 137)"),
  ("disabled", 0, "start 1: Ravi GET /api/v1/customers/Ravi -> 200", "start 1: Ravi GET /api/v1/customers/Ravi -> 401"),
  ("disabled", 1, "(Update count: 1,", "(Update count: 0,"),
  ("disabled", 1, "(Update count: 1, <ms> ms)", "(Update count: 1, 5 ms)"),
  ("disabled", 2, "Ravi | FALSE", "Ravi | TRUE"),
  ("disabled", 3, "Ravi -> 401 · Asha", "Ravi -> 200 · Asha"),
  ("disabled", 4, "DisabledException User is disabled", "BadCredentialsException"),
  ("disabled", 5, "dis2 stopped by SIGTERM (exit 143)", "dis2 stopped by SIGTERM (exit 137)"),
  ("exercise", 0, "(11 words)", "(26 words)"),
  ("exercise", 1, "Kiran -> 404 · stopped by SIGTERM (exit 143)\nFAIL", "Kiran -> 404 · stopped by SIGTERM (exit 143)\nPASS"),
  ("exercise", 2, "-> 201 · then GET /api/v1/customers/Kiran -> 200", "-> 201 · then GET /api/v1/customers/Kiran -> 404"),
  ("exercise", 3, "ignoringRequestMatchers) 1\nFAIL", "ignoringRequestMatchers) 0\nFAIL"),
  ("exercise", 4, "   exit 0", "   exit 1"),
  ("exercise", 5, "-- zsh -f exercise/check.sh", "exercise/check.sh:17: no matches found: x\n-- zsh -f exercise/check.sh"),
]

def selftest(d):
    real = refused = passed = 0
    for n in FACTS:
        if n == "plants": continue
        t = open(os.path.join(d, n + ".m"), encoding="utf-8").read()
        if not check(n, t, quiet=True): print(f"  REAL capture {n} does not pass its own check"); check(n, t); return 1
        real += 1
    plants = list(PLANTS)
    w = open(os.path.join(d, "wire.m"), encoding="utf-8").read()
    old, off = _demo_off(w); plants.append(("wire", 5, old, off))           # the demo header one character off, still labelled
    for n, idx, old, new in plants:
        t = open(os.path.join(d, n + ".m"), encoding="utf-8").read()
        if old not in t: print(f"  plant {n}/{idx}: its text is not in the capture ({old[:50]!r}) — a plant that cannot apply"); return 1
        ok = check(n, t.replace(old, new, 1), quiet=True)
        if ok: passed += 1; print(f"  plant {n}/{idx} PASSED — the check cannot distinguish it")
        else: refused += 1
    covered = {(n, i) for n, i, _, _ in plants}
    missing = [(n, i) for n in FACTS if n != "plants" for i in range(len(FACTS[n])) if (n, i) not in covered]
    print(f"  plants per fact: {len(covered)} facts planted (HYG rows included); facts with no plant: {len(missing)} {missing if missing else ''}".rstrip())
    print(f"chk10 selftest: {real} real captures passed, {refused} plants refused, {passed} plants passed")
    return 0 if passed == 0 and not missing else 1

def plantself(p):
    t = open(p, encoding="utf-8").read()
    bad = [t.replace(": refused (", ": PASSED - the gate cannot refuse it (", 1), t.replace(" 0 plants passed", " 1 plants passed"),
           t.replace("a run's real header masked to <base64>: yes", "a run's real header masked to <base64>: NO"), t.replace("md5): passed", "md5): REFUSED")]
    r = [check("plants", b, quiet=True) for b in bad]
    print(f"  plants check on {len(bad)} planted copies: {'all refused' if not any(r) else 'one PASSED'}")
    return 1 if any(r) else 0

if __name__ == "__main__":
    a = sys.argv[1:]
    if a[0] == "hash": print(thash(a[1]))
    elif a[0] == "check": sys.exit(0 if check(a[1], open(a[2], encoding="utf-8").read()) else 1)
    elif a[0] == "selftest": sys.exit(selftest(a[1]))
    elif a[0] == "plantself": sys.exit(plantself(a[1]))
