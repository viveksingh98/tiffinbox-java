#!/usr/bin/env python3
"""c10-unit03/harness/chk03.py — the course's harness, never TiffinBox's. The checker of unit 03's captures (unit 02's tree, the default chain).
  chk03.py check NAME FILE        the check of capture NAME over its masked file; prints each fact it read; exit 1 with the failed facts
  chk03.py selftest DIR           every check on its real capture (must pass) and on a planted copy (one fact broken; must be refused)
  chk03.py hash DIR               files and md5 of a tree (sorted 'path md5' lines; target/, .m2-demo/, secrets/, .harness/ left out) — chk01's
  chk03.py leaks RAWLOG SECRETS   THE HAZARD'S COUNT (S10.25): the raw TRACE log against the run's own values (read from SECRETS' 600 files,
                                  compared in memory) and by shape (upper-case 32-hex runs; `HttpSession `, `SessionId=`); prints COUNTS ONLY,
                                  each with its planted control (+1) and its near miss (+0) — never a value
  chk03.py trace RAWLOG SECRETS N0..N6   the published view of the TRACE log: the "Will secure" line, the order from request (1)'s "Invoking … (n/N)"
                                  lines, FilterChainProxy lines per request, every security line per request (level, logger, message) — the
                                  receipt masks it by shape (gate v3) before it is printed, hashed or scanned
  chk03.py filters PROBEFILE      the harness bean's servlet-filter registrations (ProbeBase), in Boot's order
  chk03.py vol < in > out         the per-start values masked (object identity hashes, a billing run's id); never a status or a count"""
import base64, hashlib, os, re, secrets, sys
from collections import Counter

def F(cond, fact, fails, seen):
    seen.append(("ok  " if cond else "FAIL") + " " + fact)
    if not cond: fails.append(fact)

SKIP = {"target", ".m2-demo", "secrets", ".harness"}
def thash(d):
    fs = []
    for root, dirs, files in os.walk(d, followlinks=True):
        dirs[:] = sorted(x for x in dirs if x not in SKIP)
        for f in sorted(files): fs.append(os.path.relpath(os.path.join(root, f), d))
    lines = [f"{p} {hashlib.md5(open(os.path.join(d, p), 'rb').read()).hexdigest()}" for p in sorted(fs)]
    return len(lines), hashlib.md5(("\n".join(lines) + "\n").encode()).hexdigest()

LINE = re.compile(r"^\S+\s+(TRACE|DEBUG|INFO|WARN|ERROR)\s+\d+\s+---\s+(?:\[[^\]]*\]\s+)+(\S+)\s+:\s?(.*)$")
def parse(l):
    m = LINE.match(l); return (m.group(1), m.group(2), m.group(3)) if m else None

def vol(t):
    out = []
    for l in t.splitlines():
        l = re.sub(r"@[0-9a-f]{4,8}\b", "@<id>", l)
        l = re.sub(r"\b(?!0{8}-)[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\b", "<run-id>", l)
        out.append(l)
    return "\n".join(out) + ("\n" if t.endswith("\n") else "")

