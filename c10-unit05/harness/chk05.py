#!/usr/bin/env python3
"""c10-unit05/harness/chk05.py — the course's harness, never TiffinBox's. The checker of unit 05's captures (unit 04's tree, its chain).
  chk05.py check NAME FILE   the check of capture NAME over its masked file; prints each fact it read; exit 1 with the failed facts
  chk05.py selftest DIR      every check on its real capture DIR/NAME.m (must pass) and on planted copies (one fact broken each; must be refused)
  chk05.py hash DIR          files and md5 of a tree (sorted 'path md5' lines; target/, .m2-demo/, secrets/, .harness/ left out) — chk03's
  chk05.py meter PROMFILE    Spring Security's observation families in a Prometheus scrape: the family NAMES, and for
                             spring_security_authentications_seconds_count its label sets and COUNTS — never a _sum, a _max or any duration (S9.9)"""
import base64, hashlib, os, re, secrets, sys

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

def meter(path):
    fam, counts = set(), []
    for l in open(path, encoding="utf-8", errors="replace"):
        m = re.match(r"# TYPE (spring_security_\w+) (\w+)", l)
        if m: fam.add(f"{m.group(1)} ({m.group(2)})")
        m = re.match(r"(spring_security_authentications_seconds_count)(\{[^}]*\}) ([0-9.Ee+-]+)$", l.strip())
        if m: counts.append((m.group(2), int(float(m.group(3)))))
    print(f"Spring Security observation families (# TYPE lines): {len(fam)}")
    for f in sorted(fam): print(f"   {f}")
    print("spring_security_authentications_seconds_count — label sets and counts (the _sum and _max samples are durations: not printed):")
    for labels, n in sorted(counts): print(f"   {labels} -> count {n}")
    ft = {}
    for labels, n in counts:
        m = re.search(r'authentication_failure_type="([^"]*)"', labels); k = m.group(1) if m else "<absent>"; ft[k] = ft.get(k, 0) + n
    print("by authentication_failure_type: " + " · ".join(f"{k} {v}" for k, v in sorted(ft.items())))

def block(t, head):
    """the lines of the '== head' block (up to the next '== ' or a line not indented)"""
    out, on = [], False
    for l in t.splitlines():
        if l.startswith("== "):
            on = l.startswith("== " + head);
            if on: out.append(l)
            continue
        if on:
            if l.startswith("   "): out.append(l)
            else: on = False
    return out

def hyg(t, fails, seen):
    F(not re.search(r"SessionId=|HttpSession|Basic [A-Za-z0-9+/=]{8,}|Credentials=|Password=|Authorization: ", t),
      "no session id / HttpSession / Basic header / credentials / password field by shape", fails, seen)
    F("getCredentials" not in t and "getDetails" not in t, "the listener's lines never carry the credentials or the details", fails, seen)

def ck_build(t, fails, seen):
    m = re.search(r"unit 04's tree \(before/ = after/ -> \.\./c10-unit04/after\): \((\d+), '([0-9a-f]{32})'\) · \.\./c10-tiffinbox: \((\d+), '([0-9a-f]{32})'\)", t)
    F(bool(m) and m.group(1, 2) == m.group(3, 4), "before/ = after/ (unit 04's tree) = c10-tiffinbox by files and md5", fails, seen)
    F("before -> ../c10-unit04/after · after -> ../c10-unit04/after" in t, "before and after are links to ../c10-unit04/after", fails, seen)
    m = re.search(r"c10-tiffinbox's git tree ([0-9a-f]{40}) · HEAD:c10-unit04/after ([0-9a-f]{40}) · its status lines (\d+)", t)
    F(bool(m) and m.group(1) == m.group(2) and m.group(3) == "0", "c10-tiffinbox's git tree = HEAD:c10-unit04/after, 0 status lines (no anchor change)", fails, seen)
    F(re.search(r"-DskipTests\): exit 0 · Downloading lines 0 · BUILD SUCCESS", t) is not None, "the offline build: exit 0, 0 downloads, BUILD SUCCESS", fails, seen)
    F(re.search(r"BOOT-INF/lib: 172 ", t) is not None, "BOOT-INF/lib 172 (unit 04's)", fails, seen)
    F("git-ignored: yes · .harness git-ignored: yes" in t, ".m2-demo and .harness git-ignored", fails, seen)
    F(re.search(r'/revenue with hasAuthority\("OWNER"\) 1 · ERROR dispatch permitted 1 · a security-event publisher or listener, or @PreAuthorize, in TiffinBox\'s main sources: 0 files', t) is not None,
      "the chain: /revenue for OWNER, ERROR permitted; no publisher / listener / @PreAuthorize in TiffinBox (the harness's only)", fails, seen)

