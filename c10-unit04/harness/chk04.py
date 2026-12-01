#!/usr/bin/env python3
"""c10-unit04/harness/chk04.py — the course's harness, never TiffinBox's. The checker of unit 04's captures.
  chk04.py check NAME FILE   the check of capture NAME over its masked file; prints each fact it read; exit 1 with the failed facts
  chk04.py selftest DIR      every check on its real capture (must pass) and on a planted copy (one fact broken; must be refused) —
                             each check can fail, and it distinguishes the fact it names from its neighbour
  chk04.py surefire TREE     per module: tests / failures / errors off surefire's XML, and the classes that failed"""
import glob, os, re, sys
import xml.etree.ElementTree as ET

def blocks(t):
    out = []; cur = None
    for l in t.splitlines():
        if l.startswith("== "):
            cur = [l]; out.append(cur)
        elif cur is not None:
            cur.append(l)
    return out

def status(b):
    m = re.match(r"== .* -> (\d{3})", b[0]); return m.group(1) if m else "?"

def tally(t):
    st = [status(x) for x in blocks(t)]
    return len(st), {k: st.count(k) for k in sorted(set(st))}

def F(cond, fact, fails, seen):
    seen.append(("ok  " if cond else "FAIL") + " " + fact)
    if not cond: fails.append(fact)

CHECKS = {}

def secs_of(t):
    return dict(re.findall(r"^-- (\w+) \(mvn[^\n]*\n((?:(?!^-- ).*\n?)*)", t, re.M))

def tot(secs, name, mod):
    m = re.search(rf"^   {mod}: tests (\d+) · failures (\d+) · errors (\d+)", secs.get(name, ""), re.M)
    return tuple(map(int, m.groups())) if m else None

def c_tests(t, f, s):
    secs = secs_of(t)
    F(tot(secs, "before", "tiffinbox-web") == (95, 0, 0) and tot(secs, "before", "tiffinbox-client") == (6, 0, 0), "before/: web 95 / 0, client 6 / 0", f, s)
    a = tot(secs, "A", "tiffinbox-web"); F(a is not None and a[0] == 95 and a[1] + a[2] > 0, f"A (the chain alone, tests unedited): red in web (read {a})", f, s)
    F(tot(secs, "after", "tiffinbox-web") == (95, 0, 0) and tot(secs, "after", "tiffinbox-client") == (6, 0, 0), "after/: web 95 / 0, client 6 / 0", f, s)
    p = tot(secs, "P", "tiffinbox-web"); F(p is not None and p[1] + p[2] > 0, f"P (SignedIn without its CSRF line): red (read {p})", f, s)
    F(re.search(r"^verify: exit 0 ", t, re.M) is not None, "verify exit 0", f, s)
    F(re.search(r"Tests run: 95, Failures: 0, Errors: 0", t) is not None and re.search(r"Tests run: 14, Failures: 0, Errors: 0", t) is not None
      and re.search(r"Tests run: 6, Failures: 0, Errors: 0", t) is not None, "verify: 95 · 14 ITs · 6", f, s)
    F(len(set(re.findall(r"127\.0\.0\.1:(2189[0-4])", t))) == 5, "the IT ports 21890-21894 named", f, s)
    F(re.search(r"BOOT-INF/lib: before 172 · after 172 · lines different 0", t) is not None, "BOOT-INF/lib 172 = 172, no jar added", f, s)
    m = re.search(r"^before/: (\d+ \w+) · \.\./c10-unit02/after: (\d+ \w+)", t, re.M); F(m is not None and m.group(1) == m.group(2), "before/ = ../c10-unit02/after", f, s)
    m = re.search(r"^after/: (\d+ \w+) · \.\./c10-tiffinbox: (\d+ \w+)", t, re.M); F(m is not None and m.group(1) == m.group(2), "after/ = ../c10-tiffinbox", f, s)
    F(re.search(r": 0 line\(s\) disable or ignore CSRF", t) is not None, "R.605: 0 test lines disable or ignore CSRF", f, s)
    F(re.search(r"SecurityFilterChain beans 1 · dispatcherTypeMatchers\(DispatcherType\.ERROR\)\.permitAll\(\) 1 · csrf\( 0 · cors\( 0 · a password or hash in the tree: 0 files", t) is not None,
      "the chain: one bean, the ERROR rule, no csrf( / cors( line, no password in the tree", f, s)
    F(re.search(r"Downloading lines [1-9]", t) is None, "0 downloads in every build", f, s)
    F("git-ignored: yes · .harness git-ignored: yes · c10-tiffinbox/secrets/ git-ignored: yes" in t, ".m2-demo, .harness, secrets/ git-ignored", f, s)