# ---- the hazard's count ------------------------------------------------------------------------------------------------------------
HEX = re.compile(r"(?<![0-9A-Za-z])[0-9A-F]{32}(?![0-9A-Za-z])")
def leaks(rawlog, sdir):
    text = open(rawlog, encoding="utf-8", errors="replace").read(); lines = text.splitlines()
    rd = lambda p: open(os.path.join(sdir, p)).read().strip()
    pw = rd("generated")
    jar = [l.split("\t") for l in open(os.path.join(sdir, "jar")).read().splitlines() if "\tJSESSIONID\t" in l]
    sid = jar[-1][-1].strip() if jar else ""
    csrf = rd("csrfhdr").split(": ", 1)[1] if os.path.exists(os.path.join(sdir, "csrfhdr")) else ""
    tok = rd("tiffinbox/shutdown-token")
    basic = base64.b64encode(f"user:{pw}".encode()).decode()
    def cnt(t, v): return t.count(v) if v else -1
    def nearv(v): return v[:-1] + ("A" if v[-1] != "A" else "B")
    print("THE COUNTS (the raw TRACE log, before any mask; values read from the run's 600 files and compared in memory; never printed):")
    print(f"  log lines {len(lines)} · lines at TRACE {sum(1 for l in lines if (p := parse(l)) and p[0] == 'TRACE')} · at DEBUG {sum(1 for l in lines if (p := parse(l)) and p[0] == 'DEBUG')}")
    # the generated password: Boot's own line by design; anywhere else
    def owner(i):   # the logger of line i: its own header, or the nearest header above a continuation line
        for j in range(i, max(-1, i - 4), -1):
            p = parse(lines[j])
            if p: return p[1]
        return "?"
    tot = cnt(text, pw); own = sum(l.count(pw) for i, l in enumerate(lines) if pw in l and "UserDetailsServiceAutoConfiguration" in owner(i))
    print(f"  the generated password: {tot} occurrence(s) · in Boot's own message (logger UserDetailsServiceAutoConfiguration, its continuation line) {own} · elsewhere {tot - own}"
          f" · control (+ one planted line) {cnt(text + chr(10) + 'planted ' + pw, pw)} · near miss (its last character changed) {cnt(text + chr(10) + nearv(pw), pw)}")
    for name, v in (("the Basic header's base64 (user:<password>)", basic), ("the CSRF token (the session's, 96 characters)", csrf), ("the shutdown token", tok)):
        print(f"  {name}: {cnt(text, v)} · control {cnt(text + chr(10) + 'planted ' + v, v)} · near miss {cnt(text + chr(10) + nearv(v), v)}")
    # session ids: the jar's by value; every session by shape
    occ = HEX.findall(text); ids = Counter(occ)
    jl = Counter((parse(l) or ("?", "?", ""))[1] for l in lines if sid and sid in l)
    print(f"  the jar's session id (by value): {cnt(text, sid)} occurrence(s) on {sum(1 for l in lines if sid and sid in l)} line(s) · loggers {dict(sorted(jl.items()))}"
          f" · control {cnt(text + chr(10) + 'planted ' + sid, sid)}")
    print(f"  every session id BY SHAPE (an upper-case 32-hex run — Tomcat's id): {len(occ)} occurrence(s) of {len(ids)} distinct id(s)"
          f" · the jar's {ids.get(sid, 0)} · the other {len(ids) - (1 if sid in ids else 0)} id(s) {len(occ) - ids.get(sid, 0)}"
          f" · the jar's id among them: {'yes' if sid in ids else 'no'}")
    per = sorted(ids.values(), reverse=True)
    print(f"    occurrences per id, largest first: {per} (the jar's {ids.get(sid, 0)})")
    sl = Counter((parse(l) or ("?", "?", ""))[1] for l in lines if HEX.search(l))
    print(f"    the loggers printing one: {dict(sorted(sl.items()))}")
    for nm, rx in (("HttpSession <32 hex>", r"HttpSession [0-9A-F]{32}"), ("SessionId=<32 hex>", r"SessionId=[0-9A-F]{32}"), ("JSESSIONID=<32 hex>", r"JSESSIONID=[0-9A-F]{32}")):
        lv = Counter((parse(l) or ("?",))[0] for l in lines if re.search(rx, l))
        lg = Counter((parse(l) or ("?", "?"))[1] for l in lines if re.search(rx, l))
        print(f"    by form {nm}: {len(re.findall(rx, text))} · levels {dict(sorted(lv.items()))} · loggers {dict(sorted(lg.items()))}")
    sn = sum(1 for l in lines if "SessionId=null" in l)
    print(f"    SessionId=null lines (no session yet): {sn}")
    pl = "Created HttpSession " + secrets.token_hex(16).upper()
    t2 = text + "\n" + pl; o2 = HEX.findall(t2)
    print(f"  the shape's control (+ one planted 'Created HttpSession <a fresh upper-case 32-hex>' line): {len(o2)} occurrence(s) of {len(set(o2))} distinct id(s)")
    nm = ["HttpSession <session>", "SessionId=<session>", "md5 " + hashlib.md5(b"x").hexdigest(), "id " + secrets.token_hex(16).upper()[:31],
          "id " + secrets.token_hex(17).upper()[:33]]
    t3 = text + "\n" + "\n".join(nm); o3 = HEX.findall(t3)
    print(f"  the shape's near misses (the masked forms, a lower-case md5, a 31- and a 33-character run): {len(o3)} occurrence(s) of {len(set(o3))} distinct id(s)")