def ck_three(t, fails, seen):
    w, r, a = block(t, "wrong password"), block(t, "Ravi (CUSTOMER)"), block(t, "Asha (OWNER)")
    F(bool(w) and w[0].endswith("-> 401"), "the wrong password -> 401", fails, seen)
    F(bool(r) and r[0].endswith("-> 403"), "Ravi -> 403", fails, seen)
    F(bool(a) and a[0].endswith("-> 200"), "Asha -> 200", fails, seen)
    ev = lambda b: next((l.strip() for l in b if l.strip().startswith("events:")), None)
    F(ev(w) == "events: AuthenticationFailureBadCredentialsEvent×1", "wrong: one AuthenticationFailureBadCredentialsEvent, nothing else", fails, seen)
    F(ev(r) == "events: AuthenticationSuccessEvent×1 · AuthorizationDeniedEvent granted=false×1", "Ravi: one AuthenticationSuccessEvent + one AuthorizationDeniedEvent", fails, seen)
    F(ev(a) == "events: AuthenticationSuccessEvent×1", "Asha: one AuthenticationSuccessEvent, no authorization event (grants are not published)", fails, seen)
    F(any("Failed to authenticate since password does not match stored value" in l for l in w), "wrong: the decision — the password does not match", fails, seen)
    F(any("C10U05 event AuthenticationFailureBadCredentialsEvent name=Asha" in l for l in w), "wrong: the listener names the user tried (Asha)", fails, seen)
    F(any("Responding with 403 status code" in l for l in r) and any("C10U05 event AuthorizationDeniedEvent granted=false name=Ravi" in l for l in r), "Ravi: the decision — 403, the denial names Ravi", fails, seen)
    F(any("Secured GET /revenue" in l for l in a), "Asha: the decision — Secured GET /revenue", fails, seen)
    F(re.search(r"THE NUMBERS over the three-request run \(the listener's lines\): failure 1 · success 2 · denied 1 · granted 0", t) is not None, "the Numbers: 1 / 2 / 1, 0 granted", fails, seen)
    F(re.search(r"the ERROR dispatches after the 401 and the 403: 2 secured, denied events on them 0", t) is not None, "the two ERROR dispatches secured, no denial on them (ERROR permitted)", fails, seen)
    F("three stopped by SIGTERM (exit 143)" in t, "the JVM stopped by SIGTERM", fails, seen)
    hyg(t, fails, seen)

def ck_basic(t, fails, seen):
    bs = [l for l in t.splitlines() if l.startswith("== Asha #")]
    F(len(bs) == 6 and all(l.endswith("-> 200") for l in bs), "six Asha GETs, each 200", fails, seen)
    evs = [l.strip() for l in t.splitlines() if l.strip().startswith("events:")]
    F(len(evs) == 6 and all(e == "events: AuthenticationSuccessEvent×1" for e in evs), "each Basic request: exactly one AuthenticationSuccessEvent", fails, seen)
    F("no cookie jar: requests 3 · AuthenticationSuccessEvent 3" in t, "no jar: 3 requests, 3 success events", fails, seen)
    F(re.search(r"one cookie jar: requests 3 · AuthenticationSuccessEvent 3 · cookies the server set in the jar 0", t) is not None, "one jar: 3 requests, 3 success events, no cookie set (Basic keeps no session)", fails, seen)
    hyg(t, fails, seen)