CHECKS["tests"] = c_tests

def c_gone(t, f, s):
    for c, n, sym in (("Gone1", 2, "symbol:   class WebSecurityConfigurerAdapter"), ("Gone2", 1, "symbol:   method and()"),
                      ("Gone3", 1, "symbol:   method authorizeRequests("), ("Gone4", 2, "symbol:   class AntPathRequestMatcher")):
        F(re.search(rf"^{c}: javac exit 1 · {n} error\(s\)", t, re.M) is not None and sym in t, f"{c}: exit 1, {n} error(s), '{sym.split(':',1)[1].strip()}'", f, s)
    F("location: variable c of type CsrfConfigurer<HttpSecurity>" in t and "location: variable http of type HttpSecurity" in t
      and "location: package org.springframework.security.web.util.matcher" in t, "the three locations as the brief names them", f, s)
    F(re.search(r"^Control: javac exit 0 · 0 error\(s\)$", t, re.M) is not None, "the control compiles (exit 0)", f, s)
    F(len(re.findall(r"WebSecurityConfigurerAdapter 0 · AntPathRequestMatcher 0 · ExpressionUrlAuthorizationConfigurer 0 · control PathPatternRequestMatcher \d+ · control AuthorizeHttpRequestsConfigurer \d+", t)) == 2
      and re.search(r"control (PathPatternRequestMatcher|AuthorizeHttpRequestsConfigurer) [1-9]", t) is not None, "the gone classes 0 in both jars, the controls there", f, s)
    F("Spring Security 7.1.3" in t, "against 7.1.3", f, s)
CHECKS["gone"] = c_gone

def c_start(t, f, s):
    F("the generated-password line: 0 occurrence(s)" in t, "no generated password (Boot's user backed off)", f, s)
    F("asha ravi, modes 600 600" in t, "the users' files in the config tree, 600", f, s)
    F("chains: 1 'Will secure' line · filters in it: 16 · CorsFilter in it: 0 · CsrfFilter in it: 1" in t, "one chain, 16 filters, no CorsFilter, CsrfFilter kept", f, s)
    m = re.search(r"^   ManagementWebSecurityAutoConfiguration:\n((?:   {2,}.*\n)+)", t, re.M)
    F(m is not None and "Did not match" in m.group(1) and "tiffinBoxChain" in m.group(1), "Actuator's chain: Did not match, found beans … tiffinBoxChain", f, s)
    m = re.search(r"^   UserDetailsServiceAutoConfiguration:\n((?:   {2,}.*\n)+)", t, re.M)
    F(m is not None and "Did not match" in m.group(1), "Boot's generated user: Did not match", f, s)
    F("order=-100 name=springSecurityFilterChain" in t, "the chain's servlet filter at -100", f, s)
    F("a start with no users' files in the config tree: Started lines 0 · the reason: Could not resolve placeholder 'tiffinbox.users.asha'" in t, "no users' files: the start stops, naming tiffinbox.users.asha", f, s)
CHECKS["start"] = c_start

def tally_is(name, want):
    def c(t, f, s):
        n, got = tally(t)
        F(n == 42, f"{name}: 42 requests (read {n})", f, s)
        F(got == want, f"{name}: {want} (read {got})", f, s)
    return c
CHECKS["anon"] = tally_is("anonymous", {"200": 4, "302": 3, "304": 1, "401": 24, "403": 9, "413": 1})
CHECKS["asha"] = tally_is("Asha", {"200": 27, "201": 3, "202": 1, "302": 2, "304": 1, "400": 1, "403": 1, "404": 3, "410": 1, "413": 1, "500": 1})
CHECKS["ravi"] = tally_is("Ravi", {"200": 21, "201": 2, "202": 1, "302": 1, "304": 1, "400": 1, "403": 8, "404": 3, "409": 1, "410": 1, "413": 1, "500": 1})

def c_anon_extra(t, f, s):
    tally_is("anonymous", {"200": 4, "302": 3, "304": 1, "401": 24, "403": 9, "413": 1})(t, f, s)
    b = blocks(t)
    w = [x for x in b if re.match(r"== (POST|PATCH) ", x[0]) and status(x) == "403"]
    F(len(w) == 9 and all(any('"status":403' in l for l in x) for x in w) and all(any("Invalid CSRF" in l for l in x) for x in w),
      f"9 anonymous write requests (8 write handlers) 403 by CSRF with Boot's JSON body (read {len(w)})", f, s)
    loc = [l for x in b if status(x) == "302" for l in x if l.startswith("Location:")]
    F(sum(1 for l in loc if l == "Location: http://127.0.0.1:<port>/login") >= 2, f"Location absolute http://127.0.0.1:<port>/login (read {loc})", f, s)
    pf = [x for x in b if x[0].startswith("== OPTIONS /customers")]
    F(len(pf) == 1 and status(pf[0]) == "401", "the anonymous preflight 401 (no CORS declared)", f, s)