# ---- the published view of the TRACE log ---------------------------------------------------------------------------------------------
REQ = ["(1) anonymous GET /customers", "(2) signed in GET /customers", "(3) refused: signed in POST /customers, no CSRF token",
       "the token's fetch: GET /login with the jar", "(4) the token's write", "(5) the shutdown token's POST /shutdown, no CSRF token"]
def trace(rawlog, sdir, marks):
    raw = open(rawlog, encoding="utf-8", errors="replace").read()
    jar = [l.split("\t") for l in open(os.path.join(sdir, "jar")).read().splitlines() if "\tJSESSIONID\t" in l]
    sid = jar[-1][-1].strip() if jar else None
    names = {}
    for v in HEX.findall(raw):   # every session id by shape -> a label by first appearance; the values never leave this function
        if v not in names: names[v] = "<session:jar>" if v == sid else f"<session:other-{sum(1 for x in names.values() if 'other' in x) + 1}>"
    raw = HEX.sub(lambda mm: names[mm.group(0)], raw)
    lines = raw.splitlines(); m = [int(x) for x in marks]
    print(f"-- session ids in this view: by shape, labelled by first appearance — {len(names)} distinct: {', '.join(sorted(names.values()))} (the values: in no file)")
    ws = [p for l in lines[:m[0]] if (p := parse(l)) and p[2].startswith("Will secure any request with filters: ")]
    if ws:
        fl = ws[-1][2].split(": ", 1)[1].split(", ")
        print(f"-- the \"Will secure\" line ({ws[-1][0]} {ws[-1][1]}, at start): {len(fl)} filters: {', '.join(fl)}")
    else:
        print("-- the \"Will secure\" line: absent")
    seg = [lines[m[i]:m[i + 1]] for i in range(len(m) - 1)]
    inv = [re.search(r"Invoking (\w+) \((\d+)/(\d+)\)", p[2]) for l in seg[0] if (p := parse(l))]
    inv = [x for x in inv if x]; seen = [];
    for x in inv:
        if (x.group(1), x.group(2)) not in seen: seen.append((x.group(1), x.group(2)))
        if x.group(2) == x.group(3): break
    print(f"-- the chain in order, from request (1)'s \"Invoking … (n/N)\" lines: {', '.join(f'{a} ({b}/{inv[0].group(3)})' for a, b in seen)}")
    fcp = [sum(1 for l in s if (p := parse(l)) and p[1] == "o.s.security.web.FilterChainProxy") for s in seg]
    lab = ["(1)", "(2)", "(3)", "(token fetch)", "(4)", "(5)"]
    print(f"-- FilterChainProxy lines over the six requests: {sum(fcp)} · per request {' · '.join(a + ' ' + str(n) for a, n in zip(lab, fcp))}")
    print(f"-- \"Invoking\" lines per request: {' · '.join(str(sum(1 for l in s if 'Invoking ' in l)) for s in seg)} (a request and its ERROR dispatch each walk the chain)")
    for r, s in zip(REQ, seg):
        sl = [p for l in s if (p := parse(l)) and p[0] in ("TRACE", "DEBUG")]
        pr = [l for l in s if l.startswith("PROBE handler-ran")]
        lv = Counter(p[0] for p in sl)
        print(f"-- {r}: {len(sl)} security lines (TRACE {lv.get('TRACE', 0)} · DEBUG {lv.get('DEBUG', 0)}) · handler-ran lines {len(pr)}")
        for p in sl:
            print(f"   {p[0]:5} {p[1]}: {p[2][:230]}")
        for l in pr: print(f"   {l}")

def filters(path):
    rows = []
    for l in open(path).read().splitlines():
        m = re.match(r"PROBE filter order=(-?\d+) name=(\S+) class=(\S+) urls=(\[[^\]]*\]) dispatchers=(.*)$", l)
        if m: rows.append(m.groups())
    print(f"   {len(rows)} registered servlet filters (lower order runs first):")
    for o, n, c, u, d in rows: print(f"   order {o:>11} · {n} · {c} · urls {u} · dispatchers {d}")