def ck_meter(t, fails, seen):
    F("   spring_security_authentications_seconds (histogram)" in t or "   spring_security_authentications_seconds (summary)" in t, "the family spring_security_authentications_seconds is there", fails, seen)
    F(re.search(r'authentication_failure_type="BadCredentialsException"[^}]*\} -> count 1$', t, re.M) is not None, "authentication_failure_type BadCredentialsException: count 1 (the wrong password)", fails, seen)
    F(re.search(r'authentication_failure_type="n/a"[^}]*error="none"\} -> count 9$', t, re.M) is not None, "successful sign-ins: count 9 (the receipt's list: Ravi + Asha + 6, + the scrape's own)", fails, seen)
    F("by authentication_failure_type: BadCredentialsException 1 · n/a 9" in t, "by failure type: 1 / 9", fails, seen)
    body = "\n".join(l for l in t.splitlines() if "spring_security" in l or "->" in l or "by authentication_failure_type" in l)
    F(not re.search(r"\d\.\d|\d[Ee][+-]?\d", body), "no duration value in any sample line (no decimal, no exponent)", fails, seen)
    F(not re.search(r"_(sum|max)\{", t), "no _sum / _max sample printed", fails, seen)

def ck_publisher(t, fails, seen):
    L = {}
    for l in t.splitlines():
        m = re.match(r"\((nobean|bean)\) (Ravi|Asha) GET (\S+) x3 -> ((?:\d{3} ?)+) · events: (.*?)( · body .*)?$", l)
        if m: L[(m.group(1), m.group(2), m.group(3))] = (m.group(4).strip(), m.group(5), m.group(6) or "")
    F(len(L) == 8, "8 lines (2 modes x 2 users x 2 routes)", fails, seen)
    g = lambda *k: L.get(k, ("", "", ""))
    for mode in ("nobean", "bean"):
        for route in ("/c10u05/owner-only", "/revenue"):
            F(g(mode, "Ravi", route)[0] == "403 403 403", f"({mode}) Ravi {route}: 403 x3", fails, seen)
            F(g(mode, "Asha", route)[0] == "200 200 200", f"({mode}) Asha {route}: 200 x3", fails, seen)
            F(g(mode, "Asha", route)[1] == "AuthenticationSuccessEvent×3", f"({mode}) Asha {route}: 3 success events, 0 granted", fails, seen)
    F(g("nobean", "Ravi", "/revenue")[1] == "AuthenticationSuccessEvent×3 · AuthorizationDeniedEvent granted=false×3", "(nobean) the request rule: 3 denials published with no bean", fails, seen)
    F(g("nobean", "Ravi", "/c10u05/owner-only")[1] == "AuthenticationSuccessEvent×3", "(nobean) @PreAuthorize: 0 denials published", fails, seen)
    F(g("bean", "Ravi", "/c10u05/owner-only")[1] == "AuthenticationSuccessEvent×3 · AuthorizationDeniedEvent granted=false×3", "(bean) @PreAuthorize: 3 denials published", fails, seen)
    F(g("bean", "Ravi", "/revenue")[1] == "AuthenticationSuccessEvent×3 · AuthorizationDeniedEvent granted=false×3", "(bean) the request rule: still 3 (not doubled)", fails, seen)
    F('body "the handler ran"' in g("nobean", "Asha", "/c10u05/owner-only")[2], "the handler ran for Asha", fails, seen)
    F("-- nobean: SpringAuthorizationEventPublisher beans 0" in t and "-- bean: SpringAuthorizationEventPublisher beans 1" in t, "the pair's only difference: the bean, 0 / 1", fails, seen)
    F(t.count("stopped by SIGTERM (exit 143)") == 2, "both JVMs stopped by SIGTERM", fails, seen)