CHECKS["anon"] = c_anon_extra

def c_tally(t, f, s):
    F(re.search(r"^anon: 42 requests; 4 200 3 302 1 304 24 401 9 403 1 413$", t, re.M) is not None, "anon 24/9/4/3/1/1", f, s)
    F(re.search(r"^asha: 42 requests; 27 200 ", t, re.M) is not None, "Asha 27 x 200", f, s)
    F(re.search(r"^ravi: 42 requests; .* 2 201 .* 8 403 ", t, re.M) is not None, "Ravi 8 x 403, 2 x 201", f, s)
CHECKS["tally"] = c_tally

def blk(t, label):
    for x in blocks(t):
        if x[0].startswith("== " + label + " ->"): return x
    return None

def c_dispatch(t, f, s):
    sh, _, lo = t.partition("THE LOSER (u04b)")
    def st(part, label):
        b = blk(part, label); return (status(b), "\n".join(b)) if b else ("?", "")
    a = st(sh, "anonymous POST /customers (JSON, no CSRF token)"); F(a[0] == "403" and '"status":403' in a[1] and "Invalid CSRF" in a[1], "shipped: anonymous write 403 (CSRF), Boot's JSON body", f, s)
    a = st(sh, "anonymous GET /api/v1/customers (the entry point)"); F(a[0] == "401" and '"status":401' in a[1] and "WWW-Authenticate: Basic" in a[1], "shipped: anonymous read 401 with Boot's body + WWW-Authenticate", f, s)
    F(st(sh, "anonymous GET /error (direct)")[0] == "401" and st(sh, "Asha GET /error (direct)")[0] == "500" and '"status":999' in st(sh, "Asha GET /error (direct)")[1], "shipped: direct /error 401 / 500 (status 999)", f, s)
    a = st(sh, "Asha POST /customers, credentials and NO CSRF token"); F(a[0] == "403" and "Invalid CSRF" in a[1] and "BasicErrorController.error dispatch=ERROR" in a[1], "shipped: Asha without the token 403, the error controller on ERROR", f, s)
    F(st(sh, "Ravi GET /revenue (no authority)")[0] == "403" and st(sh, "Asha GET /revenue (OWNER)")[0] == "200" and st(sh, "wrong password GET /revenue")[0] == "401", "shipped: Ravi 403, Asha 200, wrong password 401", f, s)
    F(st(sh, "Ravi GET /customers/Ravi")[0] == "410" and st(sh, "Ravi GET /customers/ravi")[0] == "410", "shipped: no ownership rule (410 / 410)", f, s)
    a = st(lo, "anonymous POST /customers (JSON, no CSRF token)"); F(a[0] == "401" and "   body: " in a[1] and '"status"' not in a[1], "loser: anonymous write 401, empty body", f, s)
    a = st(lo, "Asha POST /customers, credentials and NO CSRF token"); F(a[0] == "401" and "Invalid CSRF" in a[1], "loser: Asha without the token 401 (CSRF read as not authenticated)", f, s)
    a = st(lo, "anonymous GET /api/v1/customers (the entry point)"); F(a[0] == "401" and '"status"' not in a[1], "loser: the entry point's 401, no body", f, s)
CHECKS["dispatch"] = c_dispatch

def c_ownership(t, f, s):
    F([status(blk(t, l) or ["== ? -> ?"]) for l in ("Ravi GET /customers/Ravi", "Ravi GET /customers/ravi", "Ravi GET /customers/Meera", "Asha GET /customers/Ravi")] == ["410", "403", "403", "403"],
      "the probe rule: Ravi 410 / ravi 403 / Meera 403, Asha on Ravi 403", f, s)
    F("THE PROBE RULE (labelled, never the anchor's)" in t, "labelled the probe's", f, s)
CHECKS["ownership"] = c_ownership

def c_cors(t, f, s):
    sh, _, va = t.partition("CORS DECLARED WITHOUT A SOURCE")
    F("Will secure: 16 filters · CorsFilter 0" in sh and status(blocks(sh)[0]) == "401", "shipped: 16 filters, no CorsFilter, the preflight 401", f, s)
    F("Will secure: 17 filters · CorsFilter 1" in va and blocks(va) and status(blocks(va)[0]) == "200" and "Access-Control-* headers in the answer: 0" in va, "declared without a source: 17 with CorsFilter, the preflight 200, no Access-Control-*", f, s)