# ---- the checks (filled from the runs) -------------------------------------------------------------------------------------------
ORDER17 = ["DisableEncodeUrlFilter", "WebAsyncManagerIntegrationFilter", "SecurityContextHolderFilter", "HeaderWriterFilter", "CorsFilter", "CsrfFilter",
           "LogoutFilter", "UsernamePasswordAuthenticationFilter", "DefaultResourcesFilter", "DefaultLoginPageGeneratingFilter",
           "DefaultLogoutPageGeneratingFilter", "BasicAuthenticationFilter", "RequestCacheAwareFilter", "SecurityContextHolderAwareRequestFilter",
           "AnonymousAuthenticationFilter", "ExceptionTranslationFilter", "AuthorizationFilter"]
def num(rx, t, g=1):
    m = re.search(rx, t, re.M); return int(m.group(g)) if m else None

def c_build(t, f, s):
    F("before -> ../c10-unit02/after · after -> ../c10-unit02/after" in t, "before/ and after/ -> ../c10-unit02/after (no tree copied)", f, s)
    m = re.search(r"^unit 02's tree \(before/ = after/ -> \.\./c10-unit02/after\): (\d+ \w+) · \.\./c10-tiffinbox: (\d+ \w+)", t, re.M)
    F(m is not None and m.group(1) == m.group(2) and m.group(1).startswith("132 "), "unit 02's after/ = ../c10-tiffinbox (132 files)", f, s)
    m = re.search(r"^c10-tiffinbox's git tree (\w+) · HEAD:c10-unit02/after (\w+) · its status lines (\d+)", t, re.M)
    F(m is not None and m.group(1) == m.group(2) and m.group(3) == "0" and m.group(1).startswith("0982141c"), "no change to c10-tiffinbox: git tree 0982141c… = c10-unit02/after's, 0 status lines", f, s)
    F(re.search(r"^-- u02after \(mvn -o clean package -DskipTests\): exit 0 · Downloading lines 0 · BUILD SUCCESS", t, re.M) is not None, "the build exit 0, 0 downloads", f, s)
    F(re.search(r"^BOOT-INF/lib: 172 · Spring Security jars: spring-security-config-7\.1\.3\.jar spring-security-core-7\.1\.3\.jar spring-security-crypto-7\.1\.3\.jar spring-security-web-7\.1\.3\.jar$", t, re.M) is not None, "BOOT-INF/lib 172, Spring Security 7.1.3 (4 jars)", f, s)
    F("git-ignored: yes · .harness git-ignored: yes" in t, ".m2-demo and .harness git-ignored", f, s)

def seg(t, head):
    i = t.find("-- " + head)
    if i < 0: return ""
    j = t.find("\n-- ", i + 3); return t[i:j if j > 0 else len(t)]