def ck_exercise(t, fails, seen):
    m = re.search(r"^the exercise line: (.*) \((\d+) words\)$", t, re.M)
    F(bool(m) and m.group(2) == "21" and m.group(1).startswith("Your turn: Ravi reads revenue too."), "the exercise line, 21 words", fails, seen)
    F("with one comment line added: yes · broken vs solution: 5 lines different · refused vs solution: 5" in t, "the solution is unit 04's file; broken and refused each differ by their comment line (2) and one rule (1 line -> 2)", fails, seen)
    for sh in ("bash", "zsh -f"):
        parts = re.split(r"^-- ", t, flags=re.M)
        get = lambda f: next((p for p in parts if p.startswith(f"{sh} exercise/check.sh <u04after> 21448 <run> {f}")), "")
        b, s, r = get("exercise/TiffinBoxSecurity.java"), get("exercise/solution/TiffinBoxSecurity.java"), get("exercise/refused/TiffinBoxSecurity.java")
        F("Ravi GET /revenue -> 200 · Asha GET /revenue -> 200 · anonymous -> 401" in b and "FAIL: Ravi 200 - anyone signed in reads revenue (authenticated)" in b and b.rstrip().endswith("exit 1"),
          f"{sh}: broken fails by its content (Ravi 200), exit 1", fails, seen)
        F("Ravi GET /revenue -> 403 · Asha GET /revenue -> 200" in s and "PASS: javac exit 0, Ravi 403, Asha 200" in s and s.rstrip().endswith("exit 0"), f"{sh}: the solution passes (Ravi 403 AND Asha 200), exit 0", fails, seen)
        F("Ravi GET /revenue -> 200 · Asha GET /revenue -> 200 · anonymous -> 200" in r and "(permitAll)" in r and r.rstrip().endswith("exit 1"), f"{sh}: permitAll() refused by name, exit 1", fails, seen)
        F(all("your class first on the class path: yes" in p for p in (b, s, r)), f"{sh}: each variant's class replaced the jar's", fails, seen)

def ck_plants(t, fails, seen):
    F(len(re.findall(r"^  plant .*: refused \(", t, re.M)) == 5 and "PASSED - the gate cannot refuse it" not in t, "the gate refused its 5 plants", fails, seen)
    F("near miss (masked forms, a lower-case md5): passed" in t, "the gate passed the near miss", fails, seen)
    n = len(re.findall(r"^  \S+ plant .*: refused$", t, re.M))
    F(n >= 20 and " NOT REFUSED" not in t, f"chk05 refused every plant ({n})", fails, seen)
    F(len(re.findall(r"^  \S+ real capture: passes$", t, re.M)) == 6, "chk05 passed the six real captures", fails, seen)

CHECKS = {"build": ck_build, "three": ck_three, "basic": ck_basic, "meter": ck_meter, "publisher": ck_publisher, "exercise": ck_exercise, "plants": ck_plants}

def run(name, t):
    fails, seen = [], []; CHECKS[name](t, fails, seen); return fails, seen

def sub(a, b, n=1):
    return lambda t: t.replace(a, b, n) if a in t else t + "\n<plant: the anchor text was absent>"