CHECKS["cors"] = c_cors

def c_shutdown(t, f, s):
    b, _, a = t.partition("⚑3 (A)")
    x = blk(b, "Ravi POST /shutdown, Basic + the shutdown token + the CSRF token (the .curlrc)"); F(x is not None and status(x) == "403" and any("AccessDeniedHandlerImpl" in l for l in x) and not any("Invalid CSRF" in l for l in x), "(B) Ravi + token + CSRF 403 (authorization, not CSRF)", f, s)
    x = blk(b, "Asha POST /shutdown, Basic + the shutdown token, NO CSRF token"); F(x is not None and status(x) == "403" and any("Invalid CSRF" in l for l in x), "(B) Asha + token, no CSRF 403 (CSRF)", f, s)
    F("the JVM still running after the pair: yes" in b, "(B) the JVM still running", f, s)
    x = blk(a, "Asha POST /shutdown, Basic + the shutdown token, NO CSRF token"); F(x is not None and status(x) == "200" and "the JVM stopped by it: yes" in a, "(A) the loser: Asha + token, no CSRF 200, stopped", f, s)
CHECKS["shutdown"] = c_shutdown

def c_seven(t, f, s):
    F("md5 466c20ed7e0d5439cb052f32ce09de1b · requests 7 · access lines carrying the .curlrc's agent 7" in t, "the seven as Asha = 466c20ed…, 7 of 7 through the .curlrc", f, s)
    F(re.search(r"security lines naming Asha [1-9]", t) is not None, "Asha named in the security log", f, s)
    F("the seven's POST /shutdown stopped the JVM: yes" in t, "the seven stop it", f, s)
CHECKS["seven"] = c_seven

def c_surfaces(t, f, s):
    F(re.search(r"A and B EQUAL", t) is not None, "the API surface signed in: equal on 21430 and 21432 (R.597)", f, s)
    F(re.search(r"the old surface: before \w{32} \(13 requests\) · after \w{32} \(13 requests\)", t) is not None, "the old surface 13 requests both sides", f, s)
    F(t.count("before | after: == GET") == 2, "both pages captured both sides", f, s)
CHECKS["surfaces"] = c_surfaces

def c_exercise(t, f, s):
    F(re.search(r"\(17 words\)$", t.splitlines()[0]) is not None, "the exercise line 17 words", f, s)
    for sh in ("bash", "zsh -f"):
        part = t.split(f"-- {sh} ")[1:]
        def run(name):
            for p in part:
                if p.split("\n", 1)[0].endswith(name): return p
            return ""
        br = run("exercise/ExerciseChain.java"); so = run("exercise/solution/ExerciseChain.java"); re_ = run("exercise/refused/ExerciseChain.java")
        F("javac ExerciseChain.java: exit 1" in br or "javac exercise/ExerciseChain.java: exit 1" in br, f"{sh}: broken javac exit 1", f, s)
        F("method authorizeRequests(" in br and "   exit 1" in br, f"{sh}: broken names authorizeRequests, exit 1", f, s)
        F("anonymous GET /customers -> 401 · signed in (Boot's user) GET /customers -> 200" in so and "PASS:" in so and "   exit 0" in so, f"{sh}: solution exit 0, 401 / 200, PASS", f, s)
        F("javac refused/ExerciseChain.java: exit 0" in re_ and "anonymous GET /customers -> 200" in re_ and "(permitAll)" in re_ and "   exit 1" in re_, f"{sh}: refused compiles, anonymous 200, refused by name", f, s)
CHECKS["exercise"] = c_exercise

def c_plants(t, f, s):
    F(len(re.findall(r"^  plant .*: refused", t, re.M)) == 5 and "near miss (masked forms, a lower-case md5): passed" in t, "the gate: 5 plants refused, the near miss passed", f, s)
    m = re.search(r"chk04 plants: (\d+) refused · (\d+) passed", t); F(m is not None and m.group(2) == "0" and int(m.group(1)) >= 14, f"chk04: every plant refused (read {m.group(0) if m else None})", f, s)
    F(len(re.findall(r"^  ok: ", t, re.M)) == 13 and "FAILED" not in t and len(re.findall(r"DIFFERENT \(planted\)|kept \(planted\)", t)) == 7,
      "the census masks: 13 controls, the 7 planted differences still seen", f, s)
CHECKS["plants"] = c_plants

HASH = re.compile(r'@[0-9a-f]{4,8}\b')