def c_trace(t, f, s):
    for rx, fact in ((r"^\(1\) anonymous GET /customers -> 401$", "(1) anonymous -> 401"), (r"^\(2\) signed in .* GET /customers -> 200$", "(2) signed in -> 200"),
                     (r"^\(3\) refused: signed in POST /customers with no CSRF token -> 401$", "(3) refused (no CSRF token) -> 401"),
                     (r"^\(4\) the token's write .* -> 201$", "(4) the token's write -> 201"), (r"^\(5\) .* POST /shutdown -> 401 · still running: yes$", "(5) the shutdown token without CSRF -> 401, running"),
                     (r"^trace stopped by SIGTERM \(exit 143\)$", "stopped by SIGTERM, exit 143")):
        F(re.search(rx, t, re.M) is not None, fact, f, s)
    m = re.search(r'^-- the "Will secure" line \(DEBUG \S+DefaultSecurityFilterChain, at start\): (\d+) filters: (.*)$', t, re.M)
    F(m is not None and m.group(1) == "17" and m.group(2).split(", ") == ORDER17, "the \"Will secure\" line: 17 filters, in order", f, s)
    m = re.search(r'^-- the chain in order, from request \(1\)\'s "Invoking … \(n/N\)" lines: (.*)$', t, re.M)
    got = re.findall(r"(\w+) \((\d+)/17\)", m.group(1)) if m else []
    F([a for a, _ in got] == ORDER17 and [int(b) for _, b in got] == list(range(1, 18)), "the order from the log's own (n/17) lines: DisableEncodeUrlFilter 1st, CorsFilter 5th, AuthorizationFilter 17th", f, s)
    fc = num(r"^-- FilterChainProxy lines over the six requests: (\d+)", t)
    F(fc is not None, f"FilterChainProxy lines counted ({fc})", f, s)
    r3 = seg(t, "(3) refused")
    for line in ("Did not find a CSRF token in the [X-CSRF-TOKEN] request header", "Did not find a CSRF token in the [_csrf] request parameter",
                 "Invalid CSRF token found for", "Responding with 403 status code", "Securing GET /error", "Using default entry point"):
        F(line in r3, f"(3) wrote: {line}", f, s)
    F("handler-ran lines 0" in seg(t, "(1) anonymous") and "handler-ran lines 1" in seg(t, "(2) signed in") and "handler-ran lines 0" in r3, "the handler: (1) 0, (2) 1, (3) 0", f, s)
    F("Saved request http://127.0.0.1:21420/error?continue to session" in seg(t, "(1) anonymous"), "(1): the ERROR dispatch's request saved to the session", f, s)
    F(re.search(r"^-- session ids in this view: by shape, labelled by first appearance — (\d+) distinct", t, re.M) is not None and "<session:jar>" in t, "session ids shown only as labels (<session:jar>, <session:other-n>)", f, s)

def c_leaks(t, f, s):
    m = re.search(r"the generated password: (\d+) occurrence\(s\) · in Boot's own message .* (\d+) · elsewhere (\d+) · control \(\+ one planted line\) (\d+) · near miss \(its last character changed\) (\d+)", t)
    F(m is not None and m.groups() == ("1", "1", "0", "2", "1"), "the generated password: 1, Boot's own message; elsewhere 0 (control 2, near miss 1)", f, s)
    for nm in ("the Basic header's base64", "the CSRF token", "the shutdown token"):
        m = re.search(re.escape(nm) + r"[^\n]*?: (\d+) · control (\d+) · near miss (\d+)", t)
        F(m is not None and m.groups() == ("0", "1", "0"), f"{nm}: 0 (control 1, near miss 0)", f, s)
    j = num(r"the jar's session id \(by value\): (\d+) occurrence", t); jc = num(r"the jar's session id \(by value\): .* control (\d+)$", t)
    F(j is not None and j > 0 and jc == j + 1, f"the jar's session id: {j} (control {jc})", f, s)
    m = re.search(r"every session id BY SHAPE .*: (\d+) occurrence\(s\) of (\d+) distinct id\(s\) · the jar's (\d+) · the other (\d+) id\(s\) (\d+) · the jar's id among them: yes", t)
    ok = m is not None and int(m.group(3)) == j and int(m.group(1)) == int(m.group(3)) + int(m.group(5)) and int(m.group(4)) >= 1 and int(m.group(5)) >= 1
    F(ok, "by shape: the jar's + every other session's (others >= 1, sums agree)", f, s)
    if m:
        T, K = int(m.group(1)), int(m.group(2))
        F(re.search(rf"the shape's control .*: {T + 1} occurrence\(s\) of {K + 1} distinct", t) is not None, "the shape's control: +1 occurrence, +1 id", f, s)
        F(re.search(rf"the shape's near misses .*: {T} occurrence\(s\) of {K} distinct", t) is not None, "the shape's near misses: +0", f, s)
    F(re.search(r"by form HttpSession <32 hex>: [1-9]\d* · levels \{'TRACE': [1-9]", t) is not None, "TRACE's form 'HttpSession <32 hex>' present", f, s)
    F(re.search(r"by form SessionId=<32 hex>: [1-9]\d* · levels \{'DEBUG': [1-9]\d*.*'o\.s\.s\.w\.a\.www\.BasicAuthenticationFilter': [1-9]", t) is not None, "DEBUG's 'SessionId=' from BasicAuthenticationFilter present", f, s)