PLANTS = {
    "build": [("c10-tiffinbox changed", sub("its status lines 0", "its status lines 1")),
              ("a download", sub("Downloading lines 0", "Downloading lines 3")),
              ("a listener in TiffinBox", sub("main sources: 0 files", "main sources: 1 files")),
              ("the trees differ", lambda t: re.sub(r"(\.\./c10-tiffinbox: \(\d+, ')[0-9a-f]", r"\g<1>z", t, 1))],
    "three": [("Ravi 200", sub("Ravi (CUSTOMER) GET /revenue -> 403", "Ravi (CUSTOMER) GET /revenue -> 200")),
              ("a granted event published", sub("events: AuthenticationSuccessEvent×1\n", "events: AuthenticationSuccessEvent×1 · AuthorizationGrantedEvent granted=true×1\n")),
              ("the denial on the ERROR dispatch too", sub("denied 1 · granted 0", "denied 2 · granted 0")),
              ("a session id in a decision line", sub("Secured GET /revenue", "Secured GET /revenue SessionId=7F3A")),
              ("a Basic header", lambda t: t + "\n   Authori" + "zation: Basic " + base64.b64encode(secrets.token_bytes(12)).decode() + "\n")],
    "basic": [("two events for one request", sub("events: AuthenticationSuccessEvent×1", "events: AuthenticationSuccessEvent×2")),
              ("the jar keeps the sign-in", sub("one cookie jar: requests 3 · AuthenticationSuccessEvent 3", "one cookie jar: requests 3 · AuthenticationSuccessEvent 1"))],
    "meter": [("a duration value", lambda t: t + "\n   spring_security_authentications_seconds_sum{error=\"none\"} 0.0412\n"),
              ("a second failure", sub('error="BadCredentialsException"} -> count 1', 'error="BadCredentialsException"} -> count 2')),
              ("the family missing", lambda t: re.sub(r"   spring_security_authentications_seconds \((histogram|summary)\)\n", "", t))],
    "publisher": [("@PreAuthorize denials with no bean", sub("(nobean) Ravi GET /c10u05/owner-only x3 -> 403 403 403 · events: AuthenticationSuccessEvent×3",
                                                          "(nobean) Ravi GET /c10u05/owner-only x3 -> 403 403 403 · events: AuthenticationSuccessEvent×3 · AuthorizationDeniedEvent granted=false×3")),
                  ("the bean doubles the request rule", sub("(bean) Ravi GET /revenue x3 -> 403 403 403 · events: AuthenticationSuccessEvent×3 · AuthorizationDeniedEvent granted=false×3",
                                                          "(bean) Ravi GET /revenue x3 -> 403 403 403 · events: AuthenticationSuccessEvent×3 · AuthorizationDeniedEvent granted=false×6")),
                  ("grants published with the bean", sub("(bean) Asha GET /revenue x3 -> 200 200 200 · events: AuthenticationSuccessEvent×3",
                                                       "(bean) Asha GET /revenue x3 -> 200 200 200 · events: AuthenticationSuccessEvent×3 · AuthorizationGrantedEvent granted=true×3"))],
    "exercise": [("the solution fails", sub("PASS: javac exit 0, Ravi 403, Asha 200 - /revenue for the owner only\n   exit 0", "FAIL: Asha 403\n   exit 1")),
                 ("permitAll passes", sub("FAIL: Ravi 200 and anonymous 200 - the route is open to everyone (permitAll); the rule is: the owner only\n   exit 1",
                                          "PASS: javac exit 0\n   exit 0")),
                 ("broken passes on exit alone", sub("FAIL: Ravi 200 - anyone signed in reads revenue (authenticated); the rule is: the owner only\n   exit 1", "PASS\n   exit 0")),
                 ("a 22-word line", lambda t: re.sub(r"\(21 words\)", "(22 words)", t, 1))],
    "plants": [("a gate plant passed", sub(": refused (", ": PASSED - the gate cannot refuse it (")),
               ("a chk05 plant passed", lambda t: re.sub(r"^(  \S+ plant .*): refused$", r"\1: NOT REFUSED", t, 1, re.M))],
}

def selftest(d):
    ok = True
    for name in CHECKS:
        if name == "plants": continue
        t = open(os.path.join(d, name + ".m"), encoding="utf-8").read()
        f, _ = run(name, t); print(f"  {name} real capture: {'passes' if not f else 'FAILS ' + str(f)}"); ok = ok and not f
        for pn, fn in PLANTS[name]:
            f, _ = run(name, fn(t)); print(f"  {name} plant {pn}: {'refused' if f else 'NOT REFUSED'}"); ok = ok and bool(f)
    return 0 if ok else 1

def plantself(path):
    """the plants check's own plants, run on the published plants capture once it exists (receipts.sh, after pub plants)"""
    t = open(path, encoding="utf-8").read(); f, _ = run("plants", t); ok = not f
    print(f"  plants real capture: {'passes' if not f else 'FAILS ' + str(f)}")
    for pn, fn in PLANTS["plants"]:
        f, _ = run("plants", fn(t)); print(f"  plants plant {pn}: {'refused' if f else 'NOT REFUSED'}"); ok = ok and bool(f)
    return 0 if ok else 1

if __name__ == "__main__":
    a = sys.argv[1:]
    if a[0] == "hash": print(thash(a[1]))
    elif a[0] == "meter": meter(a[1])
    elif a[0] == "selftest": sys.exit(selftest(a[1]))
    elif a[0] == "plantself": sys.exit(plantself(a[1]))
    elif a[0] == "check":
        f, seen = run(a[1], open(a[2], encoding="utf-8").read())
        print(f"chk05 {a[1]}: " + ("PASS" if not f else "REFUSED"))
        for s in seen: print("   " + s)
        sys.exit(1 if f else 0)