PLANTS = {
    "tests": (r"^(-- after \(mvn[^\n]*\n   tiffinbox-web: tests 95 · failures )0", r"\g<1>3"),
    "gone": (r"^Control: javac exit 0 · 0 error\(s\)$", "Control: javac exit 1 · 1 error(s)"),
    "start": (r"filters in it: 16 · CorsFilter in it: 0", "filters in it: 17 · CorsFilter in it: 1"),
    "anon": (r"^(== POST /customers \(JSON, a fresh name\) -> )403", r"\g<1>401"),
    "asha": (r"^(== GET /revenue -> )200", r"\g<1>403"),
    "ravi": (r"^(== GET /revenue -> )403", r"\g<1>200"),
    "tally": (r"^anon: 42 requests; 4 200 3 302 1 304 24 401 9 403", "anon: 42 requests; 4 200 3 302 1 304 33 401 0 403"),
    "dispatch": (r"^(== Asha POST /customers, credentials and NO CSRF token -> )403", r"\g<1>401"),
    "ownership": (r"^(== Ravi GET /customers/ravi -> )403", r"\g<1>410"),
    "cors": (r"Access-Control-\* headers in the answer: 0", "Access-Control-* headers in the answer: 1"),
    "shutdown": (r"the JVM still running after the pair: yes", "the JVM still running after the pair: no"),
    "seven": (r"md5 466c20ed7e0d5439cb052f32ce09de1b", "md5 9ebbbc9c00000000000000000000000"),
    "surfaces": (r"A and B EQUAL", "A and B DIFFERENT"),
    "exercise": (r"anonymous GET /customers -> 401 · signed in", "anonymous GET /customers -> 200 · signed in"),
}

def check(name, t, quiet=False):
    fails, seen = [], []
    fn = CHECKS.get(name)
    if fn is None: fails.append(f"no check for {name}")
    else: fn(t, fails, seen)
    if not quiet:
        for l in seen: print(f"    {l}")
    return fails

def surefire(tree):
    for mod in ("tiffinbox-core", "tiffinbox-web", "tiffinbox-client"):
        xs = glob.glob(os.path.join(tree, mod, "target", "surefire-reports", "TEST-*.xml"))
        if not xs: continue
        T = Fa = E = 0; red = []
        for x in sorted(xs):
            r = ET.parse(x).getroot(); n, fa, e = int(r.get("tests")), int(r.get("failures")), int(r.get("errors")); T += n; Fa += fa; E += e
            if fa + e:
                msg = ""
                for tc in r.iter("testcase"):
                    for k in ("failure", "error"):
                        el = tc.find(k)
                        if el is not None and not msg: msg = HASH.sub("@<hash>", el.get("message") or el.get("type") or "")[:110].replace("\n", " ")  # mask, then cut (EV04-FINISH: the identity hash is 4-8 hex digits)
                red.append(f"     red class {r.get('name').split('.')[-1]}: {fa + e} of {n} · first: {re.sub(r'[0-9]{4,5}', '<n>', HASH.sub('@<hash>', msg))}")
        print(f"   {mod}: tests {T} · failures {Fa} · errors {E}")
        for l in red: print(l)

def selftest(d):
    ok = 0; bad = 0
    for name, (rx, rep) in PLANTS.items():
        p = os.path.join(d, name + ".m")
        if not os.path.exists(p): print(f"  chk04 plant {name}: capture absent"); bad += 1; continue
        t = open(p).read()
        real = check(name, t, quiet=True)
        planted, n = re.subn(rx, rep, t, count=1, flags=re.M)
        got = check(name, planted, quiet=True) if n else ["(the plant's pattern not found)"]
        if not real and n and got:
            ok += 1; print(f"  chk04 plant {name}: refused — {got[0]}")
        else:
            bad += 1; print(f"  chk04 plant {name}: NOT refused (real fails {real}, substitutions {n})")
    missing = sorted(set(CHECKS) - set(PLANTS) - {"plants"})
    if missing: bad += 1; print(f"  chk04: checks without a plant: {missing}")
    print(f"  chk04 plants: {ok} refused · {bad} passed")
    return 1 if bad else 0

if __name__ == "__main__":
    a = sys.argv[1:]
    if a[0] == "check":
        fails = check(a[1], open(a[2]).read())
        if fails and os.environ.get("CHK04_DEV"): print(f"  chk04 {a[1]}: DEV — {len(fails)} fact(s) failed: {fails}"); sys.exit(0)
        if fails: print(f"  chk04 {a[1]}: REFUSED — {len(fails)} fact(s) failed: {fails}"); sys.exit(1)
        print(f"  chk04 {a[1]}: PASS")
    elif a[0] == "selftest": sys.exit(selftest(a[1]))
    elif a[0] == "surefire": surefire(a[1])