def c_filters(t, f, s):
    rows = re.findall(r"^   order +(-?\d+) · (\S+) · (\S+) ·", t, re.M)
    F(len(rows) == 9 and "9 registered servlet filters" in t, "9 registered servlet filters", f, s)
    want = [("-9900", "formContentFilter"), ("-105", "requestContextFilter"), ("-100", "springSecurityFilterChain"), ("-95", "rateLimitFilter"), ("-90", "idempotencyKeyFilter"), ("-80", "apiEtagFilter")]
    got = [(o, n) for o, n, c in rows if (o, n) in want]
    F(got == want, "in Boot's order: -9900 formContent, -105 requestContext, -100 the chain, -95 the limiter, -90 the key, -80 the ETag filter", f, s)
    F(any(n == "springSecurityFilterChain" and c == "DelegatingFilterProxyRegistrationBean" for o, n, c in rows), "the chain registered as a DelegatingFilterProxy", f, s)
    F(len(re.findall(r"^   \./tiffinbox-web/src/main/java/com/tiffinbox/web/\w+\.java$", t, re.M)) == 3, "TiffinBox's own filters in its sources: 3 (Course 9's)", f, s)
    F(re.search(r"resolving filter .*: classes named \*Resolv\* in after/'s main code 0 · registered filters named \*resolv\* 0$", t, re.M) is not None, "no resolving filter (C10-11)", f, s)

def c_course9(t, f, s):
    F(re.search(r"^\(a\) POST .* -> 201 · the answer's members \['customer', 'days', 'id'\] · handler-ran 1$", t, re.M) is not None, "(a) the key stored signed in: 201, the handler ran", f, s)
    b = t[t.find("(b) "):t.find("(c) ")]; c = t[t.find("(c) "):t.find("the servlet order")]
    F(re.search(r"\(b\) .* -> 401 0 · WWW-Authenticate 1 · the stored answer in the body 0 · handler-ran 0", b) is not None and "Using default entry point" in b and "Invalid CSRF" not in b, "(b) with an anonymous token: 401 by authorization (the entry point), no stored answer, handler 0", f, s)
    F(re.search(r"\(c\) .* -> 401 0 · the stored answer in the body 0 · handler-ran 0", c) is not None and "Invalid CSRF token found" in c and "Responding with 403" in c and "Securing GET /error" in c and "Using default entry point" in c, "(c) no token: CSRF on REQUEST (403), the entry point on ERROR -> 401, handler 0", f, s)
    F("the chain's DelegatingFilterProxy at -100, the key filter at -90" in t, "the chain (-100) runs before the key filter (-90)", f, s)
    F(re.search(r'GET /api/v1/customers/Ravi: HTTP/1\.1 200 \|ETag: "v0"\|Cache-Control: no-cache, no-store, max-age=0, must-revalidate', t) is not None, "ETag \"v0\" beside no-store, 200", f, s)
    F(re.search(r'again, If-None-Match its ETag: HTTP/1\.1 304 \|ETag: "v0"', t) is not None, "the same ETag -> 304", f, s)
    F("UNMEASURED here" in t and "U39 decides it" in t, "the mechanism said unmeasured, U39's", f, s)

def c_encodeurl(t, f, s):
    F("tracking-modes: cookie" in t, "Course 6's tracking-modes: cookie", f, s)
    F("DisableEncodeUrlFilter (1/17)" in t, "DisableEncodeUrlFilter first (1/17)", f, s)
    F(re.search(r"GET /dashboard \(Accept: text/html\) -> 302 · Location: http://127\.0\.0\.1:<port>/login · Set-Cookie JSESSIONID 1", t) is not None, "302 to an absolute /login with a session cookie", f, s)
    F(re.search(r"';jsessionid=' \(any case\) in those two answers' headers and bodies: 0$", t, re.M) is not None, "no ;jsessionid= in the URL or the page", f, s)

def c_exercise(t, f, s):
    m = re.search(r"\((\d+) words\)", t); F(m is not None and int(m.group(1)) <= 25, "the line <= 25 words", f, s)
    for sh in ("bash", "zsh -f"):
        sg = {x.split()[0]: x.split("\n-- ")[0] for x in t.split(f"-- {sh} exercise/check.sh ")[1:]}
        br = sg.get("broken", ""); so = sg.get("solution", ""); rf = sg.get("refused", "")
        F("filters 17 · CorsFilter at 5 · CsrfFilter at 6" in br and "FAIL: 17 filters, CorsFilter at 5 - CORS is still on" in br and "exit 1" in br, f"{sh}: broken (the default chain): 17, CorsFilter 5th, refused", f, s)
        F("filters 16 · CorsFilter absent · CsrfFilter at 5" in so and "PASS: 16 filters, no CorsFilter, CsrfFilter kept" in so and "exit 0" in so, f"{sh}: the solution: 16, no CorsFilter, PASS", f, s)
        F("CsrfFilter absent" in rf and "FAIL: CorsFilter is gone, but so is CsrfFilter" in rf and "exit 1" in rf, f"{sh}: refused (CSRF switched off): refused by name", f, s)

def c_plants(t, f, s):
    F(len(re.findall(r"^  plant .*: refused", t, re.M)) == 5 and "PASSED" not in t and "near miss (masked forms, a lower-case md5): passed" in t, "the gate's 5 plants refused, the near miss passed", f, s)
    m = re.search(r"chk03 plants: (\d+) refused · 0 passed", t); F(m is not None and int(m.group(1)) == 7, "every chk03 plant refused (7)", f, s)

CHECKS = {"build": c_build, "trace": c_trace, "leaks": c_leaks, "filters": c_filters, "course9": c_course9, "encodeurl": c_encodeurl,
          "exercise": c_exercise, "plants": c_plants}
PLANTS = {"build": (r"BOOT-INF/lib: 172", "BOOT-INF/lib: 167"),
          "trace": (r"CorsFilter \(5/17\), CsrfFilter \(6/17\)", "CsrfFilter (5/17), CorsFilter (6/17)"),
          "leaks": (r"(the CSRF token \(the session's, 96 characters\): )0", r"\g<1>1"),
          "filters": (r"(registered filters named \*resolv\* )0", r"\g<1>1"),
          "course9": (r"(o\.s\.security\.web\.csrf\.CsrfFilter +: )Invalid CSRF token found", r"\g<1>Did not protect"),
          "encodeurl": (r"(headers and bodies: )0", r"\g<1>1"),
          "exercise": (r"PASS: 16 filters, no CorsFilter, CsrfFilter kept", "FAIL: 16 filters")}

def check(name, text, quiet=False):
    f, s = [], []
    CHECKS[name](text, f, s)
    if not quiet:
        for l in s: print(f"  chk03 {name}: {l}")
    return f

def selftest(d):
    ok = bad = 0
    for name, (rx, rep) in PLANTS.items():
        p = os.path.join(d, name + ".m")
        if not os.path.exists(p): print(f"  chk03 plant {name}: capture absent"); bad += 1; continue
        t = open(p).read(); real = check(name, t, quiet=True)
        planted, n = re.subn(rx, rep, t, count=1, flags=re.M)
        got = check(name, planted, quiet=True) if n else ["(the plant's pattern not found)"]
        if not real and n and got: ok += 1; print(f"  chk03 plant {name}: refused — {got[0]}")
        else: bad += 1; print(f"  chk03 plant {name}: NOT refused (real fails {real}, substitutions {n})")
    print(f"  chk03 plants: {ok} refused · {bad} passed")
    return 1 if bad or not ok else 0

if __name__ == "__main__":
    a = sys.argv[1:]
    if a[0] == "check":
        fails = check(a[1], open(a[2]).read())
        if fails: print(f"  chk03 {a[1]}: REFUSED — {len(fails)} fact(s) failed"); sys.exit(1)
        print(f"  chk03 {a[1]}: PASS")
    elif a[0] == "selftest": sys.exit(selftest(a[1]))
    elif a[0] == "hash": n, h = thash(a[1]); print(f"{n} {h}")
    elif a[0] == "leaks": leaks(a[1], a[2])
    elif a[0] == "trace": trace(a[1], a[2], a[3:])
    elif a[0] == "filters": filters(a[1])
    elif a[0] == "vol": sys.stdout.write(vol(sys.stdin.read()))
